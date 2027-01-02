class_name Wasteland
extends Level
## The Ashen Waste. A survivor cast out into it gathers, builds, and lives through its nights,
## while nine dead beacons wait across the land to be kindled again.

const DAY_SECONDS := 2400.0   ## a whole day and night in forty minutes: twenty-five of light, fifteen of dark
const DUSK := 20.0
const DAWN := 5.0
const RUINS_N := 44
const NODES_N := 900
const RUINS_FAR := 140      ## ruins in the far reaches, beyond the old rim
const NODES_FAR := 2700
const FIRE_KINDS := ["campfire", "cookpot", "torch", "stove", "grill", "oven"]
const WOOD_HOURS := 24.0     ## one piece of wood keeps a fire for a whole day
const FUEL_MAX := 240.0      ## a fire holds ten days of wood at most
const FUEL_START := 72.0     ## a new fire is laid with three days' wood
const REVEAL_N := 660
var REVEAL_HALF: float:   ## the fog lies over the whole map, the sea and its isles too: 20 m to a cell (25 at K 1.25)
	get:
		return WIsles.MAP_HALF
const BEACON_SIGHT := 520.0            ## a lit beacon shows the land about it on the map, this far

var terrain: WTerrain
var sea: WSea
var boats := {}          ## boat id -> WBoat, on the Grey Sea
var life: WIsleLife   ## landings, wrecks and what lives on the isles
var weather: WWeather
var air: WAir   ## each land's own haze, and what drifts in it
var lands: WLands   ## each land's own sky, light, wind, sights and way (overhaul Phase 2)
var growth: WGrowth   ## what grows low on each land, laid about the pilgrim (ferns and bracken in the forest)
var boat_next := 1
var inv := _pack()
var cat: WCat = null      ## this survivor's own riding cat, once one is tamed
var ledger := {"day": -1, "lines": []}   ## the last dawn's tally, for the Ledger Board (0.50)
var _cat_saved := {}      ## the cat as saved, until the world is ready to place it
var horse: WHorse = null  ## this pilgrim's Lamp-Horse, once its frame is set down (0.45)
var _horse_saved := {}    ## the Lamp-Horse as saved, until the world is ready to place it
var kit: WCat = null      ## your cat's kit (or, once you ride the grown kit, your other cat)
var _kit_saved := {}
var _stray: WCat = null   ## a stray near a town that could be won over
var _stray_t := 5.0
var arms: Dictionary = WArms.clean(null)   ## this survivor's guns, parts and kit
var dev: WDev            ## the hidden playtest menu's tools
var alchemy: WAlchemy    ## what the pilgrim knows of brewing, and the draughts working now
var dread: WDread        ## fear of the open dark, and what it draws
var prowl: WProwl        ## the bands that walk the open dark between the night's rounds (0.43)
var settlers: WSettlers  ## wanderers who have settled at a base
var births: WBirths      ## children born in the towns, and their names
var wanted: WWanted      ## the towns' wanted notices: named champions with a price on them
var festivals: WFestivals  ## a town's festival on the first day of each season
var towns: WTowns          ## what a town is for: its smith, healer, coffer, needs, caravans and wall (0.41)
var unlit_road: WUnlitRoad   ## the Unlit by the road, offering a kindness (Peoples and factions)
var lamp_walk: WLampWalk     ## Sister Hanne's pilgrims, beacon to beacon (the road ledger, 4)
var quiet_choir: WQuietChoir ## Ivar the Lampman's road, and the Choir who put his lamps out (the road ledger, 5)
var rook_brothers: WRookBrothers   ## two hunters and their dogs at the forest's edge (the road ledger, 6)
var long_line: WLongLine     ## Orla's three wagons, round the home towns in eight days (the road ledger, 12)
var penitents: WPenitents    ## Aldo Kross and Gallowmere's young on its roads by night, after Corvin's bargain (the road ledger, 13)
var lampless: WLampless      ## Mattie Sorrel's Unlit on the Well's cart roads (the road ledger, 14)
var dark_sailers: WDarkSailers   ## Edda Mor's sloop, sailing the Lighthouse chain dark (the road ledger, 15)
var low_brines: WLowBrines   ## Cobb Brine's wreckers and their false lamp off Kalaja (the road ledger, 16)
var gull_stack: WGullStack   ## Ambrin, the Fleet's last lookout, on his sea stack (the road ledger, 24)
var ninth_bands: WNinthBands ## the Ninth's men by the Far Shores' bowls (the road ledger, 17 to 19)
var wardens: WWardens     ## the Road Wardens: the Crossing's patrols on the roads near it (Peoples and factions)
var post: WPost           ## the Guild Post: Orla's riders, who bring bundles of goods to a camp (0.50)
var city_life: WCityLife  ## the city's attractions: the Exchange, the pit ladder, Dagny's board, the house (0.52)
var roadshow: WRoadshow   ## the Sweetwater Mariachi, who walk from town to town and play at its fire each evening
var chart: WChart         ## the fellowship's chart, kept at every cartography table
var town_build := WTownBuild.new(self)     ## how a settlement is built: its wall, gates, houses and inn
var doors: WTownDoors                      ## the towns' and the city's doors, which open (WTownDoors)
var town_people := WTownPeople.new(self)   ## its named people, the folk who walk it, and the inn's meal, talk and bed
var day_book := WDayBook.new(self)         ## where each townsperson is and what they do at this hour (Phase 2)
var fortune := WFortune.new(self)          ## the town's fortune seen in the street: homecomings, dark houses
var city: WCity               ## the city's terraces, streets and life (see WCity)
var town_roads := WTownRoads.new(self)     ## the roads about each town: their safety, the standing they earn, pleas, gates, militia
var kraken: WKraken      ## the whirlpool out past the Sunk Fen
var finale: WMouth       ## the ninth vigil: what comes up out of the Mouth
var lights: WLights      ## the Lighthouse chain over the far sea, its lanes, and the Kelp Forest
var events: WEvents      ## roaming events: short goals between the long ones
var bands: WBands        ## the road ledger's bands, behind a switch (Game.road_bands)
var smokeways: WSmokeWays   ## what smoke does beyond steadying the hands: leaves, brands, signs, stubs, rings
var spirits: WSpirits    ## spirit-cat relics, and the one running with you
var trades: WTrades      ## the pilgrim's trade: smith, cook, alchemist or tinker
var scars: WFalls        ## what a fall leaves on the pilgrim (0.42): wounds, rust, the dark's memory
var wounds: WWounds      ## the wounds of a fight: bleeds, breaks, a chest wound, a knock, and their care
var endings: WEndings    ## Mother Ruth, and the leaves of Brelm's journal
var dev_fast := 1.0      ## the stride, sped up from the playtest menu
var skills := WSkills.new()
var seen_biomes := {}
var ui: WUI
var builder: WBuilder
var quests: WQuests
var hall: WHall   ## the Tenth Hall, under the ninth beacon
var deep: WDeep   ## the Lamp-Eater and the Drowned Fleet, far out on the Grey Sea
var isle_folk: WIsleFolk   ## the near isles' own few, the beasts their tales hunt, and the Lamp-Mother (0.36)
var heralds: WHeralds     ## the ninth beacon's keepers, sent out over the Far Shores at the seventh fire (0.39)
var still_star: WStillStar   ## the light Lens Camp raises on Quietglass at last (0.39)
var trials: WTrials       ## the Sun Bowl's carry and the Horn Bowl's chase (0.40)
var afterward: WAfter        ## after the page: the keepsake shelf, the rebuilding, the Night of the Fires (0.40)
var heaps: WHeaps           ## the plate grind's named heaps, in a ruin of the salt and of the basalt (review 3)
var wayfarer: WWayfarer   ## Hob the Round-Walker, who walks the home lands' rare places (0.37)
var ruin_events: WRuinEvents   ## small happenings at the waste's old ruins: squatters, wired caches, nests
var open_sea: WOpenSea   ## the open Grey Sea toward the Bell-Wound: sea events, sea rare places, the Grey Ferry (0.37)
var vaults: WVaults   ## the rooms under the sealed vaults, and their keepers
var slot := "1"
var _owns_world := false   ## set once at build: only the host (or a lone survivor) ever writes the world file
var world_uid := ""
var clock := 7.0
var day := 1
var night := false
var nights := 0
var lit: Array = []
var flags := {}
var rep := {}
var nodes: Array = []
var woodcut := WFell.new(self)   ## every standing tree, to be cut down (see world/fell.gd)
var ruins: Array = []
var crates := {}
var containers := {}
var pieces := {}
var satchels := {}
var guide: WGuide
var rules := {}   ## this world's settings (see WRules)
var map_marks: Array = []   ## spots marked on the map by the fellowship: [position, who marked it]
const MAX_MARKS := 16
var people := {}
var settle_nodes := {}
var beacon_nodes: Array = []
var music: WMusic = null       ## the one music director
var lairs: Array = []           ## one to a land: {id, land, boss, name, pos}
var _lair_boss := {}            ## lair id -> the great one now awake there
const LAIR_RETURN_DAYS := 3
var vigils := {}
var bedroll = null
var revealed := PackedByteArray()
var visited := {}
var known_ruins := {}
var traces_seen := {}   ## the isles' small scenes this player has looked at (see WIsleLife.TRACES)
var slain_kinds := {}   ## the forms this player has slain at least once: the first of each opens its bestiary page
var lore := {}          ## form -> the parts of its insides a blow of theirs has met (FoeLore)
var piece_next := 1
var satchel_next := 1
var ready_world := false
var _sun_mat: ProceduralSkyMaterial
var _stars: MultiMeshInstance3D
var _sync_t := 0.0
var _wave_t := 20.0
var _safe_t := 2.0
var _crop_t := 0.0
var _day_t := 30.0
var _save_t := 120.0
var _save_soon := -1.0     ## counts down to a save asked for by an event; -1 when none
var _last_save := 0
var _reveal_t := 0.0
var _bleed_t := 0.0
var _give_up_t := 0.0
var _banner_on := false
var _vigil_t := 0.0
var _gen := RandomNumberGenerator.new()
var _m := {}
var build_plans: Array = []   ## the fellowship's plans of buildings, kept with the world (WBuildTools)


# ================================================================== the land

func build() -> void:
	Game.wasteland = true
	Game.warms = arms
	numeral = ""
	place = "The Ashen Waste"
	kill_y = -400.0
	max_alive = 0
	spiders = true
	_gen.randomize()
	revealed.resize(REVEAL_N * REVEAL_N)
	revealed.fill(0)
	setup_env(DAY_TOP, DAY_HORIZON, Color(0.22, 0.2, 0.18), Color(0.62, 0.55, 0.46), 0.0035, 0.7)
	_sun_mat = env.sky.sky_material
	env.fog_aerial_perspective = 0.5
	add_sun(Vector3(-40, 30, 0), Color(1.0, 0.86, 0.68), 1.4)
	sun.directional_shadow_max_distance = 90
	_make_stars()
	_materials()
	weather = WWeather.new().setup(self)
	add_child(weather)
	air = WAir.new().setup(self)
	lands = WLands.new().setup(self)
	dev = WDev.new(self)
	alchemy = WAlchemy.new(self)
	dread = WDread.new(self)
	prowl = WProwl.new(self)
	settlers = WSettlers.new(self)
	births = WBirths.new(self)
	wanted = WWanted.new(self)
	festivals = WFestivals.new(self)
	towns = WTowns.new(self)
	post = WPost.new(self)
	wardens = WWardens.new(self)
	unlit_road = WUnlitRoad.new(self)
	lamp_walk = WLampWalk.new(self)
	quiet_choir = WQuietChoir.new(self)
	rook_brothers = WRookBrothers.new(self)
	long_line = WLongLine.new(self)
	penitents = WPenitents.new(self)
	lampless = WLampless.new(self)
	dark_sailers = WDarkSailers.new(self)
	low_brines = WLowBrines.new(self)
	gull_stack = WGullStack.new(self)
	ninth_bands = WNinthBands.new(self)
	city_life = WCityLife.new(self)
	roadshow = WRoadshow.new(self)
	chart = WChart.new(self)
	kraken = WKraken.new(self)
	events = WEvents.new().setup(self)
	add_child(events)
	bands = WBands.new().setup(self)
	bands.name = "Bands"
	add_child(bands)
	ruin_events = WRuinEvents.new(self)
	smokeways = WSmokeWays.new().setup(self)
	add_child(smokeways)
	finale = WMouth.new().setup(self)
	add_child(finale)
	WSmoke.world = self
	spirits = WSpirits.new(self)
	trades = WTrades.new(self)
	scars = WFalls.new(self)
	wounds = WWounds.new(self)
	endings = WEndings.new(self)
	add_child(air)
	add_child(lands)
	if not Net.dedicated:
		growth = WGrowth.new().setup(self)
		add_child(growth)
	builder = WBuilder.new()
	builder.w = self
	add_child(builder)
	doors = WTownDoors.new().setup(self)
	add_child(doors)
	quests = WQuests.new()
	quests.w = self
	add_child(quests)
	if Net.authority():
		_owns_world = true
		slot = Game.world_slot
		DirAccess.make_dir_recursive_absolute("user://wasteland")
		var d = Game.read_var_safe(world_path(slot))
		if d is Dictionary and save_newer(d):
			# Made by a newer Brelm: not opened at all, and left just where it is (Stefan, 26 December 2026).
			# Moving it aside and starting afresh in its place lost the world from sight once the player updated.
			_refuse = save_unfit(d)
			_owns_world = false
			d = null
		elif d is Dictionary and save_unfit(d) != "":
			# Older than this one still reads: kept aside whole, never written over
			_unfit = save_unfit(d)
			Game.set_aside_damaged(world_path(slot), "v%d" % int(d.get("v", 1)))
			d = null
		if d is Dictionary:
			_pending = d
		elif d == null and _unfit == "" and _refuse == "" and Game.set_aside_damaged(world_path(slot)):
			_damaged = true
		var sd := int(_pending.get("seed", 0)) if not _pending.is_empty() else Game.new_world_seed
		if sd == 0:
			sd = randi_range(10000, 99999999)
		# Worlds made before 0.9 keep their land as it was; new ones begin on the Ash Plains
		_built_at = _pieces_at(_pending)
		var new_gen := int(OS.get_environment("BRELM_GEN")) if OS.get_environment("BRELM_GEN") != "" else GEN   # (a testing aid: an older kind of world)
		await _make_world(sd, int(_pending.get("gen", 1)) if not _pending.is_empty() else new_gen, true)
	else:
		spawn_pos = Vector3(0, 400, 0)
		snap_wait = true   # the host's world is still to come
	if _refuse != "":
		_refuse_open()
	_wind_snd = ambient("wind", -60)   # follows the weather and where you stand (_place_sounds), never a steady drone
	_beds = {"night": ambient("amb_desert_night", -60), "town": ambient("amb_town", -60), "cave": ambient("amb_cave", -60),
		"forest": ambient("amb_forest", -60), "birds": ambient("amb_birds", -60), "crickets": ambient("amb_crickets", -60),
		"lake": ambient("amb_lake", -60), "river": ambient("amb_river", -60),
		"village": ambient("amb_village", -60), "crowd": ambient("amb_crowd", -60), "sand": ambient("amb_sand", -60), "ash": ambient("amb_ash", -60),
		"salt": ambient("amb_salt", -60), "tar": ambient("amb_marsh", -60), "basalt": ambient("amb_basalt", -60),
		"frost": ambient("amb_frost", -60), "reach": ambient("amb_reach", -60), "steppe": ambient("amb_steppe", -60)}


var world_seed := 0
var _pending := {}
var _damaged := false   ## a save was there but could not be read, and was kept aside
var _unfit := ""        ## a save was there in a format this Brelm does not read (see SAVE_FORMAT), and was kept aside
var _refuse := ""       ## a save made by a newer Brelm: left as it is, nothing at all is written, and the player is sent back

## The save files' format. Raise it by one whenever what is saved changes shape in a way an older Brelm would
## misread, and say so in the release notes. SAVE_OLDEST is the oldest format still read: raising it drops older
## saves (they are kept aside, with a word to the player, never loaded half right). 1 = before 0.20 (no "v"),
## 2 = 0.20 to 0.39, 3 = 0.40 (the first with a "made_by" version), 4 = 0.41 on (a new world is laid out a quarter
## wider: 0.40 would raise it on the old measure, with every camp in the wrong place).
const SAVE_FORMAT := 4
const SAVE_OLDEST := 1


## Why a save (world or pilgrim) cannot be read by this Brelm, or "" if it can.
static func save_unfit(d: Dictionary) -> String:
	var v := int(d.get("v", 1))
	var by := str(d.get("made_by", ""))
	if v > SAVE_FORMAT:
		return "This save was made by a newer Brelm%s. Update to play it." % (" (%s)" % by if by != "" else "")
	if v < SAVE_OLDEST:
		return "This save is from an older Brelm%s that this version no longer reads." % (" (%s)" % by if by != "" else "")
	return ""


## Whether a save was made by a newer Brelm than this one.
static func save_newer(d: Dictionary) -> bool:
	return int(d.get("v", 1)) > SAVE_FORMAT


## Whether the world in this slot was saved by a newer Brelm (the title then offers no way in).
static func world_newer(s: String) -> bool:
	var d = Game.read_var_safe(world_path(s))
	return d is Dictionary and save_newer(d)


## A save from a newer Brelm was found: go back, saying why, and write nothing on the way out.
func _refuse_open() -> void:
	WPlaylog.note("Refused: " + _refuse)
	print("REFUSED " + _refuse)
	if Net.dedicated:
		Net._log(_refuse + " Update the server to run it.")
		printerr(_refuse)
		get_tree().quit(1)
		return
	Game.main._on_session_ended.call_deferred(_refuse + " It was left as it is.")


static func game_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", ""))
const GEN := 5          ## how the land is raised: 2 keeps the Ash Plains about where the cast-out wake; 3 gives the waste a ragged, rounded coast;
						## 4 sets six beacons out round the rim of the wide waste; 5 lays the whole world out a quarter wider (0.41)
const GEN_WIDE := 5     ## from this the world is laid out WIDE times as far (WPlaces.K)
const WIDE := 1.25
var world_gen := GEN


## Raises the whole waste from its seed: the land and its six biomes, then the places upon it.
func _make_world(sd: int, gen := GEN, steps := false) -> void:
	_steps = steps
	WRuinKit.reset()   # (a world raised before this one leaves no shells' places behind)
	WBatch.begin_reading()   # (0.53) each shared mesh is read back from the card once while the world is raised
	world_seed = sd
	world_gen = gen
	WPlaces.set_scale(WIDE if gen >= GEN_WIDE else 1.0)
	terrain = WTerrain.new()
	terrain.setup(sd)
	terrain.natural_coast = gen >= 3
	WPlaces.lay_out(sd, func(p: Vector2) -> Vector2: return Vector2(terrain.legacy_raw(p.x, p.y), terrain_probe(p)), gen)
	if gen >= 2:
		terrain.home = WPlaces.start
	WPlaces.lay_out_far(sd, func(p: Vector2) -> Vector2: return Vector2(terrain._raw(p.x, p.y), terrain_probe(p)))
	WPlaces.lay_out_shores(terrain.isles)
	for k in WPlaces.SETTLEMENTS:
		# The city's ground is levelled within its wall and eased back to the land's own a little way out (0.41)
		var city: bool = WPlaces.SETTLEMENTS[k].get("city", false)
		terrain.add_flat(WPlaces.spos(k), WPlaces.SETTLEMENTS[k].radius + 8.0, WPlaces.SETTLEMENTS[k].radius + 60.0 if city else -1.0)
	for bp in WPlaces.beacon_points():
		terrain.add_flat(bp, 16.0)
	terrain.add_flat(WPlaces.start, 6.0)
	_plan_ruins()
	_clear_city_ground()
	for r in ruins:
		terrain.add_flat(Vector2(r.pos.x, r.pos.z), 9.0)
	_plan_lairs()
	if terrain.natural_coast:
		_plan_bays(sd)
	WPlaces.plan_roads(sd, func(p: Vector2) -> Vector2: return Vector2(terrain._raw(p.x, p.y), terrain_probe(p)))
	for rd in WPlaces.roads:
		terrain.add_road(rd[2])
	for k in WPlaces.SETTLEMENTS:
		town_build._town_paths(k)
	await _step("The land is raised", 0.01)
	terrain.steps = steps
	terrain.on_progress = func(f: float): _progress(0.01 + 0.22 * f)
	await terrain.generate()
	for r in ruins:
		r.pos.y = terrain.height_at(r.pos.x, r.pos.z)
	for l in lairs:
		l.pos.y = terrain.height_at(l.pos.x, l.pos.z)
	await _step("The ground is laid", 0.23)
	terrain.on_progress = func(f: float): _progress(0.23 + 0.03 * f)
	await terrain.build(_m.ground)
	terrain.on_progress = Callable()
	terrain.steps = false
	terrain.make_isles(_m.ground)
	add_child(terrain)
	# The isles' hearts: a ruin on each, keeping a lost book (their own ids, after all the rest)
	for il in terrain.isles:
		var hp: Vector2 = terrain.isle_heart(il)
		var th: Dictionary = WIsles.THEMES[il.key]
		ruins.append({"id": "isle_" + str(il.key), "name": th.ruin[0], "kind": th.ruin[1], "pos": Vector3(hp.x, terrain.height_at(hp.x, hp.y), hp.y), "guard_day": 0, "isle": il.key})
		WPlaces.ruin_at["isle_" + str(il.key)] = hp
	_plan_far_lairs()
	_plan_far_ruins()
	await _step("The sea is poured", 0.27)
	sea = WSea.new().setup(self)
	add_child(sea)
	for k in WPlaces.SETTLEMENTS:
		await _step("The towns are built", 0.27 + 0.15 * WPlaces.SETTLEMENTS.keys().find(k) / WPlaces.SETTLEMENTS.size())
		var s0 := get_child_count()
		town_build._build_settlement(k)
		_batch_since(s0)
	await _step("The ruins are set", 0.42)
	for i in WPlaces.BEACONS.size():
		_build_beacon(i)
	var before := get_child_count()
	var ri := -1   # (each ruin's place in the list, counted: finding it there each time compared it with all before it)
	for r in ruins:
		ri += 1
		if ri % 6 == 5:
			await _step("The ruins are set", 0.43 + 0.24 * ri / ruins.size())
		var r0 := get_child_count()
		_build_ruin(r)
		_batch_since(r0)
	for i in range(before, get_child_count()):
		_fade_far(get_child(i), 700.0)
	await _step("The lairs are dug", 0.67)
	for l in lairs:
		_build_lair(l)
	_build_shrine_bowls()
	_plan_waysides()   # (built after the keeps, below, so none stands in one)
	await _step("Stores are hidden", 0.67)
	_scatter_nodes()
	await _step("Stores are hidden", 0.82)
	_scatter_isle_nodes(false)
	await _step("Stores are hidden", 0.84)
	_scatter_ammo()
	_scatter_isle_nodes(true)   # the far lands last, so older saves keep their node ids
	await _step("The isles wake", 0.85)
	sea.build_isles()
	life = WIsleLife.new().setup(self)
	add_child(life)
	life.build()
	for nd in nodes:
		_off_the_road(nd)
		_fade_far(nd.node, 420.0)
	_clear_city_nodes()   # after they are moved off the roads, which sets them back on the ground
	await _step("The waste is dressed", 0.87)
	_build_signposts()
	await _step("The waste is dressed", 0.98)
	_scatter_decor()
	await _step("The waste is dressed", 0.985)
	WCoverSpots.clear()   # (gathered again from what stands, when a foe first looks for cover)
	WDress.cover(self)
	leavings = WLeavings.lay(self)   # the old world's leavings along the roads: cover, and a place that lived
	WTrees.woods(self)
	WShells.outskirts(self)
	WShells.lone_barns(self)
	if city and city.crowd and not Net.dedicated:
		# (the city's crowd baked now, on the loading screen, not in the first seconds in its streets)
		while not city.crowd.bake_ahead(40000):
			await _step("The halls are opened", 0.99)
	await _step("The halls are opened", 0.995)
	hall = WHall.new(self)
	hall.build()
	deep = WDeep.new(self)
	lights = WLights.new(self)
	lights.plan()
	lights.build()
	vaults = WVaults.new(self)
	kraken.build()
	endings.build()
	vaults.place_stairs()
	_scatter_landmarks()
	# The Order's keeps: after everything else, by their own dice and with their own ids, clear of all that
	# stands, so an older world gets them too and keeps all it had (a wayside that would stand in one gives way)
	_plan_keeps()
	waysides = waysides.filter(func(wd): return not _in_keep(Vector2(wd.pos.x, wd.pos.z), 30.0))
	var w0 := get_child_count()
	for wd in waysides:
		var one := get_child_count()
		_build_wayside(wd)
		_batch_since(one)   # each on its own, so each fades on its own
	for i in range(w0, get_child_count()):
		_fade_far(get_child(i), 450.0)
	# The far lands' rare places: later still, by their own dice and ids, clear of all that stands (see WRares)
	WRares.plan(self)
	var k0 := get_child_count()
	for r in ruins:
		if r.kind == "keep" or r.has("rare"):
			var one := get_child_count()
			_build_ruin(r)
			_batch_since(one)
	for i in range(k0, get_child_count()):
		_fade_far(get_child(i), 700.0)
	# The near isles' dwellings and the Lamp-Mother: last of all, by their own dice and ids (see WIsleFolk)
	isle_folk = WIsleFolk.new(self)
	isle_folk.plan()
	isle_folk.build()
	# The home lands' rare places, the six stations of the Round: later still, by their own dice and ids, clear of
	# all that stands (see WRares.plan_home); and Hob, who walks them (WWayfarer)
	var h0 := ruins.size()
	WRares.plan_home(self)
	var c0 := get_child_count()
	for i in range(h0, ruins.size()):
		var one := get_child_count()
		_build_ruin(ruins[i])
		_batch_since(one)
	for i in range(c0, get_child_count()):
		_fade_far(get_child(i), 700.0)
	wayfarer = WWayfarer.new(self)
	wayfarer.build()
	# The open sea's rare places and the Grey Ferry: after even those, by their own dice and ids (see WOpenSea)
	open_sea = WOpenSea.new(self)
	open_sea.plan()
	open_sea.build()
	# The late road's own (0.39): the Mouth's heralds on the Far Shores, and the Still Star's spot by Lens Camp
	# (no dice: an older world gets them as they are)
	heralds = WHeralds.new(self)
	still_star = WStillStar.new(self)
	trials = WTrials.new(self)
	still_star.plan()
	afterward = WAfter.new(self)
	afterward.plan()
	heaps = WHeaps.new(self)
	heaps.plan()
	# The dunes' wind-cut stones: after all that is planned, by their own dice, clear of all that stands
	land_marks = WLandMarks.lay(self)
	# The Basalt Heights' column stands: the same, by their own dice
	land_columns = WLandColumns.lay(self)
	spawn_pos = gpos(WPlaces.start) + Vector3(0, 0.2, 0)
	spawn_yaw = yaw_to(spawn_pos, gpos(WPlaces.spos("cinderwick")))
	_progress(1.0)
	WBatch.forget()
	_steps = false


static var crates_moved := 0   ## (for the tests)

func _clear_crates_soon() -> void:
	# (the ruins' stones take a few steps to stand in the world before a chest can be tried against them)
	for i in 3:
		await get_tree().physics_frame
	clear_crates()
	# and once more when the late-built places (the sea's isles) have stood a while
	await get_tree().create_timer(5.0, false).timeout
	if is_inside_tree():
		clear_crates()

## A chest a ruin was built through (a tower's wall, a fallen cart, a heap) cannot be seen or searched, and its
## quest mark floats over nothing (0.40, the Archive Tower). Each such chest is set down at the nearest clear
## spot close by: the same spot on every machine, for the same stones stand on every machine.
func clear_crates() -> void:
	var space := get_world_3d().direct_space_state
	var skip: Array[RID] = []   # the chests themselves: two of a ruin may stand close, and they are moved apart below
	for id in crates:
		if is_instance_valid(crates[id].body):
			skip.append((crates[id].body as StaticBody3D).get_rid())
	var done: Array = []   # the chests already stood: a later one too near one of them is moved off
	for id in crates:
		var c: Dictionary = crates[id]
		var body: StaticBody3D = c.body
		if not is_instance_valid(body):
			continue
		var crowded := done.any(func(o): return (o.pos as Vector3).distance_to(c.pos) < 1.2)
		done.append(c)
		if not crowded and not _crate_blocked(space, c.pos, body, skip):
			continue
		var start: Vector3 = c.pos
		var best = null
		for ring in [1.2, 2.0, 2.8, 3.6, 4.6, 5.8, 7.2, 9.0, 11.0]:
			for k in 16:
				var a: float = k * TAU / 16.0 + float(ring)
				var at: Vector3 = start + Vector3(cos(a), 0, sin(a)) * float(ring)
				at.y = terrain.height_at(at.x, at.z)
				if terrain.is_water(at.x, at.z, 0.2) or terrain.normal_at(at.x, at.z).y < 0.8:
					continue
				if crates.values().any(func(o): return o != c and (o.pos as Vector3).distance_to(at) < 1.6):
					continue
				if not _crate_blocked(space, at, body, skip):
					best = at
					break
			if best != null:
				break
		if best == null:
			continue
		var n := body.get_parent() as Node3D
		n.global_position = best
		c.pos = best
		crates_moved += 1
		if c.has("mark") and is_instance_valid(c.mark):
			(c.mark as Node3D).global_position = best + Vector3(0, 1.05, 0)


func _crate_blocked(space: PhysicsDirectSpaceState3D, at: Vector3, body: StaticBody3D, skip: Array[RID]) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.9, 0.5, 0.6)   # the chest's own body, a little in from its edges: a chest set against a wall is fine
	q.shape = bs
	q.transform = Transform3D(Basis(Vector3.UP, body.global_rotation.y), at + Vector3(0, 0.45, 0))
	q.collision_mask = 1
	q.exclude = skip
	for h in space.intersect_shape(q, 8):
		var o = h.collider
		if o is StaticBody3D and (o.get_parent() == terrain or o.has_meta("ground")):
			continue   # the ground itself
		return true
	return false


var _steps := false
## Between the great works of raising the waste: the loading words move on and a frame is drawn,
## so the window never hangs still. Only on the host's own raising (the level waits for it).
func _step(what: String, at := -1.0) -> void:
	if WPerf.on:
		WPerf.stage(what)
	if not _steps:
		return
	if hud:
		hud.set_loading(what)
	_progress(at)
	await get_tree().process_frame


## How far the raising has got, 0 to 1, for the loading screen's bar.
var _prog_from := 0.0   ## a newcomer's bar has already come this far while the world was sent

func _progress(f: float) -> void:
	if _steps and f >= 0.0 and hud:
		hud.set_loading_progress(_prog_from + (1.0 - _prog_from) * f)


func intro() -> void:
	hud.name_label.text = ""   # the land underfoot goes here once the half-second check first runs (_visit_check)
	ui = WUI.new()
	ui.w = self
	hud.root.add_child(ui)
	guide = WGuide.new()
	guide.w = self
	hud.root.add_child(guide)
	hud.root.add_child(WSmokeMenu.new().setup(self))   # the smoke key's wheel
	flock = WFlock.new().setup(self)
	add_child(flock)
	inv.changed.connect(func(): if ready_world: autosave_soon(20.0))
	skills.changed.connect(_apply_skills)
	player.weapon.reserve_max = 400
	player.weapon.pack = inv
	Game.milk_bag = inv
	player.max_health = 100.0
	if Net.authority():
		_load_world()
		ready_world = true
		_world_ready()
		for by in _waiting_hello:
			_rq_hello(by)
		_waiting_hello.clear()
	else:
		hud.say("The waste is taking shape around you...", 4.0)
		player.set_physics_process(false)
		snap_wait = true
		shared("_rq_hello", [Net.me()])
		_hello_again()
	_load_character()
	_apply_time(true)
	if not flags.has("intro_seen_" + str(Net.me())) and quests.main_stage() == 0:
		flags["intro_seen_" + str(Net.me())] = true
		await hud.title_card("", "The Ashen Waste")
		hud.say(WPlaces.words("You were cast out with nothing but a gun and the clothes on your back. There is smoke on the horizon, to the <dir:S:cinderwick:start>."), 9.0)
	else:
		await hud.title_card("Day %d" % day, "The Ashen Waste")


func _exit_tree() -> void:
	super._exit_tree()
	if ready_world and not Net.server_stopping:   # a stopping server has just saved
		save_all()
	WPlaylog.end()
	Game.wasteland = false
	Game.milk_bag = null
	# The waste's own strip, panels and keys live on the HUD, which outlasts the level: take them away
	if is_instance_valid(ui):
		ui.close_all()
		ui.queue_free()
	ui = null
	if is_instance_valid(guide):
		guide.queue_free()
	guide = null
	Game.wrules = {}
	if hud:
		hud.boss_bar("", -1.0)
		hud.hotbar.arms = null


func gpos(p: Vector2) -> Vector3:
	return Vector3(p.x, terrain.height_at(p.x, p.y), p.y)


## The ground's own shader: the land's colour with photographed grain and relief (assets/textures/ground).
static func ground_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://world/ground.gdshader")
	for k in ["ground_a", "ground_b", "ground_n1", "ground_n2", "ground_n3", "ground_n4"]:
		m.set_shader_parameter(k, load("res://assets/textures/ground/%s.png" % k))
	return m


func _materials() -> void:
	_m.ground = ground_mat()
	_m.wood = mat(Color(0.33, 0.26, 0.2), 1.0, 0.35, 0.6)
	_m.darkwood = mat(Color(0.2, 0.16, 0.13), 1.0, 0.3, 0.6)
	_m.stone = mat(Color(0.42, 0.4, 0.38), 0.95, 0.4, 0.3)
	_m.darkstone = mat(Color(0.24, 0.23, 0.22), 0.95, 0.4, 0.3)
	_m.rust = mat(Color(0.42, 0.24, 0.15), 0.8, 0.5, 0.5, 0.4)
	_m.iron = mat(Color(0.2, 0.2, 0.21), 0.5, 0.3, 0.5, 0.7)
	_m.cloth = mat(Color(0.5, 0.44, 0.36), 1.0, 0.3, 1.0)
	_m.salt = mat(Color(0.9, 0.9, 0.88), 0.4, 0.15, 1.0)
	_m.bone = mat(Color(0.82, 0.78, 0.68), 0.8, 0.2, 1.0)
	_m.herb = mat(Color(0.74, 0.76, 0.66), 1.0, 0.1, 1.0)
	_m.thatch = mat(Color(0.48, 0.4, 0.26), 1.0, 0.4, 0.8)
	_m.soil = mat(Color(0.17, 0.13, 0.1), 1.0, 0.2, 1.0)
	_m.leaf = mat(Color(0.32, 0.4, 0.22), 1.0, 0.25, 0.8)
	_m.ember = glow_mat(Color(1.0, 0.45, 0.15), 3.0)
	_m.flame = glow_mat(Color(1.0, 0.95, 0.8), 6.0)
	_m.cold = mat(Color(0.12, 0.11, 0.1), 1.0, 0.2, 0.5)


func _make_stars() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(1.4, 1.4)
	mm.mesh = q
	mm.instance_count = 1100
	var r := RandomNumberGenerator.new()
	r.seed = 99
	for i in mm.instance_count:
		var d := Vector3(r.randf_range(-1, 1), r.randf_range(0.04, 1), r.randf_range(-1, 1)).normalized() * 800.0
		var t := Transform3D(Basis.looking_at(-d), d)
		mm.set_instance_transform(i, t.scaled_local(Vector3.ONE * r.randf_range(0.4, 1.7)))
	_stars = MultiMeshInstance3D.new()
	_stars.multimesh = mm
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1, 1, 0.95)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.disable_fog = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_stars.material_override = m
	_stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stars)


var _beds := {}   ## the sound of places: night, town and cave, faded in and out by where you are
var _wind_snd: AudioStreamPlayer   ## the open wind: loud in a gale, low on a still day, near gone indoors and in town
var _gust := 0.8                   ## the wind's swell, drifting toward _gust_to
var _gust_to := 0.8
var _gust_t := 0.0
var _bed_t := 0.0


var _ground_laid := false

## Satchels are taken by walking over them: what fits goes into the pack (each tried at most once a second).
const AUTO_TAKE_R := 1.9
var _auto_take_t := 0.0
var _auto_tried := {}
var _auto_wait := {}   ## satchels one has just put down: not taken back until one has walked off
var _drop_ms := -100000   ## when this pilgrim last put something down
var auto_take_on := true  ## off in the headless checks, which lay satchels at the feet on purpose


func _auto_take(delta: float) -> void:
	if _auto_take_t == 0.0 and DisplayServer.get_name() == "headless" and not "auto_take" in OS.get_cmdline_user_args():
		auto_take_on = false
	_auto_take_t -= delta
	if _auto_take_t > 0.0 or player == null or Net.dedicated or not ready_world or not Game.auto_loot or not auto_take_on or player.mount != null:   # loot is taken on foot
		return
	_auto_take_t = 0.2
	if player.get("dead") == true or _pfail or downed:
		return   # the fallen take nothing: their own pack, just laid down, stays where they fell
	var now := Time.get_ticks_msec()
	var at: Vector3 = player.global_position
	for sid in satchels:
		var s: Dictionary = satchels[sid]
		var n: Node3D = s.node
		if not is_instance_valid(n) or not n.visible:
			continue
		if s.grave:
			continue   # what the fallen left is taken up by hand, never by walking past it (a friend's least of all)
		var d: Vector3 = n.global_position - at
		if _auto_wait.has(sid):
			if Vector2(d.x, d.z).length() > 3.5:
				_auto_wait.erase(sid)
			continue
		if Vector2(d.x, d.z).length() > AUTO_TAKE_R or absf(d.y) > 2.5:
			continue
		if now - int(_auto_tried.get(sid, -100000)) < 1000:
			continue
		var data: Array = containers.get(sid, [])
		if data.all(func(x): return x == null):
			continue
		_auto_tried[sid] = now
		take_all(sid, true)


func _process(delta: float) -> void:
	if WPerf.on:
		var t0 := Time.get_ticks_usec()
		_process_ticks(delta)
		WPerf.took_over("world_process", t0)
	else:
		_process_ticks(delta)


## The world's frame timed in its parts, for the bench (WPerf on): each part's cost goes to the run's costs, and a
## part over 4 ms is named in the hitch log, so a slow frame in a town says what made it slow.
var _part_t0 := 0

func _part(what: String) -> void:
	if WPerf.on:
		WPerf.took_over(what, _part_t0, 4.0)
		_part_t0 = Time.get_ticks_usec()


func _process_ticks(delta: float) -> void:
	Figure.dark = night or clock < 6.5 or clock > 19.0   # (the townsfolk's lanterns: Figure.HELD_USE)
	if WPerf.on:
		_part_t0 = Time.get_ticks_usec()
	_auto_take(delta)
	_warm_tick(delta)
	_part("w.warm")
	if _stars and player:
		_stars.global_position = player.global_position
	if terrain and player and not Net.dedicated and not _steps:
		# The ground about the eye: all at once the first time, then a little at a time as it moves
		var cam := get_viewport().get_camera_3d()
		terrain.stream_to(cam.global_position if cam else player.global_position, not _ground_laid)
		_ground_laid = true
		_part("w.ground")
	if Net.dedicated and ready_world:
		# No one plays here, but the towns' watch still walks and shoots (while the server's world is
		# paused, with no one in it, this stops with everything else)
		_gate_t -= delta
		if _gate_t <= 0.0:
			_gate_t = 1.0
			town_roads._militia_tick(1.0)
			births.tick(1.0)
	if player and hud and not Net.dedicated:
		_stuck_tick(delta)
		_boss_watch()
		_bed_t -= delta
		if _bed_t <= 0.0:
			_bed_t = 0.5
			_place_sounds()
			_part("w.sounds")
			_landmarks_tick()
			_lair_hint()
			_part("w.landmarks")
		_cat_tick(delta)
		_trade_tell_tick(delta)
		_part("w.cat_trade")
		if festivals:
			festivals.local_tick(delta)
		_part("w.festivals")
		if towns:
			towns.local_tick(delta)
		_part("w.towns")
		if wardens:
			wardens.local_tick(delta)
		if unlit_road:
			unlit_road.local_tick(delta)
		if lamp_walk:
			lamp_walk.local_tick(delta)
		if quiet_choir:
			quiet_choir.local_tick(delta)
		if rook_brothers:
			rook_brothers.local_tick(delta)
		if long_line:
			long_line.local_tick(delta)
		if penitents:
			penitents.local_tick(delta)
		if lampless:
			lampless.local_tick(delta)
		if dark_sailers:
			dark_sailers.local_tick(delta)
		if low_brines:
			low_brines.local_tick(delta)
		if gull_stack:
			gull_stack.local_tick(delta)
		if ninth_bands:
			ninth_bands.local_tick(delta)
		if post:
			post.local_tick(delta)
			if city:
				city.tick(delta)
		_part("w.post_city")
		if roadshow:
			roadshow.local_tick(delta)
		_part("w.roadshow")
		day_book.tick(delta)
		fortune.tick(delta)
		_part("w.day_book")
		_gate_t -= delta
		if _gate_t <= 0.0:
			_gate_t = 1.0
			if towns:
				towns.grow_tick()
			_part("w.grow")
			town_build.lights_tick()
			WCalendar.tick(self)   # (the Blink's words, to a pilgrim in a town that keeps it)
			_part("w.lights")
			WTownKit.stream(Vector2(player.global_position.x, player.global_position.z))
			WRuinKit.stream(Vector2(player.global_position.x, player.global_position.z))
			_part("w.townkit")
			_gates_tick(1.0)
			town_roads._militia_tick(1.0)
			births.tick(1.0)
			_part("w.gates_watch")
		_radio_tick(delta)
		_power_tick(delta)
		_part("w.radio_power")
		if hall:
			hall.local_tick(delta)
		if vaults:
			vaults.local_tick(delta)
		if deep:
			deep.local_tick()
		if isle_folk and ready_world:
			isle_folk.local_tick(delta)
		if wayfarer and ready_world:
			wayfarer.local_tick(delta)
		if open_sea and ready_world:
			open_sea.local_tick(delta)
		if heralds and ready_world:
			heralds.local_tick(delta)
		if still_star and ready_world:
			still_star.local_tick(delta)
		if trials and ready_world:
			trials.local_tick(delta)
		if afterward and ready_world:
			afterward.local_tick(delta)
		if dread and ready_world:
			dread.local_tick(delta)
		if ready_world and not Net.dedicated:
			WSleepless.of(self).tick(delta, rest)
		if kraken and ready_world:
			kraken.local_tick(delta)
		_part("w.far_systems")


## Fades the sound of each place toward how near it is: a town's bustle by day, the night's insects
## after dark, the wind in a hollow among ruins and lairs.
var _smithies: Array = []   ## the forge sounds by each smith (AudioStreamPlayer3D), heard by day

func _place_sounds() -> void:
	if _beds.is_empty() or terrain == null:   # a joiner has no land until the host's snapshot comes
		return
	var p := player.global_position
	var town := 0.0
	var small := 0.0   ## how near a little town (its own day's sound: voices, carts, a dog)
	var city := 0.0    ## how far into the city (its streets' crowd, thickest about the market)
	for k in WPlaces.SETTLEMENTS:
		var s: Dictionary = WPlaces.SETTLEMENTS[k]
		var dc := Vector2(p.x, p.z).distance_to(WPlaces.spos(k))
		var d := dc - float(s.radius)
		var near := clampf(1.0 - d / 60.0, 0.0, 1.0)
		town = maxf(town, near)
		if s.get("city", false):
			city = maxf(city, clampf(1.0 - (dc - 30.0) / 120.0, 0.0, 1.0))
		else:
			small = maxf(small, near)
	var cave := 0.0
	for r in ruins:
		cave = maxf(cave, clampf(1.0 - (Vector2(p.x, p.z).distance_to(Vector2(r.pos.x, r.pos.z)) - 10.0) / 30.0, 0.0, 1.0))
	for l in lairs:
		cave = maxf(cave, clampf(1.0 - (Vector2(p.x, p.z).distance_to(Vector2(l.pos.x, l.pos.z)) - 15.0) / 35.0, 0.0, 1.0))
	if base_at(p) >= 0:
		cave *= 0.3   # a lit camp built by old stones is a home: their hollow wind no longer drones under it
	# Each land has its own sound under the wind: the forest's leaves, the marsh's water, birds on the
	# green isles, insects in the wet places after dark
	var land := str(terrain.biome_name(p.x, p.z))
	var il: Dictionary = terrain.isle_at(p.x, p.z, 1.2)
	var isle: String = str(il.get("key", ""))
	var day_k := 0.0 if night else 1.0
	var open := (1.0 - town) * (1.0 - cave * 0.6)
	var wet := land == "marsh" or isle == "fen"
	var shore: String = str(lands.land) if lands and lands.land in WLands.SHORES else ""
	var want := {"night": (1.0 if night else 0.0) * (1.0 - town * 0.5) * (0.4 if wet or land == "forest" or shore == "frost" else 1.0), "town": maxf(small, city * 0.5) * (0.35 if night else 0.7), "cave": cave * 0.8,
		"village": small * day_k * 0.9, "crowd": city * (0.2 if night else 1.0),
		"forest": (0.9 if land == "forest" and isle == "" else 0.0) * day_k * open,
		"birds": (0.8 if isle in ["hrafn", "kala"] else 0.0) * day_k * open,
		"crickets": (0.9 if wet or land == "forest" or isle == "kala" else (0.6 if shore == "steppe" else 0.0)) * (1.0 - day_k) * open,
		"lake": (0.8 if wet else 0.0) * open,
		"river": (0.7 if isle == "cog" else 0.0) * open,
		# The Rust Dunes' own: sand hissing over sand, as hard as the wind blows (WLands)
		"sand": (smoothstep(0.3, 0.8, lands.dunes_k) if lands and lands.land == "dunes" and isle == "" else 0.0) * open * (0.35 + 0.65 * clampf(float(sea.wind) if sea else 0.5, 0.0, 1.0)),
		# The Ash Plains' own: an open breath of wind, dry ash whispering in it, a cinder crust ticking; softer at night
		# under the night's insects (WLands)
		"ash": (smoothstep(0.3, 0.8, lands.ash_k) if lands and lands.land == "ash" and isle == "" else 0.0) * open * (0.55 + 0.45 * day_k),
		# The Salt Flats', the Tar Marsh's and the Basalt Heights' own (WLands): a thin wind and the crust ticking,
		# fainter at night; the tar's murmur and gulp under the water; the ground's rumble and a far vent's hiss
		"salt": (smoothstep(0.3, 0.8, lands.salt_k) if lands and lands.land == "salt" and isle == "" else 0.0) * open * (0.6 + 0.4 * day_k),
		"tar": (smoothstep(0.3, 0.8, lands.marsh_k) if lands and lands.land == "marsh" and isle == "" else 0.0) * open * 0.8,
		"basalt": (smoothstep(0.3, 0.8, lands.basalt_k) if lands and lands.land == "basalt" and isle == "" else 0.0) * open,
		# The Far Shores' own (WLands): the Frostmark's cold wind and far steam; the Reach's hot thin wind and its
		# insects by day; the Steppe's grass in waves, the more as the wind blows
		"frost": (1.0 if shore == "frost" else 0.0) * open,
		"reach": (1.0 if shore == "sun" else 0.0) * open * (0.2 + 0.8 * day_k),
		"steppe": (1.0 if shore == "steppe" else 0.0) * open * (0.45 + 0.55 * clampf(float(sea.wind) if sea else 0.5, 0.0, 1.0))}
	set_room(enclosed(p))
	# The wind rises and falls in gusts, as hard as the weather blows here, and is sheltered by a town's walls
	if is_instance_valid(_wind_snd):
		_gust_t -= 0.5
		if _gust_t <= 0.0:
			_gust_t = randf_range(2.5, 6.0)
			_gust_to = randf_range(0.45, 1.0)
		_gust = lerpf(_gust, _gust_to, 0.25)
		var wk: float = (0.12 + 0.88 * _wind_here()) * _gust * (1.0 - town * 0.6) * (lands.wind_k if lands else 1.0)
		# Each land's wind its own (WLands): open and hissing on the dunes, low and hushed under the dead trees
		_wind_snd.pitch_scale = lands.wind_pitch if lands else 1.0
		create_tween().tween_property(_wind_snd, "volume_db", maxf(linear_to_db(maxf(wk, 0.001)) - 10.0, -60.0), 0.5)
	for k in _beds:
		var pl: AudioStreamPlayer = _beds[k]
		if not is_instance_valid(pl):
			continue
		var db := linear_to_db(maxf(float(want[k]), 0.001)) - (6.0 if k in ["town", "village", "crowd"] else 11.0)   # a town's bustle over its music
		create_tween().tween_property(pl, "volume_db", maxf(db, -60.0), 0.5)
	# The smiths at their work, heard from where they stand, by day
	var working := not night and clock >= 7.0 and clock < 19.0
	for sm in _smithies:
		if not is_instance_valid(sm):
			continue
		var on: bool = working and sm.global_position.distance_to(p) < 45.0
		if on and not sm.playing:
			sm.play(randf() * 25.0)
		elif not on and sm.playing:
			sm.stop()


## The waste's own six kinds of ruin, in the order the old draw used them, so a world's ruins are what they
## always were (the far lands' own kinds are laid by _plan_far_ruins, never in the waste).
const OLD_RUIN_KINDS := ["wreck", "shrine", "tower", "camp", "vault", "stones"]

## Ruins are scattered where the land is level enough to have once been lived on.
## The waste's old kinds of ruin each have RUIN_LOOKS looks (WDress.ruin_look). A ruin's look is its own id's, unless
## a ruin of its kind within LOOK_APART has it: then the one whose nearest such ruin is farthest off (a few passes,
## in the order the world laid them, so the nearest of a kind never look alike). Only how it is dressed changes; it
## stands where it stood, and its chests too. The named ruins keep their first.
const RUIN_LOOKS := 3
const LOOK_APART := 320.0
var _looks := {}   ## ruin id -> [look, where (Vector2), kind]

func _looks_ruin(o: Dictionary) -> bool:
	return str(o.kind) in OLD_RUIN_KINDS and not WPlaces.NAMED_RUINS.has(str(o.id)) and not o.has("far") and not o.has("isle")


func ruin_look(r: Dictionary) -> int:
	if not _looks_ruin(r):
		return 0
	if not _looks.has(r.id):
		_lay_looks()
	return int((_looks.get(r.id, [0]) as Array)[0])


## For each look, how near the nearest other ruin of this one's kind that has it (INF where none within LOOK_APART).
func _look_room(id: String, here: Vector2, kind: String) -> Array:
	var room: Array = []
	room.resize(RUIN_LOOKS)
	room.fill(INF)
	for o in _looks:
		var lk: Array = _looks[o]
		if o == id or lk[2] != kind:
			continue
		var d := (lk[1] as Vector2).distance_to(here)
		if d < LOOK_APART:
			room[lk[0]] = minf(float(room[lk[0]]), d)
	return room


## The roomiest look, its own first on a tie.
static func _roomiest(room: Array, first: int) -> int:
	var pick := first
	for k in RUIN_LOOKS:
		var l := (first + k) % RUIN_LOOKS
		if float(room[l]) > float(room[pick]):
			pick = l
	return pick


func _lay_looks() -> void:
	var order: Array = ruins.filter(func(o): return _looks_ruin(o) and not _looks.has(o.id))
	for o in order:
		var here := Vector2(o.pos.x, o.pos.z)
		var first := absi(hash(str(o.id) + ":look")) % RUIN_LOOKS
		_looks[o.id] = [_roomiest(_look_room(str(o.id), here, str(o.kind)), first), here, str(o.kind)]
	for pass_i in 6:
		var moved := false
		for o in order:
			var lk: Array = _looks[o.id]
			var room := _look_room(str(o.id), lk[1], lk[2])
			var best := _roomiest(room, int(lk[0]))
			if best != int(lk[0]) and float(room[best]) > float(room[lk[0]]):
				lk[0] = best
				moved = true
		if not moved:
			break


func _plan_ruins() -> void:
	_looks.clear()
	var r := RandomNumberGenerator.new()
	r.seed = world_seed + 4401
	ruins.clear()
	for k in WPlaces.NAMED_RUINS:
		var d: Dictionary = WPlaces.NAMED_RUINS[k]
		var rp := WPlaces.rpos(k)
		ruins.append({"id": k, "name": d.name, "kind": d.kind, "pos": Vector3(rp.x, 0, rp.y), "guard_day": 0})
	var kinds := OLD_RUIN_KINDS
	var tries := 0
	while ruins.size() < int(RUINS_N * WPlaces.K * WPlaces.K) + WPlaces.NAMED_RUINS.size() and tries < 4000:
		tries += 1
		var p := Vector2(r.randf_range(-880, 880), r.randf_range(-880, 880)) * WPlaces.K
		if not _clear_of_places(p, 110.0, 70.0):
			continue
		var t := terrain_probe(p)
		if t > 0.22:
			continue
		var nm: String = WPlaces.RUIN_WORDS_A[r.randi() % WPlaces.RUIN_WORDS_A.size()] + " " + WPlaces.RUIN_WORDS_B[r.randi() % WPlaces.RUIN_WORDS_B.size()]
		if ruins.any(func(o): return o.name == nm):
			continue
		ruins.append({"id": "r%d" % ruins.size(), "name": nm, "kind": kinds[r.randi() % kinds.size()], "pos": Vector3(p.x, 0, p.y), "guard_day": 0})
	# The far reaches: more ruins, picked over by no one. Their own dice, so older worlds keep theirs.
	var fr := RandomNumberGenerator.new()
	fr.seed = world_seed + 5503
	var far := 0
	tries = 0
	while far < int(RUINS_FAR * WPlaces.K * WPlaces.K) and tries < 8000:
		tries += 1
		var p := far_point(fr)
		if not _clear_of_places(p, 110.0, 70.0) or terrain_probe(p) > 0.22:
			continue
		if terrain.natural_coast and terrain._raw(p.x, p.y) < WIsles.SEA_Y + 8.0:
			continue   # the ragged coast took this spot: not a ruin under the sea
		var nm: String = WPlaces.RUIN_WORDS_A[fr.randi() % WPlaces.RUIN_WORDS_A.size()] + " " + WPlaces.RUIN_WORDS_B[fr.randi() % WPlaces.RUIN_WORDS_B.size()]
		if ruins.any(func(o): return o.name == nm):
			nm = "Far " + nm
			if ruins.any(func(o): return o.name == nm):
				continue
		ruins.append({"id": "r%d" % ruins.size(), "name": nm, "kind": kinds[fr.randi() % kinds.size()], "pos": Vector3(p.x, 0, p.y), "guard_day": 0})
		far += 1


# ------------------------------------------------------------------ the Order's keeps

## The Order's three keeps (WPlaces.KEEPS), one on the edge of each hard land, where the day-books of the beacon
## road are kept: past the old waste's edge (out of the near cover, ruins, nodes and barns), at danger 3 or 4, on
## level dry ground of that land alone, clear of every place, lair, landmark, road and node. Laid last of all,
## with their own dice and ids, so older worlds get them and keep everything else as it was. A land with no room
## for one has none (the step then wants one book fewer).
const KEEP_INNER := 1010.0   ## past the near waste's cover, ruins and barns (all within 950)
const KEEP_R := 11.0         ## how far a keep's walls and stones reach from its middle
## The keep's tries, in turn: [past the old edge only, least upright ground, most rise across the walls]
const KEEP_PASSES := [[true, 0.93, 2.2], [false, 0.93, 2.2], [true, 0.86, 3.5], [false, 0.86, 3.5], [false, 0.78, 5.0]]

func _plan_keeps() -> void:
	var edge := WTerrain.N * WTerrain.CELL * 0.5 - 80.0
	for land in WPlaces.KEEPS:
		var kd: Dictionary = WPlaces.KEEPS[land]
		var r := RandomNumberGenerator.new()
		r.seed = world_seed + 6262 + hash(land)
		var at = null
		# First where it belongs, past the old edge, on level ground; then anywhere in the land that is hard
		# enough; then on rougher ground (the Basalt Heights are seldom level)
		for pass_i in KEEP_PASSES.size():
			var ps: Array = KEEP_PASSES[pass_i]
			for t in 1500:
				var p := Vector2(r.randf_range(-edge, edge), r.randf_range(-edge, edge))
				if ps[0] and maxf(absf(p.x), absf(p.y)) < KEEP_INNER * WPlaces.K:
					continue
				if _keep_fits(p, land, ps[1], ps[2]):
					at = p
					break
			if at != null:
				break
		if at == null:
			continue
		var v: Vector2 = at
		ruins.append({"id": kd.id, "name": kd.name, "kind": "keep", "pos": Vector3(v.x, terrain.height_at(v.x, v.y), v.y), "guard_day": 0, "land": land})
		WPlaces.ruin_at[kd.id] = v


func _keep_fits(p: Vector2, land: String, upright := 0.93, rise := 2.2) -> bool:
	var p3 := Vector3(p.x, 0, p.y)
	if terrain.biome_name(p.x, p.y) != land or land_at(p3) != land or tier_at(p3) < 3:
		return false
	if not terrain.isle_at(p.x, p.y, 1.3).is_empty() or terrain.is_water(p.x, p.y, KEEP_R + 6.0):
		return false
	var y0: float = terrain.height_at(p.x, p.y)
	if y0 < WIsles.SEA_Y + 2.0 or terrain.normal_at(p.x, p.y).y < upright:
		return false
	for k in 16:
		var q := p + Vector2.from_angle(k * TAU / 8.0) * (KEEP_R if k < 8 else KEEP_R * 0.5)
		if terrain.biome_name(q.x, q.y) != land or absf(terrain.height_at(q.x, q.y) - y0) > rise or terrain.road_at(q.x, q.y) > 0.01:
			return false
	if terrain.road_at(p.x, p.y) > 0.01:
		return false
	if not _clear_of_places(p, 200.0, 120.0):
		return false
	if lairs.any(func(l): return Vector2(l.pos.x, l.pos.z).distance_to(p) < 140.0):
		return false
	if shrine_bowls.any(func(sb): return Vector2(sb.pos.x, sb.pos.z).distance_to(p) < 80.0):
		return false
	if _landmark_spots.any(func(q): return (q as Vector2).distance_to(p) < 90.0):
		return false
	if (get_meta("barn_spots", []) as Array).any(func(q): return (q as Vector2).distance_to(p) < 60.0):
		return false
	for nd in nodes:
		var np: Vector3 = nd.pos
		if absf(np.x - p.x) < KEEP_R + 3.0 and absf(np.z - p.y) < KEEP_R + 3.0:
			return false
	return true


## Whether a spot is within reach of a keep's walls.
func _in_keep(p: Vector2, reach: float) -> bool:
	for r in ruins:
		if r.kind == "keep" and Vector2(r.pos.x, r.pos.z).distance_to(p) < reach:
			return true
	return false


# ------------------------------------------------------------------ waysides

## Small finds that fill the empty stretches of the waste, so there is always something to walk to
## (the gameplay bible's rule 4: something every 200 to 300 m): a pilgrim's cairn, an overturned
## handcart, one who fell on the road, a dug cache. Each has a tall marker to be seen from a way off and
## one thing to search. Laid wherever the land is more than WAYSIDE_GAP from anything else, with their
## own dice, after everything older, so older worlds keep all they had.
const WAYSIDE_GAP := 150.0
const WAYSIDE_KINDS := {
	"cairn": {"name": "Pilgrim's cairn", "loot": "shrine"},
	"cart": {"name": "Overturned handcart", "loot": "caravan"},
	"fallen": {"name": "One who fell on the road", "loot": "corpse"},
	"cache": {"name": "Dug cache", "loot": "camp"},
}
var waysides: Array = []   ## {id, kind, pos}
var leavings: WLeavings    ## what the people of the waste left along its roads (WLeavings)
var _built_at: Array = []  ## where the fellowship had built when the world was raised: no wayside there


## Where a saved world's pieces stand (flat), to keep waysides out of anyone's camp.
static func _pieces_at(d: Dictionary) -> Array:
	var out: Array = []
	var pcs = d.get("pieces", {})
	if pcs is Dictionary:
		for pid in pcs:
			var p = pcs[pid]
			if p is Array and p.size() > 1 and p[1] is Vector3:
				out.append(Vector2(p[1].x, p[1].z))
	return out


func _plan_waysides() -> void:
	waysides.clear()
	var r := RandomNumberGenerator.new()
	r.seed = world_seed + 7717
	var cell := WAYSIDE_GAP
	var grid := {}   # a bucket for every cell, so the nearest-thing test only looks next door
	var put := func(q: Vector2) -> void:
		var k := Vector2i(floori(q.x / cell), floori(q.y / cell))
		if not grid.has(k):
			grid[k] = []
		grid[k].append(q)
	for k in WPlaces.SETTLEMENTS:
		put.call(WPlaces.spos(k))
	for bp in WPlaces.beacon_points():
		put.call(bp)
	for ru in ruins:
		put.call(Vector2(ru.pos.x, ru.pos.z))
	for l in lairs:
		put.call(Vector2(l.pos.x, l.pos.z))
	for sb in shrine_bowls:
		put.call(Vector2(sb.pos.x, sb.pos.z))
	var pts: Array = []
	var x := -1950.0 * WPlaces.K
	while x <= 1950.0 * WPlaces.K:
		var z := -1950.0 * WPlaces.K
		while z <= 1950.0 * WPlaces.K:
			pts.append(Vector2(x + r.randf_range(-20, 20), z + r.randf_range(-20, 20)))
			z += 60.0
		x += 60.0
	# The far lands past the rim, the same way
	for il in terrain.isles:
		var c: Vector2 = il.c
		var rad: float = float(il.r) * 0.85
		var gx := c.x - rad
		while gx <= c.x + rad:
			var gz := c.y - rad
			while gz <= c.y + rad:
				var q := Vector2(gx + r.randf_range(-20, 20), gz + r.randf_range(-20, 20))
				if q.distance_to(c) < rad and maxf(absf(q.x), absf(q.y)) > 1950.0 * WPlaces.K:
					pts.append(q)
				gz += 60.0
			gx += 60.0
	for i in range(pts.size() - 1, 0, -1):   # walked in a shuffled order, so they don't line up
		var j := r.randi_range(0, i)
		var t = pts[i]
		pts[i] = pts[j]
		pts[j] = t
	for q in pts:
		var k := Vector2i(floori(q.x / cell), floori(q.y / cell))
		var near := false
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				for o in grid.get(k + Vector2i(dx, dz), []):
					if (o as Vector2).distance_to(q) < WAYSIDE_GAP:
						near = true
		if near:
			continue
		var y: float = terrain.height_at(q.x, q.y)
		if y < WIsles.SEA_Y + 1.5 or terrain.is_water(q.x, q.y, 3.0) or terrain.normal_at(q.x, q.y).y < 0.86:
			continue
		if not _clear_of_places(q, 110.0, 60.0) or _built_at.any(func(b): return (b as Vector2).distance_to(q) < 40.0):
			continue
		var kinds := WAYSIDE_KINDS.keys()
		waysides.append({"id": "w_%d_%d" % [roundi(q.x), roundi(q.y)], "kind": kinds[r.randi() % kinds.size()], "pos": Vector3(q.x, y, q.y)})
		put.call(q)


func _build_wayside(wd: Dictionary) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(wd.id) + world_seed
	var n := Node3D.new()
	n.position = wd.pos
	n.rotation.y = rr.randf() * TAU
	add_child(n)
	# A tall pole with a rag on it: seen from a way off, the marker every wayside has
	var pole := _add(n, box(Vector3.ZERO, Vector3(0.1, 3.4, 0.1), _m.darkwood, false), Vector3(-1.6, 1.6, 0.4))
	pole.rotation.z = 0.12
	_add(n, box(Vector3.ZERO, Vector3(0.04, 0.6, 0.9), _m.cloth, false), Vector3(-1.4, 2.9, 0.85))
	match str(wd.kind):
		"cairn":
			for i in 5:
				var st := _add(n, sphere(Vector3.ZERO, 0.5 - i * 0.08, _m.stone, i == 0, 0.6), Vector3(rr.randf_range(-0.08, 0.08), 0.25 + i * 0.38, rr.randf_range(-0.08, 0.08)))
				st.rotation.y = rr.randf() * TAU
		"cart":
			var bed := _add(n, box(Vector3.ZERO, Vector3(1.2, 0.1, 1.8), _m.wood, true), Vector3(0.4, 0.5, -0.6))
			bed.rotation.z = 1.2
			var wheel := _add(n, cyl(Vector3.ZERO, 0.55, 0.1, _m.darkwood, false, -1.0, 10), Vector3(1.0, 0.55, 0.6))
			wheel.rotation.z = PI / 2   # one wheel still up on its axle
			_add(n, cyl(Vector3.ZERO, 0.55, 0.1, _m.darkwood, false, -1.0, 10), Vector3(1.7, 0.06, -1.4))
			_add(n, box(Vector3.ZERO, Vector3(0.08, 0.08, 1.8), _m.darkwood, false), Vector3(-0.4, 0.06, 1.3)).rotation.y = 0.4
		"fallen":
			_bones(n, Vector3(0.6, 0.0, -0.4), rr)
			_add(n, box(Vector3.ZERO, Vector3(0.7, 0.08, 1.1), _m.cloth, false), Vector3(0.3, 0.05, 0.2)).rotation.y = 0.6
		"cache":
			_add(n, sphere(Vector3.ZERO, 1.0, _m.soil, false, 0.35), Vector3(0.9, 0.05, 0.0))
			_add(n, box(Vector3.ZERO, Vector3(0.08, 1.2, 0.2), _m.rust, false), Vector3(1.6, 0.5, 0.6)).rotation.z = 0.4
	var cp := n.to_global(Vector3(0.0, 0.0, 1.4))
	cp.y = terrain.height_at(cp.x, cp.z)
	_crate(str(wd.id), cp, str(WAYSIDE_KINDS[wd.kind].loot), rr.randf() * TAU)


# ------------------------------------------------------------------ the Lighthouse chain (see WLights)

func _rq_house(by: int, i: int) -> void:
	if lights:
		lights.start(by, i)


func _w_house_hold(i: int, by: int) -> void:
	if lights:
		lights.holding(i, by)


func _w_house(i: int, ok: bool) -> void:
	if lights:
		lights.done(i, ok)


## A fog lane's lamp trimmed in time (WLights).
func _rq_house_trim(by: int, i: int) -> void:
	if lights:
		lights.trim(i)


func _w_house_gutter(i: int, what: int) -> void:
	if lights:
		lights.gutter(i, what)


## The barge wrecked on a Domes-lane rock stripped for its lamp-glass (WLights).
func _rq_house_wreck(by: int, i: int) -> void:
	if lights:
		lights.strip(by, i)


func _w_house_wreck(i: int) -> void:
	if lights:
		lights.stripped_now(i)


## The far isles and the Far Shores: nameless ruins over the whole of each, about one every 300 m,
## so there is always something to walk to (gameplay bible, rule 4). Their own dice and ids.
const FAR_RUINS := {"quiet": 8, "domes": 9, "frost": 40, "sun": 40, "steppe": 42}

var _spring_said := false
var hot_springs: Array = []   ## where the Frostmark's hot springs are: warm water against the cold
const SPRING_R := 3.4          ## how near the middle one must stand to be in the water

func in_hot_spring(p: Vector3) -> bool:
	for c in hot_springs:
		if Vector2(p.x - c.x, p.z - c.z).length() < SPRING_R and absf(p.y - c.y) < 2.5:
			return true
	return false


## Each land's own kinds of place, one for each of the old draw's seven (so a world's far ruins stand where they
## stood and keep their ids; only what they are changes). The first few of a land are its delves.
const FAR_KINDS := {
	"frost": ["hotspring", "longhouse", "raventree", "vent", "longhouse", "vent", "raventree"],
	"quiet": ["sign", "lenswork", "sleepers", "sign", "lenswork", "sign", "sleepers"],
	"domes": ["opendome", "trench", "pillbox", "trench", "opendome", "pillbox", "opendome"],
	"steppe": ["singring", "lonetree", "ford", "bellpost", "ford", "singring", "lonetree"],
	"sun": ["bonearch", "sundial", "lookout", "drywell", "sundial", "bonearch", "lookout"],
}
## A small land with few places takes its kinds in turn, so each is met (the Domes have but seven besides their
## delves; from 0.35, with pillboxes among them). Only what they are changes: they stand where they stood.
const FAR_CYCLE := {"domes": ["opendome", "trench", "pillbox"]}
const FAR_DELVES := {"frost": ["barrow", 3], "quiet": ["archive", 2], "domes": ["bunker", 2], "steppe": ["kurgan", 3], "sun": ["cistern", 3]}
const BARROW_DEAD := ["draugr", "rime_bones", "draugr"]   ## who keeps a barrow
## A delve's keepers: they rise inside it, in the passage and the room at its end, not about its door.
const DELVE_KEEPERS := {
	"barrow": BARROW_DEAD,
	"archive": ["archivist_hand", "flicker", "archivist_hand"],
	"bunker": ["tunnel_unlit", "tunnel_unlit", "unlit_gun"],
}
const KURGAN_GUARD := "mound_guard"                        ## who keeps a kurgan

var sing_rings: Array = []    ## the Pale Steppe's stone rings: [where, its hum, its light]. They hum at night.
var bell_posts: Array = []    ## the Pale Steppe's bell posts: [where, when it next rings]
const BELL_FAR := 420.0       ## how far off a bell post is heard ringing in the wind
var bells_far := 0            ## (testing aid) how many times a bell post was heard from far off
var _ring_said := false
const RING_R := 5.2            ## how near the middle one must stand to be inside a ring

func in_stone_ring(p: Vector3) -> bool:
	for sr in sing_rings:
		var c: Vector3 = sr[0]
		if Vector2(p.x - c.x, p.z - c.z).length() < RING_R and absf(p.y - c.y) < 3.0:
			return true
	return false


## Where a ford can be laid near q: the dry bank of a narrow river (not the sea), or null. No dice: the
## same every time.
func _ford_bank(q: Vector2):
	for rad in range(10, 170, 10):
		for k in 24:
			var dir := Vector2(cos(TAU * k / 24.0), sin(TAU * k / 24.0))
			var wp: Vector2 = q + dir * float(rad)
			if not terrain.is_water(wp.x, wp.y, 0.3):
				continue
			# A river, not the sea: dry ground again within a stone's throw across
			var across := -1.0
			for m in range(2, 44, 2):
				var o: Vector2 = wp + dir * float(m)
				if not terrain.is_water(o.x, o.y, -0.4):
					across = float(m)
					break
			if across < 0.0:
				continue
			# Back from the water to firm ground, a few steps up the bank
			for m in range(1, 30):
				var b: Vector2 = wp - dir * float(m)
				if terrain.height_at(b.x, b.y) > WIsles.SEA_Y + 0.7 and terrain.normal_at(b.x, b.y).y > 0.86:
					var back: Vector2 = b - dir * 2.5
					return back if terrain.height_at(back.x, back.y) > WIsles.SEA_Y + 0.8 else b
			return null
	return null


## Which way a ford's stones run: from its bank toward the nearest water.
func _ford_yaw(c: Vector3) -> float:
	for rad in range(2, 40, 2):
		for k in 32:
			var a := TAU * k / 32.0
			var o := Vector2(c.x, c.z) + Vector2(cos(a), sin(a)) * float(rad)
			if terrain.is_water(o.x, o.y, 0.0):
				return atan2(-(o.x - c.x), -(o.y - c.z))   # local -z points at the water
	return 0.0

const CISTERN_FOES := ["dust_choir", "glass_husk", "dust_choir"]   ## who rises in a dry cistern
## Where a dry cistern's foes rise, in its own frame: on the tank's floor, and in the store at the back.
const CISTERN_RISE := [Vector3(1.6, 0, 1.6), Vector3(2.5, 0, -5.3)]

func _plan_far_ruins() -> void:
	var kinds := ["wreck", "shrine", "tower", "camp", "stones", "camp", "shrine"]
	for il in terrain.isles:
		if not FAR_RUINS.has(il.key):
			continue
		var r := RandomNumberGenerator.new()
		r.seed = world_seed + 8808 + hash(str(il.key))
		var want: int = FAR_RUINS[il.key]
		var made := 0
		var delves := 0
		for tries in want * 40:
			if made >= want:
				break
			var a := r.randf() * TAU
			var q: Vector2 = il.c + Vector2(cos(a), sin(a)) * sqrt(r.randf()) * float(il.r) * 0.82
			var y: float = terrain.height_at(q.x, q.y)
			if y < WIsles.SEA_Y + 1.5 or terrain.normal_at(q.x, q.y).y < 0.86:
				continue
			if not _clear_of_places(q, 110.0, 190.0 if float(il.r) > 800.0 else 120.0, true):
				continue
			if lairs.any(func(l): return q.distance_to(Vector2(l.pos.x, l.pos.z)) < 60.0):
				continue
			var wd: Array = WIsles.THEMES[il.key].words
			var nm: String = str(wd[0][r.randi() % wd[0].size()]) + " " + str(wd[1][r.randi() % wd[1].size()])
			if ruins.any(func(o): return o.name == nm):
				continue
			var ki := r.randi() % kinds.size()
			var kind: String = kinds[ki]
			if FAR_KINDS.has(il.key):
				kind = FAR_KINDS[il.key][ki]
				if FAR_CYCLE.has(il.key):
					kind = FAR_CYCLE[il.key][(made - delves) % FAR_CYCLE[il.key].size()]
				# The first few are its delves, unless a later place's clearing will take that spot
				if FAR_DELVES.has(il.key) and delves < int(FAR_DELVES[il.key][1]) and not _in_late_clearing(q):
					kind = FAR_DELVES[il.key][0]
					delves += 1
			if kind == "ford":
				# A ford stands at a river's bank; with no river near, a bell post stands where it would have been
				var bank = _ford_bank(q)
				if bank is Vector2 and _clear_of_places(bank, 110.0, 190.0 if float(il.r) > 800.0 else 120.0, true) \
						and not lairs.any(func(l): return (bank as Vector2).distance_to(Vector2(l.pos.x, l.pos.z)) < 60.0):
					q = bank
					y = terrain.height_at(q.x, q.y)
				else:
					kind = "bellpost"
			ruins.append({"id": "fs_%s_%d" % [il.key, made], "name": nm, "kind": kind, "pos": Vector3(q.x, y, q.y), "guard_day": 0, "far": il.key})
			made += 1
	# The second places of the Far Shores take their clearing: what stood there gives way
	for k in WPlaces.SETTLEMENTS:
		if WPlaces.SETTLEMENTS[k].get("second", false) or WPlaces.SETTLEMENTS[k].get("camp", false):
			var sp := WPlaces.spos(k)
			ruins = ruins.filter(func(ru): return not ru.has("far") or Vector2(ru.pos.x, ru.pos.z).distance_to(sp) > 90.0)
	# Their spots, for the directions in the far lands' tales
	for ru in ruins:
		if ru.has("far"):
			WPlaces.ruin_at[ru.id] = Vector2(ru.pos.x, ru.pos.z)


## Whether a far ruin's spot lies in the clearing of a place added later (a second town, an isle's camp),
## where it gives way.
func _in_late_clearing(q: Vector2) -> bool:
	for k in WPlaces.SETTLEMENTS:
		if WPlaces.SETTLEMENTS[k].get("second", false) or WPlaces.SETTLEMENTS[k].get("camp", false):
			if q.distance_to(WPlaces.spos(k)) <= 90.0:
				return true
	return false


## Shader warm-up: under the opening fade, the first fire, blast, burst and muzzle flash are drawn once
## out of sight of the player's eye, so the first real one in a fight does not hitch while it compiles.
func _warm_up(force := false) -> void:
	# Only while the opening fade still hides it: on this machine's own world, not a joiner's late one
	if not force and (Net.dedicated or DisplayServer.get_name() == "headless" or not Net.authority()):
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	hush = true
	# Everything the warm-up lays down is taken away again once drawn: a blast's smoke lives two seconds and
	# more, and the loading screen lifts sooner, so a new pilgrim's first sight was a dark cloud over the
	# crosshair (the first-hour pass, 1 January 2027)
	var made: Array = []
	var keep := func(n: Node): if n.get_script() == null: made.append(n)
	child_entered_tree.connect(keep)
	var fwd := -cam.global_transform.basis.z
	var at := cam.global_position + fwd * 5.0
	burst(at, Color(0.6, 0.05, 0.03))
	Arms.flame_jet(self, at, fwd, true)
	Arms.blast_fx(self, at + fwd * 3.0, 1.5)
	_w_slam_fx(at, 2.0)
	var forms := SculptForm.warm(self, at + fwd * 2.0)   # the forms drawn in code: their skins, crowds and paint
	var wpn = player.weapon
	if wpn and wpn._flash_mesh:
		wpn._flash_mesh.visible = true
	child_entered_tree.disconnect(keep)
	await get_tree().process_frame
	await get_tree().process_frame
	if wpn and wpn._flash_mesh:
		wpn._flash_mesh.visible = false
	for n in made:
		if is_instance_valid(n):
			n.queue_free()
	for n in forms:
		if is_instance_valid(n):
			n.queue_free()
	hush = false


## The kinds of foe drawn once already on this machine. The first of each kind costs 25 to 40 ms to make, and
## the frame after it more (its body built, its pictures read); later ones cost a tenth of that. So each kind is
## made once out of sight: the land's own while the world opens, the rest one at a time while nothing is near.
var _warmed := {}
var _warm_t := 8.0
var _warming := 0
const WARM_EVERY := 3.0     ## seconds between two kinds made in the quiet
const WARM_CLEAR := 90.0    ## no live foe this near the pilgrim, or the warming waits

## Makes each of `kinds` once, far overhead and silent, a frame each, then lets it go. Never a foe of the
## fellowship: it is no one's but this machine's, and nothing counts it.
func warm_foes(kinds: Array) -> void:
	for k in kinds:
		k = str(k)
		if _warmed.has(k) or not (LesserSpeeb.KINDS.has(k) or LesserSpeeb.VARIANTS.has(k)) or k in ["saucer", "unseen", "box_cat"]:
			continue
		_warmed[k] = true
		if not is_instance_valid(player):
			return
		var codes: Array = Game.lesser.keys()
		var e := LesserSpeeb.new().setup(codes[randi() % codes.size()], k, self)
		e.puppet = true
		e.position = player.global_position + Vector3(0, 400.0, 0)
		_warming += 1
		hush = true
		add_child(e)
		await get_tree().process_frame
		await get_tree().process_frame
		_warming -= 1
		if _warming == 0:
			hush = false
		if is_instance_valid(e):
			e.queue_free()


## (Each frame) In a quiet moment, one more kind not yet made.
func _warm_tick(delta: float) -> void:
	if Net.dedicated or not ready_world or not is_instance_valid(player):
		return
	_warm_t -= delta
	if _warm_t > 0.0:
		return
	_warm_t = WARM_EVERY
	var me := player.global_position
	for e in enemies:
		if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(me) < WARM_CLEAR:
			return
	if settlement_at(me) != "":
		return   # (not in a town: its frames are the dearest already, and no foe is met there; out on the road instead)
	for k in LesserSpeeb.KINDS.keys() + LesserSpeeb.VARIANTS.keys():
		if not _warmed.has(k) and not k in ["saucer", "unseen", "box_cat"]:
			warm_foes([k])
			return
	_warm_t = INF   # every kind is made: nothing more to do


## A few deep bays where the sea comes into the land, each well clear of every place laid out.
func _plan_bays(sd: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = sd + 9191
	var spots: Array = [WPlaces.start]
	for k in WPlaces.SETTLEMENTS:
		spots.append(WPlaces.spos(k))
	spots.append_array(WPlaces.beacon_points())
	for ru in ruins:
		if not ru.has("isle"):
			spots.append(Vector2(ru.pos.x, ru.pos.z))
	for l in lairs:
		spots.append(Vector2(l.pos.x, l.pos.z))
	var want := 6
	for t in 200:
		if terrain.bays.size() >= want:
			break
		var a := r.randf() * TAU
		var d := Vector2(cos(a), sin(a))
		var c := d / maxf(absf(d.x), absf(d.y)) * 1980.0 * WPlaces.K
		var rad := r.randf_range(420.0, 720.0) * WPlaces.K
		var clear := true
		for sp in spots:
			if (sp as Vector2).distance_to(c) < rad * 0.82 + 50.0:   # past that the sea hardly reaches
				clear = false
				break
		for b in terrain.bays:
			if (b[0] as Vector2).distance_to(c / WPlaces.K) < (rad / WPlaces.K + float(b[1])) * 0.8:
				clear = false
		if clear:
			terrain.bays.append([c / WPlaces.K, rad / WPlaces.K])   # kept in the land's own measure (WTerrain._raw_u)


## A tree or a rock that fell on a road is moved to its verge.
func _off_the_road(nd: Dictionary) -> void:
	var p: Vector3 = nd.pos
	if terrain.road_at(p.x, p.z) < 0.2:
		return
	for k in 8:
		var a := k * TAU / 8.0
		var q := p + Vector3(cos(a), 0, sin(a)) * 7.0
		if terrain.road_at(q.x, q.z) < 0.05:
			q.y = terrain.height_at(q.x, q.z)
			nd.pos = q
			nd.node.position = q
			return


## Where a road leaves a town, a post names where it goes.
func _build_signposts() -> void:
	for rd in WPlaces.roads:
		var pts: PackedVector2Array = rd[2]
		for end in [0, 1]:
			var here: String = rd[end]
			var there: String = rd[1 - end]
			var k := 6 if end == 0 else pts.size() - 7
			var nxt := k + (1 if end == 0 else -1)
			if k < 0 or k >= pts.size() or nxt < 0 or nxt >= pts.size():
				continue
			var at: Vector2 = pts[k]
			var dir: Vector2 = (pts[nxt] - at).normalized()
			var side := Vector2(-dir.y, dir.x) * 4.5
			var n := Node3D.new()
			n.position = gpos(at + side)
			add_child(n)
			_add(n, box(Vector3.ZERO, Vector3(0.18, 2.6, 0.18), _m.darkwood, true), Vector3(0, 1.3, 0))
			var arm := Node3D.new()
			arm.rotation.y = atan2(-dir.y, dir.x)
			_add(n, arm, Vector3(0, 2.1, 0))
			_add(arm, box(Vector3.ZERO, Vector3(1.6, 0.34, 0.06), _m.wood, false), Vector3(0.7, 0, 0))
			for face in [1.0, -1.0]:
				var l := Label3D.new()
				l.text = WPlaces.SETTLEMENTS[there].name
				l.font_size = 40
				l.pixel_size = 0.004
				l.modulate = Color(0.95, 0.9, 0.8)
				l.outline_size = 6
				l.position = Vector3(0.7, 0, 0.04 * face)
				l.rotation.y = 0.0 if face > 0 else PI
				l.width = 380.0
				l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				l.visibility_range_end = 60.0
				arm.add_child(l)


## Small things are not drawn from far off: the waste is wide, and the eye cannot hold it all.
## Gathers the still pieces of what was just built (children from i0 on) into a few meshes (see WBatch).
func _batch_since(i0: int) -> void:
	var roots: Array = []
	for i in range(i0, get_child_count()):
		roots.append(get_child(i))
	var keep := {}
	for id in crates:
		if crates[id].get("lid") != null:
			keep[crates[id].lid] = true
	WBatch.merge(self, roots, keep)


func _fade_far(n: Node, dist: float) -> void:
	if n is GeometryInstance3D and n.visibility_range_end <= 0.0:
		n.visibility_range_end = dist
	for c in n.get_children():
		_fade_far(c, dist)


## The small lamps (reach under 12 m) that were made with no fade go out past LAMP_FADE m, so the GPU does not light
## and shade every house lamp and camp fire in view at any distance; a town still glows from well off (Stefan's call,
## 26 December: 250 m). Lamps that already fade, and the big lights (beacons, lighthouses), are left as they are.
const LAMP_FADE := 250.0

static func fade_far_lamps(root: Node) -> int:
	var n := 0
	for l in root.find_children("*", "Light3D", true, false):
		if l is DirectionalLight3D or (l as Light3D).distance_fade_enabled:
			continue
		var reach: float = l.omni_range if l is OmniLight3D else (l.spot_range if l is SpotLight3D else 99.0)
		if reach >= 12.0:
			continue
		var fl := l as Light3D
		fl.distance_fade_enabled = true
		fl.distance_fade_begin = LAMP_FADE
		fl.distance_fade_length = 30.0
		n += 1
	return n


## A point in the far reaches: beyond the old rim, inside the new one.
static func far_point(r: RandomNumberGenerator, inner := 1010.0, outer := 1860.0) -> Vector2:
	while true:
		var p := Vector2(r.randf_range(-outer, outer), r.randf_range(-outer, outer)) * WPlaces.K
		if maxf(absf(p.x), absf(p.y)) > inner * WPlaces.K:
			return p
	return Vector2.ZERO


## How steep the raw land is at a point, before any flattening.
func terrain_probe(p: Vector2) -> float:
	var a := terrain.legacy_raw(p.x - 6, p.y)
	var b := terrain.legacy_raw(p.x + 6, p.y)
	var c := terrain.legacy_raw(p.x, p.y - 6)
	var d := terrain.legacy_raw(p.x, p.y + 6)
	return maxf(absf(a - b), absf(c - d)) / 12.0


## Whether a point lies within the city's wall (and pad paces past it): the waste's litter, its scrub and trees,
## its tar and its lone barns are kept out (0.41). Not used where a place was laid out by it before, so ids keep.
func in_city(p: Vector2, pad := 4.0) -> bool:
	var k := town_build.city_key()
	if k == "":
		return false
	return p.distance_to(WPlaces.spos(k)) < float(WPlaces.SETTLEMENTS[k].radius) + pad


func _clear_of_places(p: Vector2, settle_r: float, other_r: float, skip_second := false) -> bool:
	for k in WPlaces.SETTLEMENTS:
		if skip_second and (WPlaces.SETTLEMENTS[k].get("second", false) or WPlaces.SETTLEMENTS[k].get("camp", false)):
			continue   # a later place: the far ruins stand where they stood before it, then make way for it
		if p.distance_to(WPlaces.spos(k)) < settle_r:
			return false
	for bp in WPlaces.beacon_points():
		if p.distance_to(bp) < other_r:
			return false
	for ru in ruins:
		if p.distance_to(Vector2(ru.pos.x, ru.pos.z)) < other_r:
			return false
	if p.distance_to(WPlaces.start) < 40.0:
		return false
	return true


## The radius a settlement was laid out with before the city grew (0.41): what is drawn from the world's dice is
## kept clear of this, so a world from before keeps every place where it stood.
func lay_r(k: String) -> float:
	var s: Dictionary = WPlaces.SETTLEMENTS[k]
	return float(s.get("inner", s.radius))


## A settlement's own ward: the old palisade (a city's inner ward), within which its houses and people stand.
func ward_r(k: String) -> float:
	return lay_r(k)


## The ruins the city's wall now stands over (0.41) are moved out past it, on the same bearing: their ids and their
## stories stay theirs. Resource spots within the wall are taken away (see _scatter_nodes).
func _clear_city_ground() -> void:
	for k in WPlaces.SETTLEMENTS:
		var s: Dictionary = WPlaces.SETTLEMENTS[k]
		if not s.get("city", false):
			continue
		var c := WPlaces.spos(k)
		var out_r: float = float(s.radius) + 28.0
		for r in ruins:
			var p := Vector2(r.pos.x, r.pos.z)
			if p.distance_to(c) < out_r:
				var dir := (p - c).normalized() if p.distance_to(c) > 1.0 else Vector2(1, 0)
				var q := c + dir * out_r
				for t in 24:
					# Off the gate roads, and not on top of another ruin
					q = c + dir * out_r
					if absf(dir.x) >= 0.2 and not ruins.any(func(o): return o != r and Vector2(o.pos.x, o.pos.z).distance_to(q) < 30.0):
						break
					dir = dir.rotated(TAU / 24.0)
				r.pos = Vector3(q.x, r.pos.y, q.y)
				if WPlaces.ruin_at.has(r.id):
					WPlaces.ruin_at[r.id] = q


func _clear_city_nodes() -> void:
	for k in WPlaces.SETTLEMENTS:
		var s: Dictionary = WPlaces.SETTLEMENTS[k]
		if not s.get("city", false):
			continue
		var c := WPlaces.spos(k)
		for nd in nodes:
			if Vector2(nd.pos.x, nd.pos.z).distance_to(c) < float(s.radius) + 6.0 and is_instance_valid(nd.node):
				nd.node.position.y -= 400.0   # (kept, so every other spot keeps its number in the save)
				if nd.body is CollisionObject3D:
					nd.body.collision_layer = 0


func settlement_at(p: Vector3, extra := 0.0) -> String:
	for k in WPlaces.SETTLEMENTS:
		var s: Dictionary = WPlaces.SETTLEMENTS[k]
		if Vector2(p.x, p.z).distance_to(WPlaces.spos(k)) < s.radius + extra:
			return k
	return ""


# ------------------------------------------------------------------ beacons

func _build_beacon(i: int) -> void:
	var b: Dictionary = WPlaces.BEACONS[i]
	var c := gpos(WPlaces.bpos(i))
	var n := Node3D.new()
	n.position = c
	add_child(n)
	for k in 3:
		var step := cyl(Vector3.ZERO, 5.0 - k * 1.2, 0.6, _m.darkstone, true, -1.0, 12)
		step.reparent(n, false)
		step.position = Vector3(0, 0.3 + k * 0.6, 0)
	var col := cyl(Vector3.ZERO, 1.0, 9.0, _m.stone, true, 0.75, 10)
	col.reparent(n, false)
	col.position = Vector3(0, 6.3, 0)
	var bowl := cyl(Vector3.ZERO, 1.9, 0.9, _m.iron, true, 1.0, 14)
	bowl.reparent(n, false)
	bowl.position = Vector3(0, 11.2, 0)
	var crr := RandomNumberGenerator.new()
	crr.seed = i * 977 + 13
	var coals := WFireKit.coal_bed(1.6, crr, false)   # (a heap of dead coals in the bowl, under the fire to come)
	coals.position = Vector3(0, 11.5, 0)
	n.add_child(coals)
	# The beacon's fire burns white, as the old oil did
	var flame := WFire.make(4.8, true, false, Color(1.0, 0.78, 0.42))
	flame.position = Vector3(0, 11.4, 0)
	flame.visible = false
	n.add_child(flame)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.92, 0.75)
	light.light_energy = 0.0
	light.omni_range = 60.0
	light.omni_attenuation = 0.6
	light.position = Vector3(0, 13, 0)
	n.add_child(light)
	# A pale pillar of light, seen across the waste once kindled
	var beam := landmark_column(Color(1.0, 0.86, 0.6, 0.3), 260.0, 1.3, true)
	beam.position = Vector3(0, 142, 0)
	beam.visible = false
	n.add_child(beam)
	var lbl := label3d(b.name, c + Vector3(0, 3.6, 5.4), 0.6, Color(0.85, 0.82, 0.75), 0.0, true)
	lbl.visibility_range_end = 40.0
	var a := Area3D.new()
	a.collision_layer = 16
	a.collision_mask = 0
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = 1.5
	sh.height = 3.0
	cs.shape = sh
	a.add_child(cs)
	a.position = Vector3(0, 2.4, 0)
	n.add_child(a)
	personal_interactable(a, "", func(): _beacon_touched(i))
	# A second place at the bowl's foot: an ember to carry, for a fellowship of two or more
	var ea := Area3D.new()
	ea.collision_layer = 16
	ea.collision_mask = 0
	var ecs := CollisionShape3D.new()
	var esh := SphereShape3D.new()
	esh.radius = 0.8
	ecs.shape = esh
	ea.add_child(ecs)
	ea.position = Vector3(2.2, 0.8, 0)
	n.add_child(ea)
	personal_interactable(ea, "", func(): _ember_take(i))
	# A dead beacon is a goal on the horizon: a thin column of red smoke that stands over the waste
	var dark := landmark_column(Color(0.75, 0.22, 0.12, 0.16), 220.0, 0.9)
	dark.position = Vector3(0, 122, 0)
	n.add_child(dark)
	beacon_nodes.append({"node": n, "flame": flame, "light": light, "beam": beam, "area": a, "pos": c, "dark": dark, "ember_area": ea})
	_beacon_prompt(i)


func _beacon_prompt(i: int) -> void:
	if beacon_nodes.size() <= i:
		return
	var a: Area3D = beacon_nodes[i].area
	var ea: Area3D = beacon_nodes[i].get("ember_area")
	if ea:
		ea.set_meta("prompt", "Take an ember to a dark beacon (needs an escort)" if i in lit and ember_by == 0 and next_dark_beacon(beacon_nodes[i].pos) >= 0 else "")
	if ember_by == Net.me() and not i in lit and not vigils.has(i):
		a.set_meta("prompt", "Kindle the beacon with the ember")
		return
	if i in lit and flame_of(i) < 0.95 and i in my_kindled():
		a.set_meta("prompt", "Tend the flame (lamp oil): it burns low")
	elif i in lit:
		a.set_meta("prompt", "Walk the beacon road" if i in my_kindled() else "Keep a vigil here (its boon is yours)")
	elif vigils.has(i):
		a.set_meta("prompt", "")
	elif not key_for(i).is_empty():
		a.set_meta("prompt", ("The bowl is warded: it wants %s" if bowl_warded(i) else "The bowl is fouled: it wants %s") % key_text(i))
	else:
		a.set_meta("prompt", "Kindle the beacon (Beacon Oil)")


func _beacon_touched(i: int) -> void:
	if i in lit:
		if not i in my_kindled():
			# Lit by the fellowship while this pilgrim was elsewhere: a vigil here keeps its credit
			_keep_credit(i)
			award("beacon", 0.5)
			hud.notify("You keep a vigil at %s. Its credit is yours now." % WPlaces.BEACONS[i].name)
			char_save_soon()
			_beacon_prompt(i)
			return
		if not skills.boon_offer.is_empty():
			ui.open_boons(WPlaces.BEACONS[i].name)
			return
		if flame_of(i) < 0.95:
			tend_beacon(i)   # the Second Vow: a guttering fire is fed, not kindled again
			return
		ui.open_travel()
		return
	if vigils.has(i):
		return
	if i == 8 and lit.size() < 8:
		hud.say("The ninth bowl will not take even an ember while any other beacon stands dark." if ember_by == Net.me() else "The ninth bowl is choked with black earth. It will not take a flame while any other beacon stands dark.", 5.0)
		return
	# After the turn the Mouth's breath fouls the dark bowls: each wants a key from beyond the shore
	var key := key_for(i)
	if not key.is_empty() and not _has_key(key):
		if bowl_warded(i):
			hud.say("The Order warded this bowl with a great one's fire. It will not take %s until %s goes in first." % ["an ember" if ember_by == Net.me() else "oil", key_text(i)], 6.0)
		else:
			hud.say("The Mouth has breathed on this bowl. It is fouled, and will not take %s until %s goes in first." % ["an ember" if ember_by == Net.me() else "oil", key_text(i)], 6.0)
		return
	var paid: Array = _pay_key(key)
	if ember_by == Net.me():
		_paid_out(i, paid)
		shared("_rq_ember_kindle", [Net.me(), i, paid])
		return
	if inv.count("beacon_oil") <= 0:
		give(paid)
		hud.say("The bowl is cold and dry. It wants beacon oil, rendered in the old measure.", 4.5)
		return
	inv.take("beacon_oil", 1)
	_paid_out(i, [["beacon_oil", 1]] + paid)
	shared("_rq_kindle", [Net.me(), i, skills.vigil_mult(), paid])


func _rq_kindle(by: int, i: int, vm := 1.0, key: Array = []) -> void:
	if not Net.authority():
		return
	var paid: Array = [["beacon_oil", 1]] + key
	if i in lit or vigils.has(i) or not _key_fits(i, key):
		Net.call_peer(by, "_w_give", [paid])   # someone was there first, or the key is not the one: it all goes back
		return
	var t := (90.0 if i < 8 else 150.0) * clampf(vm, 0.7, 1.0)
	vigil_paid[i] = {"by": by, "items": paid}
	if second_front(beacon_nodes[i].pos, false, i) != null:
		t = maxf(t, FRONT_VIGIL)   # both halves need time: the defenders to ride back, the bowl to hold
	shared("_w_vigil", [i, t])


const FRONT_AT := 5
const FRONT_VIGIL := 240.0   ## a vigil with a second front lasts at least this long
const FRONT_CAP := 480.0     ## and a front is held after this long whatever is left of it
var fronts := {}             ## host: vigil (beacon) -> {at, t, want, came, fought}
var vigil_paid := {}         ## host: vigil (beacon) -> {by, items}: given back if the flame gutters
## (each pilgrim) beacon -> {items, at, on}: the oil and key this pilgrim poured into a vigil still burning. A vigil
## is not kept in a save, so a game closed (or a host gone) before it ends would lose them for good, and a key
## (a heart, the Fleet Log, a trophy) may not come again: the pack is written with them still in it (review, part 5).
var _my_paid := {}
var _my_bowl := {}   ## (each pilgrim) land -> {at, on}: the lamp oil poured into a shrine-bowl's vigil or trial under way


## A bowl's vigil or trial has begun: if this pilgrim's oil went in a moment ago, it is in this one.
func _bowl_paid_on(land: String) -> void:
	if _my_bowl.has(land):
		if Time.get_ticks_msec() - int(_my_bowl[land].at) < 15000:
			_my_bowl[land].on = true
		else:
			_my_bowl.erase(land)


func _paid_out(i: int, items: Array) -> void:
	_my_paid[i] = {"items": items.duplicate(true), "at": Time.get_ticks_msec(), "on": false}


## The pack as it is kept: what is poured into a vigil still burning counts as still carried.
func _pack_kept() -> Array:
	var back: Array = []
	for i in _my_paid:
		if bool(_my_paid[i].on) and vigils.has(i):
			back.append_array(_my_paid[i].items)
	for land in _my_bowl:
		if bool(_my_bowl[land].on) and (bowl_vigils.has(land) or (trials and trials.active(land))):
			back.append(["oil", 1])
	if back.is_empty():
		return inv.to_data()
	var pk := Inventory.new(inv.general_size())
	pk.from_data(inv.to_data())
	for it in back:
		pk.add(str(it[0]), int(it[1]))
	return pk.to_data()


## Host: which pilgrim a target is (the host's own player, or a friend's avatar).
func pid_of(t: Node3D) -> int:
	if t == player:
		return Net.me()
	for id in avatars:
		if avatars[id] == t:
			return int(id)
	return 0


## Host: a front is held once its raid has all come and no raider stands in the camp's ground, or at the cap.
func _front_held(i: int) -> bool:
	if not fronts.has(i):
		return true
	var f: Dictionary = fronts[i]
	if float(f.t) >= FRONT_CAP:
		return true
	if int(f.came) < int(f.want):
		return false
	for e in enemies:
		if is_instance_valid(e) and e.is_alive() and e.has_meta("raid") and e.global_position.distance_to(f.at) < BASE_SAFE + 30.0:
			return false
	return true


## Host: those in the camp's ground while its front is fought share in the beacon's credit.
func _front_tick(i: int, delta: float) -> void:
	if not fronts.has(i):
		return
	var f: Dictionary = fronts[i]
	f.t = float(f.t) + delta
	if _front_held(i):
		if not f.get("held", false):
			f.held = true
			shared("_w_note", ["The camp is held. Back to the beacon."])
		return
	for t in targets():
		if t.global_position.distance_to(f.at) < BASE_SAFE + 30.0:
			var id := pid_of(t)
			if id != 0:
				f.fought[id] = true   ## pilgrims in the fellowship before a vigil opens a second front

## A fellowship of five or more is big enough to split: while the vigil burns, the forms fall on the
## camp nearest it as well, so some must ride back to hold it. Returns the camp's place, or null.
func second_front(vigil_at: Vector3, force := false, vi := -1):
	if not Net.authority() or (Net.pilgrims().size() < FRONT_AT and not force):
		return null
	var best := -1
	var bd := 1500.0
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind != "campfire" or raiding.has(pid):
			continue
		var d: float = pc.pos.distance_to(vigil_at)
		if d > 120.0 and d < bd:
			bd = d
			best = pid
	if best < 0:
		return null
	var c: Vector3 = pieces[best].pos
	raiding[best] = 120.0
	shared("_w_front", [c])
	var roster: Array = forms_at(c)
	var want: int = WCrowd.scale(self, 6 + mini(nights, 6))
	var f := {"at": c, "t": 0.0, "want": want, "came": 0, "fought": {}}
	if vi >= 0:
		fronts[vi] = f
	for k in want:
		get_tree().create_timer(randf_range(8.0, 40.0), false).timeout.connect(func():
			if is_instance_valid(self):
				f.came = int(f.came) + 1
				var e = _spawn_near(roster[randi() % roster.size()], c, rise_at("raid").x, rise_at("raid").y, true, true)
				if e:
					e.set_meta("raid", true)
					e.set_meta("night_raid", true))
	return c


func _w_front(at: Vector3) -> void:
	sfx("bell", -2)
	var d := int(player.global_position.distance_to(at))
	hud.alert_banner("A second front", "While the beacon burns, your camp %d m away is attacked. Send some back to hold it." % d if d > 40 else "Your camp is attacked. Hold it while the others keep the vigil.")


## The oil is poured and the flame taken; now the night comes for it, and the flame must be kept.
func _w_vigil(i: int, t: float) -> void:
	vigils[i] = t
	if _my_paid.has(i):
		if Time.get_ticks_msec() - int(_my_paid[i].at) < 15000:
			_my_paid[i].on = true   # my oil and key are in this vigil
		else:
			_my_paid.erase(i)   # an old ask the host turned down (and gave back): this vigil is someone else's
	var b: Dictionary = beacon_nodes[i]
	b.flame.visible = true
	b.flame.scale = Vector3.ONE * 0.3
	b.light.light_energy = 1.0
	_beacon_prompt(i)
	sfx("bell", -2, b.pos)
	if player.global_position.distance_to(b.pos) < 120.0:
		hud.say("The oil takes. A small white flame stands in the bowl, and the dark leans toward it. Keep it until it holds.", 6.0)
	if i == 8:
		hud.say("The ninth flame takes, and the ground beneath it groans. Something is climbing out of the mouth to put it out.", 7.0)
		finale.begin()
	_vigil_waves[i] = 0


## who: the pilgrims the host credits (near the bowl as it caught, or fought at its front); null for the old reckoning.
func _w_vigil_end(i: int, ok: bool, who = null) -> void:
	vigils.erase(i)
	_my_paid.erase(i)   # burned in, or given back by the host
	if i == 8:
		finale.end()
	if ok:
		award("beacon")
		if music:
			music.beacon_swell()
	var b: Dictionary = beacon_nodes[i]
	if ok:
		var most0 := most_lit()
		if not i in lit:
			lit.append(i)
			smokeways.on_beacon(i)
			if is_instance_valid(player) and player.relics:
				player.relics.add_faith(FAITH_BEACON)
		flags["clean_%d" % i] = true   # its key went in: it stays clean, even if the fire goes out
		WNews.note(self, "lit")   # the towns saw it from their walls (WNews)
		flags["most_lit"] = maxi(int(flags.get("most_lit", 0)), lit.size())
		if most_lit() > most0:
			_verb_gained(most_lit())
		_light_beacon(i, true)
		sfx("choir", 0, b.pos)
		if player.global_position.distance_to(b.pos) < 200.0:
			hud.say("%s burns again. The night will not come within sight of it." % WPlaces.BEACONS[i].name, 6.0)
		else:
			hud.notify("%s has been kindled." % WPlaces.BEACONS[i].name)
		quests.on_event("lit", {"beacon": i})
		if Net.authority():
			_clear_near(b.pos, WPlaces.BEACON_SAFE)
			if most_lit() >= WBowls.FIRES:
				quests.offer_stories()   # the Far Shores' tellers speak of their shrine-bowls
		_beacon_payoff(i, who)
		if lit.size() >= TURN_AT and not flags.has("turned"):
			get_tree().create_timer(9.0, false).timeout.connect(_the_turn)
	else:
		b.flame.visible = false
		b.light.light_energy = 0.0
		hud.notify("The flame at %s guttered out. What was poured goes back to the one who poured it." % WPlaces.BEACONS[i].name)
	_beacon_prompt(i)


# ------------------------------------------------------------------ what each fire lets you do

## Each fire, counted by the most that have ever burned in the world, opens a new thing to do (gameplay
## bible: "every milestone pays with a new verb"). World things go by the world's count; boons stay personal.
const FIRE_VERBS := {
	1: ["Ride", "Strays come near the towns. Feed one meat three times and it is yours to ride."],
	2: ["Survey", "From a high place you see ruins and lairs far off, and they go on your map."],
	3: ["Grow", "Planter boxes can be built: seeds, and fields of your own."],
	4: ["Travel", "Waystones can be built: two of one name lead to each other."],
	5: ["Sail", "The Sloop-wright's book: the sloop can be made at a bench."],
	6: ["Voyage", "The Longboat-wright's book: eight seats, for long voyages."],
	7: ["Discern", "Hidden and unseen enemies near you show on your compass."],
	8: ["Bulwark", "Each night, the beacons' blessing takes the first blow that would land on you."],
	9: ["Choose", "The Ferryman's Way is open: go down to the Tenth Hall."],
}
const VERB_BOOKS := {5: "book_ship", 6: "book_longboat"}
var bulwark_spent := false
var quick_camp_spent := false


func has_verb(fire: int) -> bool:
	return most_lit() >= fire


# ------------------------------------------------------------------ the Second Vow and the Keeping

## Under the Second Vow the lit fires gutter: each burns down over three days to a third, never lower, and
## its ground shrinks with it. A pilgrim tends it with lamp oil: no vigil, no gift, no key.
const TEND_HOURS := 72.0

func flame_of(i: int) -> float:
	if not flags.has("second_vow") or not i in lit:
		return 1.0
	var since: float = world_hours() - float(flags.get("tended_%d" % i, flags.get("vow_at", world_hours())))
	return clampf(1.0 - since / TEND_HOURS * (2.0 / 3.0), 1.0 / 3.0, 1.0)


## The vow's weight: lighter on the Far Shores, which are already hard enough.
func vow_mult(p: Vector3, m: float) -> float:
	if not flags.has("second_vow"):
		return 1.0
	return 1.15 if land_at(p) in FAR_SHORE_LANDS else m


func tend_beacon(i: int) -> void:
	if inv.count("oil") <= 0:
		hud.notify("The flame wants lamp oil.")
		return
	inv.take("oil", 1)
	shared("_w_tended", [i, world_hours(), Net.me()])


func _w_tended(i: int, at: float, by: int) -> void:
	flags["tended_%d" % i] = at
	if i < beacon_nodes.size():
		sfx("choir", -10, beacon_nodes[i].pos, 1.3)
		_beacon_prompt(i)
	if by == Net.me():
		hud.notify("You tend %s. It burns high again." % WPlaces.BEACONS[i].name)
		award("beacon", 0.1)
	autosave_soon(3.0)


## After an ending, or under the Second Vow, the waste is kept, not finished: now and then at dawn a great
## one leaves its ring and walks abroad in its own land, and the fellowship hears of it.
const ROAM_CHANCE := 0.35

func keeping() -> bool:
	return flags.has("ending") or flags.has("second_vow")


## How likely a great one is to walk abroad at a dawn: in the keeping, and less often from eight fires.
func roam_chance() -> float:
	return ROAM_CHANCE if keeping() else (ROAM_STIR if lit.size() >= STIR_FIRES else 0.0)


func _roam_great() -> void:
	var chance := roam_chance()
	if not Net.authority() or chance <= 0.0 or randf() > chance:
		return
	var ready: Array = lairs.filter(func(l): return lair_ready(l) and _lair_boss.get(l.id) == null)
	if ready.is_empty():
		return
	var l: Dictionary = ready[randi() % ready.size()]
	var land := land_at(l.pos)
	for tries in 30:
		var a := randf() * TAU
		var q: Vector3 = l.pos + Vector3(cos(a), 0, sin(a)) * randf_range(200.0, 350.0)
		q = gpos(Vector2(q.x, q.z))
		if terrain.is_water(q.x, q.z, 0.3) or land_at(q) != land or gentle_at(q) or settlement_at(q, 120.0) != "" or base_at(q, 60.0) >= 0:
			continue
		var b := spawn_at(l.boss, q + Vector3(0, 2.0, 0))
		if b:
			_lair_boss[l.id] = b
			shared("_w_roam_great", [l.boss, q])
		return


func _w_roam_great(b: String, at: Vector3) -> void:
	reveal_place(Vector2(at.x, at.z), 60.0)
	if Net.dedicated:
		return
	hud.alert_banner("%s walks abroad" % LesserSpeeb.BOSSES[b].name, "It has left its ring and walks its own land. It is on your map.")


# ------------------------------------------------------------------ completion: the bestiary and the map

## Every quarter of the bestiary filled, and of the map walked, pays (the Keeping: something to finish).
const COMPLETE_GIFTS := {25: [["fittings_rare", 1], ["salt", 100]], 50: [["fittings_storied", 1], ["salt", 200]],
	75: [["fittings_storied", 2], ["salt", 300]], 100: [["fittings_storied", 3], ["tempered", 4], ["clockwork", 4]]}
var _bestiary_total := 0

func bestiary_total() -> int:
	if _bestiary_total == 0:
		var all := {}
		for b in BIOME_FORMS:
			for k in BIOME_FORMS[b]:
				all[k] = true
		for il in WIsles.THEMES:
			for k in WIsles.THEMES[il].get("forms", []):
				all[k] = true
		_bestiary_total = all.size()
	return maxi(1, _bestiary_total)


func bestiary_pct() -> int:
	return mini(100, int(100.0 * slain_kinds.size() / bestiary_total()))


## The share of the map walked or seen, as a percentage of the land (the sea is most of it, so it is
## counted against the land the waste and its isles hold: about a third of the whole).
func map_pct() -> int:
	if revealed.is_empty():
		return 0
	var seen := revealed.size() - revealed.count(0)
	return mini(100, int(100.0 * seen / (revealed.size() * 0.33)))


func _completion_check() -> void:
	if Net.dedicated or not ready_world:
		return
	for what in [["beast", bestiary_pct(), "the bestiary"], ["map", map_pct(), "the map"]]:
		for q in COMPLETE_GIFTS:
			var key := "%s_%d" % [what[0], q]
			if int(what[1]) >= int(q) and not rewards_had.has(key):
				rewards_had[key] = true
				give(COMPLETE_GIFTS[q])
				hud.alert_banner("%d%% of %s" % [q, what[2]], "A reward for it is in your pack.")
				char_save_soon()


var rewards_had := {}   ## the completion rewards this pilgrim has had
## How far each kept tale has paid this pilgrim (WQuests.pay_owed); null until the character is read.
var steps_paid := {}
var _paid_known := false


## A fire beyond any before it: what it opens, for everyone.
func _verb_gained(n: int) -> void:
	_verb_books()
	if not FIRE_VERBS.has(n) or Net.dedicated:
		return
	var v: Array = FIRE_VERBS[n]
	get_tree().create_timer(7.0, false).timeout.connect(func():
		if is_instance_valid(hud):
			hud.alert_banner("A new way: %s" % v[0], v[1]))


## The books the fires bring are known to the world, also in a world lit before they were.
func _verb_books() -> void:
	for f in VERB_BOOKS:
		if has_verb(f) and not flags.has(VERB_BOOKS[f]):
			flags[VERB_BOOKS[f]] = true
			flags["found_" + VERB_BOOKS[f]] = true


## The Rallying Cry: those near get their breath back and a burst of speed.
var _rally_cd := 0.0
const RALLY_REACH := 20.0
const RALLY_CD := 60.0

func rally() -> void:
	if _rally_cd > 0.0:
		hud.notify("Your voice is spent. Again in %d seconds." % ceili(_rally_cd))
		return
	_rally_cd = RALLY_CD
	shared("_w_rally", [Net.me(), player.global_position])


var rally_burst := 0.0   ## seconds of the rally's speed left
func _w_rally(by: int, at: Vector3) -> void:
	if Net.dedicated or player.global_position.distance_to(at) > RALLY_REACH:
		return
	sfx("choir", -8, at, 1.6)
	player.stamina = player.stamina_max
	rally_burst = 6.0
	player.walk_speed = 3.4 * skills.speed_mult() * 1.25
	player.run_speed = 5.8 * skills.speed_mult() * 1.25
	hud.notify("You rally to %s." % ("the cry" if by == Net.me() else Net.name_of(by)))


## The Lantern-bearer: who carries a lit lantern and the boon (peer -> true); the dread does not rise near them.
var bearers := {}
var _bearing := false
const BEARER_REACH := 15.0

func _w_bearer(by: int, on: bool) -> void:
	if on:
		bearers[by] = true
	else:
		bearers.erase(by)


func near_bearer(p: Vector3) -> bool:
	for id in bearers:
		var who: Node3D = player if id == Net.me() else avatars.get(id)
		if who and is_instance_valid(who) and who.global_position.distance_to(p) < BEARER_REACH:
			return true
	return false


## Survey (the second fire): from a high place, ruins and lairs within sight go on the map.
var _renown_t := 0.0
var _renown_sent := -1
var _hall_t := 0.0
var _hall_keys := {}   ## the powers the trophy halls about you give, key -> true


# ------------------------------------------------------------------ the trophy hall

## Up to three trophies hang in a hall (five with renown), one of each kind; each gives a third of its
## power to anyone at that base. Never both: a pilgrim who takes up the power at the shrine has that
## instead (the stronger), not the two together. Gilded Skin and the Watcher's Eye are weaker still here.
const HALL_REACH := 60.0
const HALL_K := {"eye": 0.25, "gilt": 0.25}
const HALL_FORMS := {
	"ember": "The frost bites less: a coat is warm enough.",
	"hush": "Enemies see you a little less far.",
	"white": "Running and swinging cost a sixth less breath.",
	"eye": "Your blows strike a twentieth harder.",
	"gilt": "Blows on you are a twentieth lighter.",
	"tar": "You drown more slowly.",
	"lens": "Enemies within 20 m show on your compass.",
	"hook": "The dread rises a third more slowly.",
	"rime": "A third of your blows freeze weaker enemies a moment.",
	"dry": "Heat harms you half as much.",
	"horn": "Your cat tires a third more slowly.",
	"bell": "Every twenty-fourth blow you land rings, twice as hard.",
	"still": "At night, blows on you are a twentieth lighter.",
}

## The powers the halls near a point give, as key -> true.
func halls_here(p: Vector3) -> Dictionary:
	var out := {}
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind != "trophy_hall" or pc.pos.distance_to(p) > HALL_REACH:
			continue
		for t in pc.get("hung", []):
			if POWERS.has(t):
				out[str(POWERS[t].key)] = true
	return out


## How strongly a power works on this pilgrim: 1 with it taken up at the shrine, a third (or less) from a
## hall nearby, else 0. The stronger, never the sum.
func power_k(k: String) -> float:
	if power_is(k):
		return 1.0
	return float(HALL_K.get(k, 1.0 / 3.0)) * (1.5 if skills and skills.has_reward("far_trophy") else 1.0) if _hall_keys.has(k) else 0.0


## A pilgrim hangs a trophy from their pack (on), or takes one down into it.
func hang_trophy(pid: int, t: String, on: bool) -> void:
	if on:
		if inv.take(t, 1) < 1:
			return
	shared("_rq_hang", [Net.me(), pid, t, on, skills.hall_places()])


func _rq_hang(by: int, pid: int, t: String, on: bool, places: int) -> void:
	if not Net.authority():
		return
	var pc: Dictionary = pieces.get(pid, {})
	if pc.is_empty() or pc.kind != "trophy_hall" or not POWERS.has(t):
		if on:
			Net.call_peer(by, "_w_give", [[[t, 1]]])
		return
	var hung: Array = pc.get("hung", []).duplicate()
	if on:
		if t in hung or hung.size() >= clampi(places, 3, 6):
			Net.call_peer(by, "_w_give", [[[t, 1]]])   # one of each, and only so many places
			return
		hung.append(t)
	else:
		if not t in hung:
			return
		hung.erase(t)
		Net.call_peer(by, "_w_give", [[[t, 1]]])
	shared("_w_hang", [pid, hung])


func _w_hang(pid: int, hung: Array) -> void:
	if not pieces.has(pid):
		return
	pieces[pid]["hung"] = hung.duplicate()
	var n: Node3D = pieces[pid].node
	if is_instance_valid(n) and n.has_meta("marks"):
		var marks: Array = n.get_meta("marks")
		for i in marks.size():
			var g: MeshInstance3D = marks[i]
			g.visible = i < hung.size()
			if g.visible:
				var gm := StandardMaterial3D.new()
				gm.albedo_color = Items.info(hung[i]).color
				gm.emission_enabled = true
				gm.emission = Items.info(hung[i]).color
				gm.emission_energy_multiplier = 0.6
				g.material_override = gm
		(n.get_meta("light") as OmniLight3D).light_energy = 0.8 if not hung.is_empty() else 0.0
	_hall_keys = halls_here(player.global_position) if player else {}
	if is_instance_valid(ui):
		ui.planter_changed(pid)
	autosave_soon(3.0)


var _survey_t := 0.0
var _surveyed := {}
var _books_checked := false
var _map_t := 30.0
const SURVEY_SIGHT := 600.0

func _verbs_tick(delta: float) -> void:
	if rally_burst > 0.0:
		rally_burst -= delta
		if rally_burst <= 0.0:
			_apply_skills()
	_rally_cd = maxf(0.0, _rally_cd - delta)
	_renown_t -= delta
	if _renown_t <= 0.0 or _renown_sent != skills.renown:
		_renown_t = 30.0   # now and then, for those who joined since
		_renown_sent = skills.renown
		if Net.online:
			shared("_w_renown", [Net.me(), skills.renown])
	_hall_t -= delta
	if _hall_t <= 0.0:
		_hall_t = 1.0
		_hall_keys = halls_here(player.global_position)
	if ready_world and not _books_checked:
		_books_checked = true
		_verb_books()   # a world lit before the books came with the fires
	var bear: bool = skills.has_boon("lantern") and player.relics != null and player.relics.lantern_lit
	if bear != _bearing:
		_bearing = bear
		shared("_w_bearer", [Net.me(), bear])
	_survey_t -= delta
	if _survey_t > 0.0:
		return
	_survey_t = 3.0
	_feast_tick()
	_map_t -= 3.0
	if _map_t <= 0.0:
		_map_t = 60.0
		_completion_check()
	if not has_verb(2) or Net.dedicated or player.vessel != null:
		return
	for pid in pieces:
		if pieces[pid].kind == "portal":
			_portal_look(pid)   # a link wakes or dims as beacons and lanes are lit or go dark
	var p := player.global_position
	var cell := Vector2i(int(p.x / 250.0), int(p.z / 250.0))
	if _surveyed.has(cell) or not high_point(p):
		return
	_surveyed[cell] = true
	var n := 0
	for r in ruins:
		var q: Vector3 = r.pos
		if q.distance_to(p) < SURVEY_SIGHT and not is_revealed(q):
			reveal_place(Vector2(q.x, q.z), 40.0)
			n += 1
	for l in lairs:
		if l.pos.distance_to(p) < SURVEY_SIGHT and not is_revealed(l.pos):
			reveal_place(Vector2(l.pos.x, l.pos.z), 50.0)
			n += 1
	if n > 0:
		sfx("bell", -16, null, 1.8)
		hud.notify("From the height you survey the land: %d place%s marked on your map." % [n, "" if n == 1 else "s"])


## A high place: well above the ground all round, 150 m out.
func high_point(p: Vector3) -> bool:
	if terrain == null:
		return false
	var h: float = terrain.height_at(p.x, p.z)
	var sum := 0.0
	for k in 8:
		var a := k * TAU / 8.0
		sum += terrain.height_at(p.x + cos(a) * 150.0, p.z + sin(a) * 150.0)
	return h - sum / 8.0 >= 16.0


# ------------------------------------------------------------------ the turn

## The fifth beacon is the turn of the game (Terraria's Hardmode): the sea opens. The whirlpool of the
## Kraken-Bell stands on the horizon, the far isles show through the fog, the seventh night comes up out
## of the water, and the waste's own forms grow bolder (champions in every land past the first ring).
const TURN_AT := 5
var _turn_col: MeshInstance3D = null

func turned() -> bool:
	return flags.has("turned")


func _the_turn() -> void:
	if not is_instance_valid(self) or turned():
		return
	flags["turned"] = true
	sfx("choir", 0)
	hud.alert_banner("The sea opens", "Five fires burn, and the dark has turned to face the sea. The whirlpool and the far isles show on the horizon. From now on the seventh night comes up out of the water.")
	_turn_marks()
	autosave_soon(1.0)


## The fouled bowls. After the turn the Mouth breathes on every bowl that has never burned; each takes oil only
## once its key goes in. Keys go by the most fires that have ever burned in the world, never by which beacon.
const HEARTS := ["heart_quiet", "heart_domes", "heart_frost", "heart_sun", "heart_steppe"]
## The eighth bowl takes only a great heart of the Far Shores (0.36). A world kept before then that had already
## brought down the Archivist or the Lantern-Breaker keeps the key it had won ("near_heart_ok"; see apply_world).
const SHORE_HEARTS := ["heart_frost", "heart_sun", "heart_steppe"]

## A world kept before the eighth bowl wanted a Far Shore heart: one that had brought down a far isle's great
## one keeps the key it won. (A new world is marked at its start, so this is asked once of each older one.)
func _hearts_kept() -> void:
	if flags.has("hearts2"):
		return
	if flags.has("lair_quiet") or flags.has("lair_domes") or flags.has("felled_quiet") or flags.has("felled_domes"):
		flags["near_heart_ok"] = true
	flags["hearts2"] = true


func heart_fits(h: String) -> bool:
	return h in SHORE_HEARTS or (h in HEARTS and flags.has("near_heart_ok"))
const COALS := ["coal_frost", "coal_sun", "coal_steppe"]

func most_lit() -> int:
	return maxi(int(flags.get("most_lit", 0)), lit.size())


func fouled(i: int) -> bool:
	return turned() and not i in lit and not flags.has("clean_%d" % i)


## The third and fifth fires of the waste: the Order warded those bowls with a great one's fire, and they
## take oil only after a great one's trophy goes in (one of the waste's own six, a different great one each
## time). Before the turn; once lit, a bowl stays clean.
const WARDED_FIRES := [3, 5]
const HOME_TOKENS := {"t_ash": "ash", "t_salt": "salt", "t_dunes": "dunes", "t_forest": "forest", "t_basalt": "basalt", "t_marsh": "marsh"}

func bowl_warded(i: int) -> bool:
	return not turned() and not i in lit and i != 8 and not flags.has("clean_%d" % i) and (most_lit() + 1) in WARDED_FIRES


## A trophy this fellowship has not yet given to a warded bowl, in the pack, or "".
func token_in_pack() -> String:
	for t in HOME_TOKENS:
		if inv.count(t) > 0 and not flags.has("token_" + str(HOME_TOKENS[t])):
			return t
	return ""


## The fire a fouled bowl would be: the next after the most that ever burned (six to nine).
func fire_for(i: int) -> int:
	return 9 if i == 8 else clampi(most_lit() + 1, TURN_AT + 1, 8)


## What a bowl wants before its oil: [] for none, else a list of [item, n] (a heart is any one of five).
func key_for(i: int) -> Array:
	if bowl_warded(i):
		return [["token", 1]]
	if not fouled(i):
		return []
	match fire_for(i):
		6:
			return [["deep_oil", 1]]
		7:
			return [["fleet_log", 1]]
		8:
			return [["heart", 1]]
	return COALS.map(func(c): return [c, 1])


func key_text(i: int) -> String:
	if bowl_warded(i):
		return "a great one's trophy" if most_lit() + 1 == WARDED_FIRES[0] else "the trophy of a great one it has not had"
	match fire_for(i):
		6:
			return "Deep Oil (lamp oil and the Bell-Wound's ichor, rendered at a bench)"
		7:
			return "the Fleet Log from Quietglass"
		8:
			return "the heart of a great one of the Far Shores"
	return "three far coals, one from the shrine-bowl of each Far Shore"


func _has_key(key: Array) -> bool:
	for k in key:
		if k[0] == "token":
			if token_in_pack() == "":
				return false
		elif k[0] == "heart":
			if not HEARTS.any(func(h): return heart_fits(h) and inv.count(h) > 0):
				return false
		elif inv.count(k[0]) < int(k[1]):
			return false
	return true


## Takes the key from the pack; returns what was taken, to be given back if the vigil fails.
func _pay_key(key: Array) -> Array:
	var out: Array = []
	for k in key:
		var id: String = k[0]
		if id == "token":
			id = token_in_pack()
		elif id == "heart":
			for h in SHORE_HEARTS + HEARTS:
				if heart_fits(h) and inv.count(h) > 0:
					id = h
					break
		inv.take(id, int(k[1]))
		out.append([id, int(k[1])])
	return out


## Host: whether what was paid is the key this bowl wants.
func _key_fits(i: int, paid: Array) -> bool:
	var want := key_for(i)
	if want.is_empty():
		return true
	for k in want:
		var ok := false
		for p in paid:
			if (k[0] == "heart" and heart_fits(str(p[0]))) or (k[0] == "token" and HOME_TOKENS.has(p[0]) and not flags.has("token_" + str(HOME_TOKENS[p[0]]))) or p[0] == k[0]:
				ok = int(p[1]) >= int(k[1])
		if not ok:
			return false
	return true


## What a pilgrim holding nothing for it is told to fetch, and where (for What now and the compass).
func key_hint(i: int) -> Array:
	if bowl_warded(i):
		# The nearest great one of the waste whose trophy no bowl has had yet
		var best = null
		for l in lairs:
			if HOME_TOKENS.values().has(str(l.land)) and not flags.has("token_" + str(l.land)) and (best == null or player.global_position.distance_to(l.pos) < player.global_position.distance_to(best)):
				best = l.pos
		return ["This bowl is warded: bring down a great one of the waste and give it the trophy.", best]
	match fire_for(i):
		6:
			if inv.count("bell_ichor") > 0:
				return ["Render Deep Oil at a workbench: two lamp oil and the Bell-Wound's ichor.", null]
			return ["Bring down the Bell-Wound at the Kraken-Bell for its ichor.", kraken.spot if kraken and kraken.spot != Vector3.INF else null]
		7:
			var ship: Vector2 = isle_folk.flagship if isle_folk else Vector2.INF
			for il in terrain.isles:
				if il.key == "quiet":
					if lights == null or not lights.lane_lit("quiet"):
						return ["Light the lane to Quietglass, where the Fleet's flagship lies.", gpos(il.c)]
					if ship != Vector2.INF:
						return ["Board the Lamp-Mother on the strand of Quietglass and beat her drowned captain for the Fleet Log." if not flags.has("tale_felled_drowned_captain") else "Take the Fleet Log from the captain's chest on the Lamp-Mother.", gpos(ship)]
					return ["Search the ruins of Quietglass for the Fleet Log.", gpos(il.c)]
		8:
			var best = null
			var near_heart := HEARTS.any(func(h): return inv.count(h) > 0 and not heart_fits(h))
			for l in lairs:
				if l.land in FAR_SHORE_LANDS and (best == null or player.global_position.distance_to(l.pos) < player.global_position.distance_to(best)):
					best = l.pos
			return ["The bowl will not take a far isle's heart. Bring down a great one of the Far Shores for its heart." if near_heart else "Bring down a great one of the Far Shores (the Glacier Mother, the Dry River or the Spine-King) for its heart.", best]
	for c in COALS:
		if inv.count(c) <= 0:
			for sb in shrine_bowls:
				if sb.coal == c:
					return coal_hint(sb)
	return ["", null]


## What a pilgrim without a shore's coal is told: take the coal waiting in its bowl, keep the bowl (its tale
## taken up, or the bowl kept before), or first hear the shore's teller, who knows the bowl.
func coal_hint(sb: Dictionary) -> Array:
	var land := str(sb.land)
	var bd := WBowls.of(land)
	var bowl := str(sb.get("bowl", "the shrine-bowl of %s" % sb.name))
	if flags.has("bowlcoal_" + land):
		return ["A coal waits in %s. Take it, and carry it home across the sea." % bowl.replace("The ", "the "), sb.pos]
	if bowl_vigils.has(land):
		return ["Keep %s's flame until it holds." % bowl.replace("The ", "the "), sb.pos]
	if trials and trials.active(land):
		if WBowls.trial(land) == "carry":
			return ["Carry the Sun Bowl's coal to %s before the dust wall comes over you." % trials.goal_name(land), trials.target(land)]
		var ht = trials.target(land)
		return ["Ride down Old Tarkhan's herd: the flame runs with it." if ht != null else "Put down Old Tarkhan, and the flame goes home to the bowl.", ht if ht != null else sb.pos]
	var tale := str(bd.get("tale", ""))
	var told: bool = tale == "" or quests.quests.has("story_" + tale) or flags.has("trial_" + land) or flags.has("shrine_" + land)
	if not told and people.has(str(bd.teller)):
		var who: Dictionary = WPlaces.PEOPLE[str(bd.teller)]
		return ["Ask %s at %s about %s, the shrine-bowl of %s." % [who.name, WPlaces.SETTLEMENTS[who.at].name, bowl.replace("The ", "the "), str(sb.name).replace("The ", "the ")], people[str(bd.teller)].pos]
	match WBowls.trial(land):
		"carry":
			return ["Light %s on %s by day (1 lamp oil), and carry its coal to %s ahead of the dust wall." % [bowl.replace("The ", "the "), str(sb.name).replace("The ", "the "), trials.goal_name(land) if trials else "the shade"], sb.pos]
		"chase":
			return ["Light %s on %s (1 lamp oil), and ride down the herd that takes its flame. Take the cat." % [bowl.replace("The ", "the "), str(sb.name).replace("The ", "the ")], sb.pos]
	return ["Keep the flame of %s on %s for its coal (1 lamp oil)." % [bowl.replace("The ", "the "), str(sb.name).replace("The ", "the ")], sb.pos]


## The shrine-bowls of the Far Shores (WBowls): poured with lamp oil, a bowl's flame must be kept like a
## beacon's while the shore's own forms come for it, and last its warden. Kept, it gives one coal (one for each
## flame kept, so a lost coal can be had again the hard way). The first keeping of each pays.
var shrine_bowls: Array = []   ## {land, coal, name (the shore), bowl, pos, flame, area}
var bowl_vigils := {}          ## land -> seconds of its flame still to keep (everyone; the host counts)
var _bowl_by := {}             ## host: land -> the pilgrim who poured (the oil goes back if it gutters)
var _bowl_warden := {}         ## host: land -> its warden, once it has come (null if it never stood up)
var _bowl_wave := {}           ## host: land -> seconds to its next wave
var coal_bearers := {}         ## host: land -> the pilgrim who took its coal, while still on its shore
var _pursue_t := 0.0
var _own_champion := false    ## a spawn made a champion by its caller (a bowl's warden), not by chance

func _build_shrine_bowls() -> void:
	for il in terrain.isles:
		var coal := "coal_" + str(il.key)
		if not coal in COALS:
			continue
		var h: Vector2 = terrain.isle_heart(il)
		var q: Vector2 = h + (Vector2(il.c) - h).normalized().rotated(1.2) * 22.0 if Vector2(il.c).distance_to(h) > 1.0 else h + Vector2(22, 0)
		var at := gpos(q)
		var n := Node3D.new()
		add_child(n)
		n.global_position = at
		var stone := mat(Color(0.42, 0.4, 0.38), 0.9)
		_add(n, cyl(Vector3.ZERO, 0.7, 1.0, stone), Vector3(0, 0.5, 0))
		_add(n, cyl(Vector3.ZERO, 1.1, 0.25, stone, false), Vector3(0, 1.1, 0))
		var flame := OmniLight3D.new()
		flame.light_color = Color(1.0, 0.6, 0.3)
		flame.omni_range = 9.0
		flame.position = Vector3(0, 1.8, 0)
		n.add_child(flame)
		var a := Area3D.new()
		a.collision_layer = 16
		a.collision_mask = 0
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = 2.0
		cs.shape = sh
		a.add_child(cs)
		n.add_child(a)
		a.position = Vector3(0, 1.0, 0)
		var bname := str(WBowls.of(str(il.key)).get("name", "The shrine-bowl of " + str(il.name)))
		var sb := {"land": str(il.key), "coal": coal, "name": str(il.name), "bowl": bname, "pos": at, "flame": flame, "area": a}
		shrine_bowls.append(sb)
		personal_interactable(a, "", func(): _shrine_bowl_used(sb))
		_shrine_bowl_show(sb)


func shrine_bowl(land: String) -> Dictionary:
	for sb in shrine_bowls:
		if sb.land == land:
			return sb
	return {}


## Where a shore's bowl stands (null if this world has none).
func bowl_pos(land: String):
	var sb := shrine_bowl(land)
	return sb.pos if not sb.is_empty() else null


func _shrine_bowl_show(sb: Dictionary) -> void:
	var land := str(sb.land)
	var bowl := str(sb.get("bowl", "the shrine-bowl"))
	var fl := sb.flame as OmniLight3D
	var prompt := ""
	var kind := WBowls.trial(land)
	var how := ""   # how this bowl is kept, told on its prompt
	if kind == "carry":
		how = " and carry its coal to %s by day" % (trials.goal_name(land) if trials else "the shade")
	elif kind == "chase":
		how = " and ride down the herd that takes it"
	if bowl_vigils.has(land):
		fl.light_energy = 1.0
		prompt = "Keep the flame: stay near the bowl"
	elif trials and trials.active(land):
		prompt = ""
	elif flags.has("bowlcoal_" + land):
		fl.light_energy = 2.5
		prompt = "Take the coal from %s" % bowl.replace("The ", "the ")
	elif flags.has("shrine_" + land):
		fl.light_energy = 0.6   # it has burned: embers, and no coal to give until its flame is kept again
		prompt = ("Keep %s's flame again for a coal (1 lamp oil)" if kind == "hold" else "Light %s again for a coal%s (1 lamp oil)") % ([bowl.replace("The ", "the ")] if kind == "hold" else [bowl.replace("The ", "the "), how])
		if flags.has("bowlfed_" + land):
			prompt = prompt.replace("(1 lamp oil)", "(it is fed: no oil wanted)")
	else:
		fl.light_energy = 0.0
		prompt = "Light %s and keep its flame (1 lamp oil)" % bowl.replace("The ", "the ") if kind == "hold" else "Light %s%s (1 lamp oil)" % [bowl.replace("The ", "the "), how]
	(sb.area as Area3D).set_meta("prompt", prompt)


func _shrine_bowl_used(sb: Dictionary) -> void:
	var land := str(sb.land)
	if bowl_vigils.has(land):
		hud.notify("Keep the flame. Stay near the bowl until it holds.")
		return
	if trials and trials.active(land):
		hud.notify("The coal is lifted: carry it to %s, ahead of the dust." % trials.goal_name(land) if WBowls.trial(land) == "carry" else "The herd has the flame. Ride it down.")
		return
	if flags.has("bowlcoal_" + land):
		if inv.count(sb.coal) > 0:
			hud.notify("You carry one of its coals already. Leave this one for another of the fellowship.")
			return
		shared("_rq_bowl_take", [Net.me(), land])
		return
	var fed := flags.has("bowlfed_" + land)   # its helper's town feeds it now (the bowl tale's choice): no oil wanted
	if inv.count("oil") < 1 and not fed:
		hud.notify("The shrine-bowl is cold. It wants lamp oil, and someone to keep its flame.")
		return
	if WBowls.trial(land) == "carry" and night:
		hud.notify("The Sun Bowl will not take oil in the dark. It wants the sun on it: come back by day.")
		return
	if not fed:
		inv.take("oil", 1)
		_my_bowl[land] = {"at": Time.get_ticks_msec(), "on": false}
	shared("_rq_bowl_kindle", [Net.me(), land])


## Host: the oil is in; the bowl's flame must now be kept.
func _rq_bowl_kindle(by: int, land: String) -> void:
	if not Net.authority():
		return
	var back := [] if flags.has("bowlfed_" + land) else [["oil", 1]]   # (a fed bowl took none)
	if shrine_bowl(land).is_empty() or bowl_vigils.has(land) or flags.has("bowlcoal_" + land) or (trials and trials.active(land)):
		Net.call_peer(by, "_w_give", [back])
		return
	if WBowls.trial(land) != "hold" and trials:
		if not trials.begin(by, land):
			Net.call_peer(by, "_w_give", [back])
		return
	_bowl_by[land] = by
	_bowl_wave[land] = 2.0
	_bowl_warden.erase(land)
	shared("_w_bowl_vigil", [land, WBowls.VIGIL])


func _w_bowl_vigil(land: String, t: float) -> void:
	bowl_vigils[land] = t
	_bowl_paid_on(land)
	var sb := shrine_bowl(land)
	if sb.is_empty():
		return
	_shrine_bowl_show(sb)
	sfx("bell", -2, sb.pos)
	if player.global_position.distance_to(sb.pos) < 120.0:
		hud.say("The old bowl takes the oil, and a white flame stands up in the ash. Out on %s, things turn toward it. Keep it until it holds." % sb.name, 6.0)


## Host: a bowl's vigil, like a beacon's. Its shore's own forms come in waves from one side, then its warden;
## it holds when its time is kept and the warden is down. With no keeper near it burns down fast.
func _bowl_tick(delta: float) -> void:
	for land in bowl_vigils.keys():
		var sb := shrine_bowl(land)
		if sb.is_empty():
			bowl_vigils.erase(land)
			continue
		var bd := WBowls.of(land)
		var near := false
		for t in targets():
			if t.global_position.distance_to(sb.pos) < WBowls.NEAR:
				near = true
		bowl_vigils[land] = float(bowl_vigils[land]) - delta * (1.0 if near else 5.0)
		(sb.flame as OmniLight3D).light_energy = lerpf(2.2, 0.8, clampf(float(bowl_vigils[land]) / WBowls.VIGIL, 0.0, 1.0))
		_bowl_wave[land] = float(_bowl_wave.get(land, 0.0)) - delta
		var left := float(bowl_vigils[land])
		if near and left > 0.0 and float(_bowl_wave[land]) <= 0.0 and alive_count() < WCrowd.scale_near(self, sb.pos, 8, 90.0):
			_bowl_wave[land] = WBowls.WAVE_EVERY
			_vigil_side = wrapf(_vigil_side + randf_range(1.2, 2.6) * (1 if randf() < 0.5 else -1), 0.0, TAU)
			var roster: Array = bd.forms
			var n := WCrowd.scale_near(self, sb.pos, 3 + mini(int(nights / 8.0), 2), 90.0)
			for k in n:
				_vigil_foe(roster[randi() % roster.size()], sb.pos)
			shared("_w_vigil_wave", [sb.pos + Vector3(cos(_vigil_side), 0, sin(_vigil_side)) * rise_at("vigil").x])
		if near and left <= WBowls.WARDEN_AT and not _bowl_warden.has(land):
			_bowl_warden[land] = _bowl_warden_rise(land, sb.pos)
			_bowl_breath[land] = WBowls.BREATH_EVERY
		_warden_breath(land, sb, delta)
		if left > 0.0:
			continue
		var wd = _bowl_warden.get(land)
		var warden_up: bool = wd != null and is_instance_valid(wd) and wd.is_alive() and wd.global_position.distance_to(sb.pos) < WBowls.WARDEN_LOST
		if near and (warden_up or not _bowl_warden.has(land)):
			bowl_vigils[land] = maxf(float(bowl_vigils[land]), 0.0)   # the bowl holds its breath until its keeper is down (or he breathed it back)
			continue
		var who := {}
		for t in targets():
			if t.global_position.distance_to(sb.pos) < BEACON_THERE:
				who[pid_of(t)] = true
		var by := int(_bowl_by.get(land, 0))
		_bowl_by.erase(land)
		_bowl_wave.erase(land)
		_bowl_warden.erase(land)
		_bowl_breath.erase(land)
		if not near and by != 0 and not flags.has("bowlfed_" + land):
			Net.call_peer(by, "_w_give", [[["oil", 1]]])   # nothing on the road is lost for good
		if near:
			_clear_near(sb.pos, 60.0)
		shared("_w_bowl_end", [land, near, who.keys()])


## Host: the one that has kept the bowl since the Order stopped coming: a named champion of the shore.
func _bowl_warden_rise(land: String, at: Vector3, where = null):
	var bd := WBowls.of(land)
	_vigil_side = wrapf(_vigil_side + PI, 0.0, TAU)
	var p: Vector3 = at + Vector3(cos(_vigil_side), 0, sin(_vigil_side)) * 55.0 if where == null else where
	if where == null:
		# Round the bowl to a side he can walk in from: dry, and not a cliff above or below it. Nearer in where
		# the ground round a bowl is steep; failing all, the flattest dry side found (never a clifftop he would
		# only fall from, and the vigil hold without him)
		var best := INF
		var found := false
		for r: float in [55.0, 40.0, 28.0, 18.0]:
			for k in 12:
				var a := _vigil_side + k * TAU / 12.0
				var q: Vector3 = at + Vector3(cos(a), 0, sin(a)) * r
				if terrain.is_water(q.x, q.z, 1.0):
					continue
				var dh := absf(terrain.height_at(q.x, q.z) - at.y)
				if dh < 14.0:
					p = q
					found = true
					break
				if dh < best:
					best = dh
					p = q
			if found:
				break
		if not found and best == INF:
			p = at + Vector3(cos(_vigil_side), 0, sin(_vigil_side)) * 12.0
	p.y = terrain.height_at(p.x, p.z) + 1.4
	_own_champion = true   # its own way, not the land's chance one
	var e: LesserSpeeb = spawn_at(str(bd.warden), p)
	_own_champion = false
	if e == null:
		return null
	if e.champion == "":
		e.become_champion(str(bd.trait))
	e.max_hp *= WBowls.WARDEN_HP
	e.hp = e.max_hp
	e.set_meta("raid", true)
	e.set_meta("rush", true)
	e.set_meta("bowl_warden", land)
	e.set_meta("wanted_name", str(bd.warden_name))
	if e._name_l:
		e._name_l.text = str(bd.warden_name)
	shared("_w_bowl_warden", [land, str(bd.warden_name)])
	return e


var _bowl_breath := {}   ## host: land -> seconds to its warden's next breath (the Frost Bowl's Hrimkell)

## Host: a warden whose move is his breath (WBowls "breath") draws it, and then breathes on the bowl; a keeper
## standing in the bowl's light breaks it, else it blows back some of the flame's keeping.
func _warden_breath(land: String, sb: Dictionary, delta: float) -> void:
	if str(WBowls.of(land).get("move", "")) != "breath" or not _bowl_breath.has(land):
		return
	var wd = _bowl_warden.get(land)
	if wd == null or not is_instance_valid(wd) or not wd.is_alive():
		return
	var was := float(_bowl_breath[land])
	_bowl_breath[land] = was - delta
	if was > WBowls.BREATH_WARN and float(_bowl_breath[land]) <= WBowls.BREATH_WARN:
		shared("_w_bowl_breath", [land, 0])
	if float(_bowl_breath[land]) > 0.0:
		return
	_bowl_breath[land] = WBowls.BREATH_EVERY
	var held: bool = targets().any(func(t): return (t as Node3D).global_position.distance_to(sb.pos) < WBowls.BREATH_LIGHT)
	if not held:
		bowl_vigils[land] = minf(float(bowl_vigils[land]) + WBowls.BREATH_COST, WBowls.VIGIL)
	shared("_w_bowl_breath", [land, 1 if held else 2])


## Everyone: 0 he draws breath, 1 it broke on one standing in the light, 2 it blew the flame down.
func _w_bowl_breath(land: String, what: int) -> void:
	var sb := shrine_bowl(land)
	if sb.is_empty() or player == null or player.global_position.distance_to(sb.pos) > 200.0:
		return
	match what:
		0:
			hud.notify(str(WBowls.of(land).get("move_text", "")))
			sfx("great_roar", -2, sb.pos, 0.5)
		1:
			hud.notify("The breath breaks on the one standing in the light. The flame leans, and stands up again.")
		2:
			hud.notify("Hrimkell breathes, and the flame goes down to a blue thread. It must be kept longer now.")
			(sb.flame as OmniLight3D).light_energy = 0.4


func _w_bowl_warden(land: String, wname: String) -> void:
	var sb := shrine_bowl(land)
	sfx("great_roar", 3, sb.get("pos"), 0.7)
	if not sb.is_empty() and player.global_position.distance_to(sb.pos) < 200.0:
		var how := {"carry": "She stands in the coal's road, and the dust comes on behind her. Break her glass, or the coal will not settle.",
			"chase": "He rides at you out of the broken herd. Bring him down, and the flame will go home to the bowl."}
		hud.alert_banner(wname, str(how.get(WBowls.trial(land), "The bowl's old keeper comes to put out its flame. Bring it down, and the bowl will hold.")))


func _w_bowl_end(land: String, ok: bool, who = null) -> void:
	bowl_vigils.erase(land)
	_my_bowl.erase(land)
	var sb := shrine_bowl(land)
	var bd := WBowls.of(land)
	var bowl := str(sb.get("bowl", bd.get("name", "The shrine-bowl")))
	if not ok:
		if not sb.is_empty():
			_shrine_bowl_show(sb)
		hud.notify("The flame in %s guttered out. The oil goes back to the one who poured it." % bowl.replace("The ", "the "))
		return
	var first := not flags.has("trial_" + land)
	flags["shrine_" + land] = true
	flags["bowlcoal_" + land] = true
	flags["trial_" + land] = true
	for b in shrine_bowls:
		_shrine_bowl_show(b)
	sfx("choir", 0, sb.get("pos"))
	if music:
		music.beacon_swell()
	var mine: bool = who == null or (who as Array).has(Net.me())
	if first:
		for t in bd.get("towns", []):
			rep[t] = int(rep.get(t, 0)) + WBowls.REP
		if mine:
			award("beacon", WBowls.XP_MULT)
			hud.title_card(bowl, str(bd.get("card", "burns again")))
		var how := {"carry": "%s burns again, and its coal is safe in the shade. The people of %s will hear of it.",
			"chase": "%s burns again: the flame came home to it when Tarkhan fell, and a white coal lies in its ash. The people of %s will hear of it."}
		hud.notify(str(how.get(WBowls.trial(land), "%s burns again. A white coal lies in its ash. The people of %s will hear of it.")) % [bowl, str(bd.get("shore", sb.get("name", "the shore")))])
	else:
		hud.notify("%s holds again, and its coal is safe in the shade." % bowl if WBowls.trial(land) == "carry" else "%s holds again, and a white coal lies in its ash." % bowl)
	quests.on_event("bowl", {"land": land})
	autosave_soon(1.0)
	char_save_soon()


## Everyone: what the host says of a bowl's own trial (WTrials).
func _w_trial(land: String, what: String, args: Array) -> void:
	if trials:
		trials.on_w(land, what, args)
	if what == "begin":
		_bowl_paid_on(land)
	elif what == "end":
		_my_bowl.erase(land)


## Where a bowl's trial wants the fellowship now: the shade or the herd while one is under way, else the bowl.
func trial_target(land: String):
	if trials:
		var t = trials.target(land)
		if t != null:
			return t
	return bowl_pos(land)


## Host: one of the fellowship takes the bowl's coal; it is the only one until its flame is kept again.
func _rq_bowl_take(by: int, land: String) -> void:
	if not Net.authority() or not flags.has("bowlcoal_" + land):
		return
	var sb := shrine_bowl(land)
	if sb.is_empty():
		return
	shared("_w_bowl_taken", [land, by])
	Net.call_peer(by, "_w_give", [[[str(sb.coal), 1]]])
	coal_bearers[land] = by
	_pursue_t = minf(_pursue_t, 6.0)


func _w_bowl_taken(land: String, by: int) -> void:
	flags.erase("bowlcoal_" + land)
	var sb := shrine_bowl(land)
	if sb.is_empty():
		return
	_shrine_bowl_show(sb)
	if by == Net.me():
		hud.notify("You take the coal from %s. Carry it home across the sea. After dark, %s will follow it to the water." % [str(sb.bowl).replace("The ", "the "), str(sb.name)])
	elif player.global_position.distance_to(sb.pos) < 200.0:
		hud.notify("%s takes the coal from %s." % [Net.name_of(by), str(sb.bowl).replace("The ", "the ")])


## Host: the pursuit. While a coal is carried on its own shore, after dark the shore's forms come at its
## bearer, a few at a time, until it is off the shore (on a boat). Falling does not end it; leaving does.
func _coal_pursuit_tick(delta: float) -> void:
	if coal_bearers.is_empty() or not Net.authority():
		return
	_pursue_t -= delta
	for land in coal_bearers.keys():
		var by := int(coal_bearers[land])
		var carrier: Node3D = player if by == Net.me() else avatars.get(by)
		if not is_instance_valid(carrier):
			coal_bearers.erase(land)
			continue
		var p := carrier.global_position
		if str(terrain.isle_at(p.x, p.z, 1.0).get("key", "")) != land:
			coal_bearers.erase(land)
			Net.call_peer(by, "_w_note", ["Behind you, %s lets the coal go. Nothing follows it onto the sea." % str(WBowls.of(land).get("shore", "the shore"))])
			continue
		if not night or _pursue_t > 0.0 or alive_count() >= WCrowd.ALIVE_CAP:
			continue
		var roster: Array = WBowls.of(land).forms
		for k in WCrowd.scale_near(self, p, 2, 60.0):
			var e = _spawn_near(roster[randi() % roster.size()], p, 30.0, 45.0)
			if e:
				e.set_meta("pursuit", land)
				if e.has_method("seek"):
					e.seek(p, 40.0)
	if _pursue_t <= 0.0:
		_pursue_t = WBowls.PURSUE_EVERY


## The shrine-bowls kept, for the journal.
func bowls_journal() -> String:
	var kept: Array = []
	for land in WBowls.BOWLS:
		if flags.has("trial_" + land):
			kept.append(str(WBowls.BOWLS[land].name).replace("The ", "the "))
	if kept.is_empty():
		return ""
	return "Shrine-bowls kept:  %d of 3 (%s)" % [kept.size(), ", ".join(kept)]


## What the turn shows: the whirlpool's spray on the horizon, and the far sea on the map.
func _turn_marks() -> void:
	if not turned() or Net.dedicated:
		return
	if kraken and kraken.spot != Vector3.INF:
		reveal_place(Vector2(kraken.spot.x, kraken.spot.z), 120.0)
		if _turn_col == null:
			_turn_col = landmark_column(Color(0.55, 0.62, 0.66, 0.18), 240.0, 1.8)
			add_child(_turn_col)
			_turn_col.global_position = kraken.spot + Vector3(0, 110.0, 0)
	for il in terrain.isles:
		if WIsles.THEMES.has(il.key) and bool(WIsles.THEMES[il.key].get("far", false)):
			reveal_place(il.c, float(il.r) * 0.6)


## What a kindled beacon gives every pilgrim: a gift from its bowl, a boon to choose, and the way
## to the next dark beacon shown on the map.
const BEACON_GIFT := [["tempered", 1], ["clockwork", 1], ["fittings_fine", 2], ["salt", 40]]

func _beacon_payoff(i: int, who = null) -> void:
	if Net.dedicated or _pfail:
		return
	var n := lit.size()
	# World credit and personal credit: the beacon burns for everyone, but its boon and full gift
	# are for those who stood near when it caught
	var there: bool = (Net.me() in (who as Array)) if who is Array else player.global_position.distance_to(beacon_nodes[i].pos) < BEACON_THERE
	var gift: Array = []
	for g in BEACON_GIFT:
		gift.append([g[0], maxi(1, int(int(g[1]) * (1 + n / 3) * (2 if WRules.sworn("vow_tithe") else 1) * (1.0 if there else 0.5)))])
	if i == 8 and there:
		gift.append(["fittings_storied", 1])
	give(gift)
	if there:
		_keep_credit(i)
	else:
		get_tree().create_timer(4.0, false).timeout.connect(func():
			if is_instance_valid(hud):
				hud.notify("You were not there when it caught. Stand at %s yourself to keep its boon." % WPlaces.BEACONS[i].name))
	_reveal_around(beacon_nodes[i].pos, BEACON_SIGHT)   # from the bowl you see the land about, and it is on your map
	var next := next_dark_beacon(beacon_nodes[i].pos)
	if next >= 0:
		reveal_place(WPlaces.bpos(next), 60.0)
		hud.notify("From the bowl you can see the next dark beacon: %s. It is on your map." % WPlaces.BEACONS[next].name)
		# Beyond it, the land's great one: its lair's smoke stands on the horizon
		var lair := lair_seen_from(WPlaces.bpos(next))
		if not lair.is_empty():
			reveal_place(Vector2(lair.pos.x, lair.pos.z), 50.0)
			get_tree().create_timer(6.0, false).timeout.connect(func():
				if is_instance_valid(hud):
					hud.notify("Past it, purple smoke on the horizon: the %s. It is on your map too." % str(lair.name)))
	hud.title_card("%d of 9" % n, "%s burns again" % WPlaces.BEACONS[i].name)
	autosave_soon(1.0)
	char_save_soon()


# ------------------------------------------------------------------ the ember run (two or more)
## One of the fellowship carries an ember from a lit beacon to a dark one: no oil is needed and the
## vigil is short, but the carrier cannot shoot and walks slower, and the waste comes for the ember.
## The others are the escort.
var ember_by := 0          ## the peer carrying an ember, or 0
var ember_from := -1
var _ember_light: OmniLight3D
var _ember_t := 0.0
const EMBER_VIGIL := 45.0


func _ember_take(i: int) -> void:
	if not i in lit or ember_by != 0:
		return
	if avatars.is_empty():
		hud.notify("An ember needs an escort. Bring someone with you.")
		return
	shared("_rq_ember", [Net.me(), i])


func _rq_ember(by: int, i: int) -> void:
	if not Net.authority() or ember_by != 0 or not i in lit:
		return
	shared("_w_ember", [by, i])


func _w_ember(by: int, i: int) -> void:
	ember_by = by
	ember_from = i
	_ember_t = 0.0
	var carrier: Node3D = player if by == Net.me() else avatars.get(by)
	if is_instance_valid(_ember_light):
		_ember_light.queue_free()
	if is_instance_valid(carrier):
		_ember_light = OmniLight3D.new()
		_ember_light.light_color = Color(1.0, 0.55, 0.2)
		_ember_light.light_energy = 2.5
		_ember_light.omni_range = 7.0
		_ember_light.position = Vector3(0, 1.2, 0)
		carrier.add_child(_ember_light)
	if by == Net.me():
		player.weapon.hands_full = true
		hud.notify("You carry an ember from %s. You cannot shoot with it in your hands. Get it to a dark beacon; your escort must keep you alive." % WPlaces.BEACONS[i].name)
	else:
		hud.notify("%s carries an ember from %s. Keep them alive to the next dark beacon." % [Net.name_of(by), WPlaces.BEACONS[i].name])
	for k in beacon_nodes.size():
		_beacon_prompt(k)


func _rq_ember_kindle(by: int, i: int, key: Array = []) -> void:
	if not Net.authority():
		return
	if by != ember_by or i in lit or vigils.has(i) or not _key_fits(i, key):
		if not key.is_empty():
			Net.call_peer(by, "_w_give", [key])
		return
	if not key.is_empty():
		vigil_paid[i] = {"by": by, "items": key}
	shared("_w_ember_end", [true])
	var t := EMBER_VIGIL
	if second_front(beacon_nodes[i].pos, false, i) != null:
		t = FRONT_VIGIL
	shared("_w_vigil", [i, t])


func _w_ember_end(delivered: bool) -> void:
	if ember_by == Net.me():
		player.weapon.hands_full = false
	if not delivered and ember_by != 0:
		hud.notify("The ember is out. It has to be carried again from a lit beacon.")
	elif delivered:
		hud.notify("The ember catches. Hold the beacon while it takes.")
	ember_by = 0
	ember_from = -1
	if is_instance_valid(_ember_light):
		_ember_light.queue_free()
	for k in beacon_nodes.size():
		_beacon_prompt(k)


## Host: the waste comes for the ember while it is carried; the carrier falling or leaving puts it out.
func _ember_tick(delta: float) -> void:
	if ember_by == 0 or not Net.authority():
		return
	var carrier: Node3D = player if ember_by == Net.me() else avatars.get(ember_by)
	if not is_instance_valid(carrier) or (carrier == player and (downed or _pfail)) or (carrier != player and carrier.downed):
		shared("_w_ember_end", [false])
		return
	_ember_t -= delta
	if _ember_t <= 0.0:
		_ember_t = 18.0 if night else 26.0
		if alive_count() < WCrowd.ALIVE_CAP:
			var roster: Array = forms_at(carrier.global_position)
			for k in randi_range(2, 3):
				var e = _spawn_near(roster[randi() % roster.size()], carrier.global_position, 30.0, 45.0)
				if e and e.has_method("seek"):
					e.seek(carrier.global_position, 40.0)


const BEACON_THERE := 250.0   ## near enough to a beacon as it catches to share in its credit
var kindled = null              ## the beacons this pilgrim has credit for (null: not yet known)


## The beacons this pilgrim keeps credit for. A character from before credit was kept has every lit one.
func my_kindled() -> Array:
	if kindled == null:
		kindled = lit.duplicate()
	return kindled


## This pilgrim's own credit for a beacon: its place in their tally, and a boon to choose.
func _keep_credit(i: int) -> void:
	if not i in my_kindled():
		kindled.append(i)
	var rr := RandomNumberGenerator.new()
	rr.seed = hash([i, kindled.size(), skills.boons.size(), Net.me(), Time.get_ticks_usec()])
	if skills.boon_offer.is_empty():
		skills.boon_offer = skills.roll_boons(rr)
	if is_instance_valid(ui) and not skills.boon_offer.is_empty():
		get_tree().create_timer(3.5, false).timeout.connect(func():
			if is_instance_valid(ui) and not skills.boon_offer.is_empty():
				ui.open_boons(WPlaces.BEACONS[i].name))


## Beacon sightlines: the lair nearest a place whose ground has not yet been seen.
func lair_seen_from(p: Vector2) -> Dictionary:
	var best := {}
	var bd := INF
	for l in lairs:
		if is_revealed(l.pos):
			continue
		var d := p.distance_to(Vector2(l.pos.x, l.pos.z))
		if d < bd:
			bd = d
			best = l
	return best


## The unlit beacon nearest a place (never the ninth while others stand dark), or -1.
func next_dark_beacon(from: Vector3) -> int:
	var best := -1
	var bd := INF
	for k in WPlaces.BEACONS.size():
		if k in lit or (k == 8 and lit.size() < 8):
			continue
		var d := Vector2(from.x, from.z).distance_to(WPlaces.bpos(k))
		if d < bd:
			bd = d
			best = k
	return best


## A tall, faint column seen from far across the waste, through the haze: a goal on the horizon.
## A column of smoke (or light) standing over a place, seen from far across the waste: soft-edged,
## with wisps climbing it, thinning to nothing at the top, bent a little by the wind.
static func landmark_column(c: Color, height: float, radius: float, light := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * (1.6 if light else 7.0)
	cm.bottom_radius = radius * (1.0 if light else 1.8)
	cm.height = height
	cm.radial_segments = 24
	cm.rings = 12
	cm.cap_top = false
	cm.cap_bottom = false
	mi.mesh = cm
	var m := ShaderMaterial.new()
	m.shader = load("res://world/column_light.gdshader" if light else "res://world/column_smoke.gdshader")
	# Seen through its middle the column is thicker than its colour alone gave before: a little more of it
	m.set_shader_parameter("tint", Color(c.r, c.g, c.b, minf(1.0, c.a * (1.6 if light else 2.4))))
	m.set_shader_parameter("height", height)
	m.set_shader_parameter("wisp", 0.35 if light else 0.75)
	m.set_shader_parameter("rise", 6.0 if light else 2.2)
	m.set_shader_parameter("sway", 0.0 if light else height * 0.06)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = height * 0.1
	return mi


## The goals on the horizon follow the world: a dead beacon's smoke until it burns, a lair's while
## its great one waits there.
## Only the dark beacon to make for next stands out over the whole waste; the others show their smoke
## once one is close (so the sky is not a forest of columns), and a lair's only near it.
const DARK_NEAR := 350.0   ## a dark beacon other than the next one shows within this
const LAIR_NEAR := 450.0   ## and a waiting great one's smoke within this

func _landmarks_tick() -> void:
	var here: Vector3 = player.global_position if is_instance_valid(player) else Vector3.INF
	var next := next_dark_beacon(here) if here != Vector3.INF else -1
	for i in beacon_nodes.size():
		var b: Dictionary = beacon_nodes[i]
		if b.has("dark"):
			var dark: bool = not (i in lit) and not vigils.has(i) and (i != 8 or lit.size() >= 8)
			var near: bool = here != Vector3.INF and Vector2(here.x, here.z).distance_to(WPlaces.bpos(i)) < DARK_NEAR
			(b.dark as Node3D).visible = dark and (i == next or near)
	for l in lairs:
		if l.has("smoke") and is_instance_valid(l.smoke):
			var lp: Vector3 = l.pos
			(l.smoke as Node3D).visible = lair_ready(l) and here != Vector3.INF and Vector2(here.x, here.z).distance_to(Vector2(lp.x, lp.z)) < LAIR_NEAR
	_embers_tick()


var _embers: CPUParticles3D = null

## Embers drift off the ash toward the goal being followed: a hint in the world, not on the screen.
## They show only now and then, when the goal is far and the pilgrim is on foot and not fighting.
func _embers_tick() -> void:
	if Net.dedicated or not is_instance_valid(player) or not Game.embers_on:
		return
	if _embers == null:
		_embers = CPUParticles3D.new()
		_embers.amount = 10
		_embers.lifetime = 2.6
		_embers.local_coords = false
		_embers.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		_embers.emission_sphere_radius = 2.2
		_embers.gravity = Vector3(0, 0.25, 0)
		_embers.initial_velocity_min = 2.0
		_embers.initial_velocity_max = 3.2
		_embers.spread = 9.0
		_embers.scale_amount_min = 0.6
		_embers.scale_amount_max = 1.1
		var q := QuadMesh.new()
		q.size = Vector2(0.08, 0.08)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(1.0, 0.62, 0.25, 0.9)
		# A soft round glow; bare, each ember drew as a little flat square
		m.albedo_texture = Relics._soft_dot()
		q.material = m
		_embers.mesh = q
		var fade := Gradient.new()
		fade.set_color(0, Color(1, 1, 1, 0))
		fade.add_point(0.2, Color(1, 1, 1, 1))
		fade.set_color(fade.get_point_count() - 1, Color(1, 1, 1, 0))
		_embers.color_ramp = fade
		_embers.emitting = false
		add_child(_embers)
	var t = null
	if quests and quests.quests.has(quests.tracked) and quests.quests[quests.tracked].state == "active":
		t = quests.target_of(quests.quests[quests.tracked])
	var me: Vector3 = player.global_position
	var far: bool = t is Vector3 and Vector2(t.x - me.x, t.z - me.z).length() > 45.0
	# A short drift every half minute or so, and while standing still and lost
	var calm: bool = player.cur_speed < 0.5 or fmod(clock * 60.0, 30.0) < 4.0
	var on: bool = far and calm and not player.input_locked and (player.weapon == null or player.weapon._quiet > 6.0)
	if on:
		var d := Vector3(t.x - me.x, 0, t.z - me.z).normalized()
		_embers.global_position = me + Vector3(0, 1.1, 0) + d * 1.5
		_embers.direction = d
	_embers.emitting = on


func _light_beacon(i: int, on: bool) -> void:
	if on and ready_world:
		autosave_soon(1.0)
	var b: Dictionary = beacon_nodes[i]
	b.flame.visible = on
	b.flame.scale = Vector3.ONE
	b.beam.visible = on
	b.light.light_energy = 3.0 if on else 0.0
	_beacon_prompt(i)


const BASE_SAFE := 40.0    ## the ground a campfire keeps: a snug one keeps the night off it (0.41)
const BARE_WARD := 15.0    ## a bare campfire keeps only this much from rising, as a torch does
const TOWN_SAFE := 30.0    ## beyond a settlement's wall, how far its watch reaches
const RAID_CHANCE := 0.07  ## each night, the chance a camp with someone near it is raided

var raiding := {}          ## campfire piece id -> seconds the raid has left
## The great ones' powers: a trophy laid at a shrine once, and then taken up there for a while.
const POWERS := Items.POWERS
const POWER_SECS := 1800.0  ## how long a power lasts once taken up
var power := ""             ## the trophy whose power this pilgrim carries now
var power_left := 0.0
const GREAT_EVERY := 7       ## every seventh night the great raid comes
var great := {}             ## the great raid tonight (host): spawned, and where it falls


## Where nothing rises: a town's watch, a lit beacon's ground, the hall below, and the ward of a fire or a light.
## (A bare campfire's ward is small; see base_at. The night's walkers may still walk in to it: see sheltered_at.)
func safe_at(p: Vector3) -> bool:
	if hall and hall.inside(p):
		return true   # the night does not come down the Lake Stair: only the hall's own answer
	if beacon_ground(p):
		return true
	return town_watch_at(p) or base_at(p) >= 0


## Within a town's watch: its wall and TOWN_SAFE past it, further where the warden's lamps are up (0.41).
func town_watch_at(p: Vector3) -> bool:
	if settlement_at(p, TOWN_SAFE) != "":
		return true
	if towns == null:
		return false
	var k := settlement_at(p, TOWN_SAFE + WTowns.LAMPS_REACH)
	return k != "" and towns.lamps_here(k)


## Within a lit beacon's night ground (0.41: smaller than the ground it clears when it catches).
func beacon_ground(p: Vector3) -> bool:
	for i in lit:
		if Vector2(p.x, p.z).distance_to(WPlaces.bpos(i)) < WPlaces.BEACON_NIGHT * flame_of(i):
			return true
	return false


## Where the night does not come at all (0.41): no wave is sent there, what strays in is taken, and the night may
## be slept through: a town's watch, a lit beacon's ground, the hall below, or a snug camp. A bare fire, a torch
## or a lamp only keeps anything from rising close by; the night's walkers still come in to it from the dark.
func sheltered_at(p: Vector3) -> bool:
	if hall and hall.inside(p):
		return true
	if beacon_ground(p) or town_watch_at(p) or watch_fire_at(p):
		return true
	return snug_base_at(p) >= 0


# ------------------------------------------------------------------ the Long Table (0.50)

const TABLE_HOURS := 4.0   ## a meal laid stays on the table this long
var _table_ate := {}       ## pid -> the laying (its hour) this pilgrim has eaten from


## Whether a meal is laid on this table now.
func table_laid(pid: int) -> bool:
	var pc: Dictionary = pieces.get(pid, {})
	return not pc.is_empty() and str(pc.get("crop", "")) != "" and world_hours() - float(pc.get("sown", 0.0)) < TABLE_HOURS


## E at a long table: with a meal laid, sit down to it (once a laying, and none of the pack is taken); with none, lay
## the best cooked meal from the pack, and everyone who comes to the table gets it.
func long_table(pid: int) -> void:
	if not pieces.has(pid):
		return
	if not table_laid(pid):
		var best := ""
		for slot in inv.slots:
			if slot == null:
				continue
			var info: Dictionary = Items.info(str(slot.id))
			if not (info.get("meal", {}) as Dictionary).is_empty() and (best == "" or float(info.get("food", 0.0)) > float(Items.info(best).get("food", 0.0))):
				best = str(slot.id)
		if best == "" or inv.take(best, 1) < 1:
			hud.notify("Lay a cooked meal from your pack on the table, and everyone who sits down to it gets that meal.")
			return
		shared("_w_plant", [pid, best, world_hours()])
		shared("_w_note", ["%s laid %s on the long table." % [Net.my_name(), Items.iname(best).to_lower()]])
		_table_ate.erase(pid)
		_table_eat.call_deferred(pid)
		return
	_table_eat(pid)


func _table_eat(pid: int) -> void:
	if not table_laid(pid):
		return
	var pc: Dictionary = pieces[pid]
	if is_equal_approx(float(_table_ate.get(pid, -1.0)), float(pc.sown)):
		hud.notify("You have eaten from this meal. The table is cleared four hours after it was laid.")
		return
	var id := str(pc.crop)
	var info: Dictionary = Items.info(id)
	var meal: Dictionary = info.get("meal", {})
	if meal_room(id) < 0:
		hud.notify("No room for another meal yet. Wait until one wears thin.")
		return
	_table_ate[pid] = float(pc.sown)
	_take_meal(id, meal)
	food = minf(100.0, food + float(info.get("food", 0.0)))
	player.health = clampf(player.health + maxf(0.0, float(info.get("heal", 0.0))), 1.0, player.max_health)
	hud.set_health(player.health / player.max_health, true)
	sfx("drink", -6)


## Within a village's Watch-fire ground (0.50): the night does not come in, as in a town's watch.
func watch_fire_at(p: Vector3) -> bool:
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind == "watch_fire" and Vector2(p.x, p.z).distance_to(Vector2(pc.pos.x, pc.pos.z)) < float(Items.PIECES.watch_fire.ward):
			return true
	return false


## (host) A shot struck a piece (0.50): an oil trench takes light.
func shot_piece(pid: int, at: Vector3) -> void:
	if pieces.has(pid) and pieces[pid].kind == "oil_trench":
		if Net.authority():
			builder.fire_reached(at, 0.5)
		else:
			shared("_rq_trench", [pid, "light"])


## A guard's shot (0.50): a flash and a crack where they stand, everyone's own.
func _w_guard_shot(from: Vector3, to: Vector3) -> void:
	if Net.dedicated or player == null or player.global_position.distance_to(from) > 160.0:
		return
	folk_shot("carbine", from, to, "rifle", -8)
	burst(from, Color(1.0, 0.8, 0.45))


## A lit snug camp whose ground this is, or -1: a burning campfire with a roof over it and walls about it.
func snug_base_at(p: Vector3, extra := 0.0) -> int:
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind == "campfire" and burning(pid) and Vector2(p.x, p.z).distance_to(Vector2(pc.pos.x, pc.pos.z)) < BASE_SAFE + extra and snug_fire(pid):
			return pid
	return -1


const SNUG_ROOF_R := 8.0     ## a roof this near the fire
const SNUG_WALL_R := 10.0    ## and this many walls this near it make a camp snug
const SNUG_WALLS := 3
const WALL_KINDS := ["wall", "window", "doorway", "door", "stonewall", "palisade", "barricade", "dome_barricade"]
var _snug := {}   ## campfire piece id -> [snug, msec it was looked at]

## Whether a campfire is snug: a roof over it and walls about it. Looked at again every few seconds.
func snug_fire(pid: int) -> bool:
	var now := Time.get_ticks_msec()
	var c: Array = _snug.get(pid, [])
	if not c.is_empty() and now - int(c[1]) < 4000:
		return bool(c[0])
	var at: Vector3 = pieces[pid].pos
	var roof := false
	var walls := 0
	for q in pieces:
		var pc: Dictionary = pieces[q]
		var d: float = pc.pos.distance_to(at)
		if d < SNUG_ROOF_R and WBuilder.acts(pc.kind) == "roof" or (pc.kind == "roof" and d < SNUG_ROOF_R):
			roof = true
		if pc.kind == "floor" and d < SNUG_ROOF_R and float(pc.pos.y) > at.y + 1.5:
			roof = true   # the floor of the storey above is this one's roof (0.45)
		if d < SNUG_WALL_R and (pc.kind in WALL_KINDS or WBuilder.acts(pc.kind) in WALL_KINDS):
			walls += 1
	var ok := roof and walls >= SNUG_WALLS
	_snug[pid] = [ok, now]
	return ok


# ---- the town's reach (0.41): the further from a town's wall, the worse the night

const REACH_BANDS := [150.0, 450.0, 900.0]    ## the watch, the roads, the dark country; past the last, the deep dark
const REACH_NAMES := ["the town's watch", "the roads", "the dark country", "the deep dark"]
const REACH_WAVE := [0.5, 1.0, 1.5, 2.0]      ## the size of the night's waves in each band
const REACH_DREAD := [0.5, 1.0, 2.0, 2.5]     ## how fast dread grows
const REACH_RAID := [0.0, 0.07, 0.2, 0.35]    ## each night, the chance a camp is raided
const REACH_BROKEN := [0.0, 0.15, 0.35, 0.6]  ## the chance a night slept out in the open is broken
const REACH_GREATER := [0.0, 0.0, 0.08, 0.3]  ## something greater walks, from the second night
const OPEN_REST := 70.0                       ## rest from a night out in the open goes no higher

## How far this is from the nearest town's wall (a city's too), in paces; 0 inside one.
func reach_of(p: Vector3) -> float:
	var best := INF
	for k in WPlaces.SETTLEMENTS:
		if not WPlaces.settle_at.has(k):
			continue
		var d := Vector2(p.x, p.z).distance_to(WPlaces.spos(k)) - float(WPlaces.SETTLEMENTS[k].radius)
		best = minf(best, d)
	return maxf(best, 0.0)


## Which band of the reach this is in: 0 the watch, 1 the roads, 2 the dark country, 3 the deep dark.
## Out on the sea and the isles of the near sea, with no town near, it is never worse than the dark country.
func reach_band(p: Vector3) -> int:
	var d := reach_of(p)
	var b := 3
	for i in REACH_BANDS.size():
		if d < float(REACH_BANDS[i]):
			b = i
			break
	if b == 3 and maxf(absf(p.x), absf(p.z)) > WPlaces.HALF:
		b = 2
	return b


const TORCH_SAFE := 15.0

## Built ground (0.45): the squares a pilgrim's building stands on, and the square about each. Nothing is put down
## there: no walker rises on a floor or in a yard (those that would are moved out past the edge), and the deadwood,
## stone and trees under a base are gone from it while it stands, to come back if it is taken down.
var built_ver := 0          ## counted up by the builder each time a piece is put up or taken down
var _built := {}
var _built_ver_seen := -1
var _settle_due := false

func built_cells() -> Dictionary:
	if _built_ver_seen != built_ver:
		_built_ver_seen = built_ver
		_built.clear()
		for pid in pieces:
			var p: Vector3 = pieces[pid].pos
			var c := Vector2i(floori(p.x / WBuilder.GRID), floori(p.z / WBuilder.GRID))
			for dx in [-1, 0, 1]:
				for dz in [-1, 0, 1]:
					_built[c + Vector2i(dx, dz)] = true
	return _built


func built_over(p: Vector3) -> bool:
	return built_cells().has(Vector2i(floori(p.x / WBuilder.GRID), floori(p.z / WBuilder.GRID)))


## A pilgrim's base (0.50): the ground within BASE_GROUND of anything they have built, and a campfire's whole ground
## (BASE_SAFE), lit or not. Nothing rises there, whatever calls it up (the night, a raid, a ruin's guard, a band of
## the Hearthless): what would rise there rises past the edge of the base instead, and may walk in from there.
const BASE_GROUND := 15.0
var _base_cells := {}
var _base_ver_seen := -1

func base_cells() -> Dictionary:
	if _base_ver_seen != built_ver:
		_base_ver_seen = built_ver
		_base_cells.clear()
		var g := WBuilder.GRID
		var reach := {}   # each built square once, with the most ground it keeps (many pieces share a square)
		for pid in pieces:
			var pc: Dictionary = pieces[pid]
			var p: Vector3 = pc.pos
			var c := Vector2i(floori(p.x / g), floori(p.z / g))
			var r := BASE_SAFE if WBuilder.acts(str(pc.kind)) == "campfire" else BASE_GROUND
			reach[c] = maxf(float(reach.get(c, 0.0)), r)
		for c in reach:
			var n := ceili(float(reach[c]) / g)
			var r2: float = pow(float(reach[c]) / g + 0.5, 2.0)
			for dx in range(-n, n + 1):
				for dz in range(-n, n + 1):
					if dx * dx + dz * dz <= r2:
						_base_cells[c + Vector2i(dx, dz)] = true
	return _base_cells


func in_base(p: Vector3) -> bool:
	return base_cells().has(Vector2i(floori(p.x / WBuilder.GRID), floori(p.z / WBuilder.GRID)))


## Where a form bound for p rises instead (0.50.1): p itself when it is not in a base, else the nearest dry ground
## past the base's edge (water, for one bound for the water), out along toward (the way it came from), or straight
## out from the nearest piece. Every foe that rises goes through spawn_at, and every one that comes up out of nowhere
## near a pilgrim (one that phases, burrows, blinks, or is drawn back to a pilgrim when walled off) asks here
## first, so none is ever set down inside.
func out_of_base(p: Vector3, toward := Vector3.ZERO) -> Vector3:
	if not in_base(p) or terrain == null:
		return p
	if p.y < terrain.height_at(p.x, p.z) - 20.0:
		return p   # a vault, a hall or a deep place far under a base is not the base
	var dir := Vector2(toward.x, toward.z)
	if dir.length() < 0.01:
		var best := INF
		for pid in pieces:
			var q: Vector3 = pieces[pid].pos
			var d := Vector2(p.x - q.x, p.z - q.z)
			if d.length() < best:
				best = d.length()
				dir = d
	if dir.length() < 0.01:
		dir = Vector2.RIGHT.rotated(randf() * TAU)
	dir = dir.normalized()
	var wet := terrain.is_water(p.x, p.z, 0.3)   # one of the water's own (an eel, the Wyrm) stays in the water
	# The way it came first, then round to either side of it, so a base against the sea still has a way out
	for turn in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, PI]:
		var dv := dir.rotated(turn)
		var x := p.x
		var z := p.z
		for i in BASE_STEPS:
			x += dv.x * WBuilder.GRID
			z += dv.y * WBuilder.GRID
			if in_base(Vector3(x, 0, z)) or terrain.is_water(x, z, 0.3) != wet:
				continue
			return Vector3(x, p.y if wet else terrain.height_at(x, z) + clampf(p.y - terrain.height_at(p.x, p.z), 0.6, 10.0), z)
	return p


## Where a form walled off from its pilgrim a while is drawn back to, out in the waste (0.50.1): on its own side
## of them, between the two, and never nearer than RISE_CLEAR nor in a base, so it is seen coming. Before, it came
## back ten paces behind whichever way the pilgrim faced, so one who turned to fight what chased them found more at
## their back. Null when no such spot is in their sight: then it is left to walk.
func rescue_toward(p: Node3D, from: Vector3, high := false):
	var pp: Vector3 = p.global_position
	var to := Vector2(from.x - pp.x, from.z - pp.z)
	var far := to.length()
	if far < 0.5:
		return null
	to = to / far
	for r: float in [RISE_CLEAR + 5.0, RISE_CLEAR + 15.0, RISE_CLEAR]:
		if r > far + 5.0:
			continue
		for turn: float in [0.0, 0.3, -0.3]:
			var d := to.rotated(turn) * r
			var c := Vector3(pp.x + d.x, 0, pp.z + d.y)
			c.y = terrain.height_at(c.x, c.z)
			if in_base(c) or terrain.is_water(c.x, c.z, 0.3):
				continue
			var spot = open_spot_near(c, 0.0, 2.0, high)
			if spot != null and not in_base(spot) and not _near_pilgrim(spot, RISE_CLEAR - 3.0):
				return spot
	return null


## Nothing is ever set down in a pilgrim, nor so close it is in them at once (0.50.1): one bound for within
## BODY_CLEAR of anyone (a pack's fellow, a husk's halves, a brood, a mite, by a pilgrim who stands among them) is set
## out to that far, the way it already lay from them.
const BODY_CLEAR := 2.5

func off_pilgrims(p: Vector3) -> Vector3:
	for pass_n in 3:
		var moved := false
		for t in targets():
			var tp: Vector3 = t.global_position
			var d := Vector2(p.x - tp.x, p.z - tp.z)
			if d.length() >= BODY_CLEAR or absf(p.y - tp.y) > 3.0:
				continue
			if d.length() < 0.05:
				d = Vector2.RIGHT.rotated(randf() * TAU)
			d = d.normalized() * (BODY_CLEAR + 0.2)
			var y := p.y - terrain.height_at(p.x, p.z) if terrain else 0.0
			p = Vector3(tp.x + d.x, p.y, tp.z + d.y)
			if terrain and not terrain.is_water(p.x, p.z, 0.3):
				p.y = maxf(p.y, terrain.height_at(p.x, p.z) + clampf(y, 0.6, 10.0))
			moved = true
		if not moved:
			break
	return p


## A piece went up or came down: once the frame is done, clear (or give back) the ground under the building.
func ground_changed() -> void:
	built_ver += 1
	if not _settle_due:
		_settle_due = true
		call_deferred("_ground_settle")


func _ground_settle() -> void:
	_settle_due = false
	for nd in nodes:
		var np: Vector3 = nd.pos if nd.pos is Vector3 else Vector3(nd.pos.x, 0, nd.pos.y)
		var under := built_over(np)
		if under != bool(nd.get("under", false)):
			nd.under = under
			if is_instance_valid(nd.node):
				_w_node(int(nd.id), int(nd.charges), int(nd.back))
	if woodcut:
		woodcut.settle_ground()

## The campfire or torch whose ground this is, or -1. A campfire is what makes a camp.
func base_at(p: Vector3, extra := 0.0, fires_only := false) -> int:
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		# A torch, brazier or lamp-post wards its own few paces (its "ward"); only a campfire makes a camp
		# A bare campfire wards only a torch's few paces against what rises; a snug one its whole ground (0.41).
		# Asked for its ground as a base (fires_only: its chests, its hardships), a campfire's is always the whole.
		var r := (BASE_SAFE if fires_only or snug_fire(pid) else BARE_WARD) if pc.kind == "campfire" else (float(Items.PIECES.get(pc.kind, {}).get("ward", -1.0)) if not fires_only else -1.0)
		if r > 0.0 and not burning(pid):
			continue
		if r > 0.0 and Vector2(p.x, p.z).distance_to(Vector2(pc.pos.x, pc.pos.z)) < r + extra:
			return pid
	return -1


# ------------------------------------------------------------------ a base's stores

## Inside a base (near a lit campfire), what lies in its chests counts as carried for making and
## building, so a pilgrim need not run from chest to chest. Chests within the fire's reach count.
## A work station (a bench, armoury, anvil, furnace, cooking station or stove) draws on the chests about it
## too, lit campfire or none: a furnace by the woodpile and an ore chest works as a workbench by its crates does.
const STATION_KINDS := ["bench", "cookpot", "furnace"]
const STATION_NEAR := 6.5     ## standing at a station (as WUI.at_bench measures it)
const STATION_CHESTS := 12.0  ## the chests a station reaches

func base_chests() -> Array:
	if player == null:
		return []
	var me: Vector3 = player.global_position
	var centres: Array = []   # [flat centre, reach]
	var fire := base_at(me, 0.0, true)
	if fire >= 0:
		centres.append([Vector2(pieces[fire].pos.x, pieces[fire].pos.z), BASE_SAFE])
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if WBuilder.acts(pc.kind) in STATION_KINDS:
			var q: Vector3 = pc.pos
			if Vector2(q.x - me.x, q.z - me.z).length() < STATION_NEAR and absf(q.y - me.y) < 4.0:
				centres.append([Vector2(q.x, q.z), STATION_CHESTS])
	if centres.is_empty():
		return []
	var out: Array = []
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if WBuilder.acts(pc.kind) != "chest" or not containers.has("p%d" % pid):
			continue
		var at := Vector2(pc.pos.x, pc.pos.z)
		for c in centres:
			if at.distance_to(c[0]) < float(c[1]):
				out.append("p%d" % pid)
				break
	return out


func stock_count(id: String) -> int:
	var n := inv.count(id)
	for cid in base_chests():
		n += _cont_count(cid, id)
	return n


func stock_has_all(cost: Dictionary) -> bool:
	if inv.has_all(cost):
		return true
	for k in cost:
		if stock_count(k) < int(cost[k]):
			return false
	return true


## Pays from the pack first, then from the base's chests (the host takes those).
func stock_pay(cost: Dictionary) -> bool:
	if not stock_has_all(cost):
		return false
	var cids := base_chests()
	for k in cost:
		var need := int(cost[k])
		var from_pack := mini(need, inv.count(k))
		if from_pack > 0:
			inv.take(k, from_pack)
		if need - from_pack > 0:
			shared("_rq_spend", [Net.me(), cids, k, need - from_pack])
			# Seen at once here too, so the menus count right until the host's word arrives
			if not Net.authority():
				_spend_local(cids, k, need - from_pack)
	return true


func _rq_spend(_by: int, cids: Array, item: String, n: int) -> void:
	if not Net.authority():
		return
	for cid in cids:
		if n <= 0:
			break
		if not containers.has(cid):
			continue
		var data: Array = containers[cid]
		for i in data.size():
			if n <= 0:
				break
			if data[i] != null and data[i][0] == item:
				var t := mini(n, int(data[i][1]))
				n -= t
				data[i][1] = int(data[i][1]) - t
				if int(data[i][1]) <= 0:
					data[i] = null
		shared("_w_cont", [cid, data])
	if n > 0:
		if _by == Net.me():
			_w_spend_short(item, n)
		else:
			Net.call_peer(_by, "_w_spend_short", [item, n])


## The host found the chests short: two spent the same things at once. The spender pays the rest from
## the pack if they can, and is told.
func _w_spend_short(item: String, n: int) -> void:
	var t := mini(n, inv.count(item))
	if t > 0:
		inv.take(item, t)
	if n - t > 0 and hud:
		hud.notify("Someone took the last %s from the chests first." % Items.iname(item))


func _spend_local(cids: Array, item: String, n: int) -> void:
	for cid in cids:
		var data: Array = containers.get(cid, [])
		for i in data.size():
			if n > 0 and data[i] != null and data[i][0] == item:
				var t := mini(n, int(data[i][1]))
				n -= t
				data[i][1] = int(data[i][1]) - t
				if int(data[i][1]) <= 0:
					data[i] = null


# ------------------------------------------------------------------ food and rest

var food := 100.0
var rest := 100.0
const FOOD_SECONDS := 3000.0   ## a full belly empties in fifty minutes
const REST_SECONDS := 3600.0   ## a rested body tires in an hour awake


func _needs_tick(delta: float) -> void:
	if Net.dedicated or _pfail or downed:
		return
	scars.tick(delta)
	var work := 1.6 if player.cur_speed > 4.5 else 1.0
	var wn := WArms.worn(arms)
	var nm := WRules.needs_mult()
	var fw := skills.wear_mult()   # the Far Walker
	food = maxf(0.0, food - delta * 100.0 / FOOD_SECONDS * work * float(wn.hunger) * nm * fw)
	rest = maxf(0.0, rest - delta * 100.0 / REST_SECONDS * float(wn.weary) * nm * fw)
	var slow := (0.85 if rest <= 0.0 else (0.93 if rest < 20.0 else 1.0)) * float(wn.speed)
	if ember_by == Net.me():
		slow *= 0.85   # an ember in both hands
	player.walk_speed = 3.4 * skills.speed_mult() * slow * dev_fast * alchemy.speed_mult()
	player.run_speed = 5.8 * skills.speed_mult() * slow * dev_fast * alchemy.speed_mult()
	if dev:
		dev.tick()
	# Breath comes back slower when weary or starving, and slower still under heavy plate
	player.stamina_mult = (0.6 if rest < 20.0 else 1.0) * (0.7 if food <= 0.0 else 1.0) / maxf(0.8, float(wn.weary))
	player.stamina_mult *= (1.0 + meal_sum("breath")) * (1.3 if rested > 0.0 else 1.0) * skills.breath_mult()
	_meals_tick(delta)
	alchemy.tick(delta)
	_land_tick(delta)
	_afflict_tick(delta)
	wounds.tick(delta)
	if _pfail or downed:
		return   # bled out
	if lit.size() != _lit_seen:
		_lit_seen = lit.size()
		_apply_skills()
	if food <= 0.0:
		_starve_t -= delta
		if _starve_t <= 0.0:
			_starve_t = 6.0
			player.health = maxf(1.0, player.health - 3.0)
			hud.set_health(player.health / player.max_health, true)
	if is_instance_valid(ui):
		ui.set_needs(food, rest)
	_need_warn(delta)


var _starve_t := 6.0
var _warned := {}


func _need_warn(_delta: float) -> void:
	for k in [["food", food, "You are hungry. Eat something."], ["rest", rest, "You are weary. Sleep at a bedroll or by a fire."]]:
		var low: bool = k[1] < 20.0
		if low and not _warned.get(k[0], false):
			hud.notify(k[2])
		_warned[k[0]] = low


## The best healing carried, used at a key: the one that heals most first; burning or in tar,
## the elixir that ends them.
func best_heal() -> String:
	var best := ""
	var most := 0.0
	for id in Items.DB:
		var info: Dictionary = Items.DB[id]
		if str(info.get("kind", "")) != "medicine" or float(info.get("heal", 0.0)) <= 0.0 or inv.count(id) < 1:
			continue
		if id == "bandage" and wounds.wants_bandage():
			continue   # kept for what it can close (WWounds)
		var h := float(info.heal) + (1000.0 if id == "elixir" and (_burn > 0.0 or _slow > 0.0) else 0.0)
		if h > most:
			most = h
			best = id
	return best


func quick_heal() -> void:
	var id := best_heal()
	if id == "" and inv.count("bandage") > 0 and wounds.wants_bandage():
		eat("bandage")   # (it says how a bandage is used on a wound)
	elif id == "":
		hud.notify("You carry nothing that heals.")
	elif eat(id):
		hud.notify("%s used. %d left." % [Items.info(id).name, inv.count(id)])


## Smoking: a side pleasure, never on the main path. A cigarette burns down on its own while you keep at
## whatever you are doing, and steadies the hands a little; shared, it steadies friends. Each kind of leaf
## smokes its own way: [burn: how long one lasts, against the plain; power: how much steadier; linger:
## seconds the calm stays after; leaf: what it is rolled from; short: its name on the wheel].
const CIGS := {
	"cigarettes": {"burn": 1.0, "power": 1.0, "linger": 8.0, "leaf": "ash_leaf", "short": "an ash-leaf"},
	"cig_salt": {"burn": 1.6, "power": 1.0, "linger": 8.0, "leaf": "salt_leaf", "short": "a salt-leaf"},
	"cig_ember": {"burn": 0.6, "power": 1.8, "linger": 8.0, "leaf": "ember_leaf", "short": "an ember-leaf"},
	"cig_fine": {"burn": 1.1, "power": 1.2, "linger": 30.0, "leaf": "cured_leaf", "short": "a cured one"},
	"cig_rust": {"burn": 1.0, "power": 1.0, "linger": 8.0, "leaf": "rust_leaf", "short": "a rust-leaf", "traits": ["dry"]},
	"cig_hollow": {"burn": 1.0, "power": 1.0, "linger": 8.0, "leaf": "hollow_leaf", "short": "a hollow-leaf", "traits": ["kind"]},
	"cig_basalt": {"burn": 1.2, "power": 1.0, "linger": 8.0, "leaf": "basalt_leaf", "short": "a basalt-leaf", "traits": ["steady"]},
	"cig_tar": {"burn": 1.2, "power": 1.0, "linger": 8.0, "leaf": "tar_leaf", "short": "a tar-leaf", "traits": ["thick"]},
}
const LIGHTERS := ["lighter", "lighter_steel", "lighter_bone", "lighter_black"]
const SHARE_CALM := 90.0   ## seconds of steady nerves a shared smoke gives both
const LEAN_CALM := 30.0    ## and leaning in for a light
var smoking: WSmoke
var cig_last := "cigarettes"   ## the kind last lit: a tap lights that again
var cig_lit := {}              ## peer id -> true while their cigarette burns
var signals := {}              ## peer id -> [where, colour, until (ms)]: a smoke signal standing there
const SIGNAL_SECS := 60.0      ## how long a smoke signal stands, and shows on the compass
## A signal's smoke takes the leaf's colour: ember-leaf red, salt-leaf grey-blue
const SIGNAL_TINT := {"cig_ember": Color(0.75, 0.32, 0.22, 0.5), "cig_salt": Color(0.55, 0.62, 0.72, 0.5)}
var _fireside_said := false
var smoke_stats := {}          ## your own: how many lit, shared, given away, the kinds tried (kept with you)


## The kinds of cigarette in the pack, in a fixed order.
func cigs_held() -> Array:
	var out: Array = CIGS.keys().filter(func(k): return inv.count(k) > 0)
	# Your own brand, others' brands bought from a trader, and loose hand-rolled ones
	var more: Array = []
	for sl in inv.slots:
		if sl != null and not CIGS.has(str(sl.id)) and not str(sl.id) in more and Items.info(str(sl.id)).get("kind", "") == "smoke":
			more.append(str(sl.id))
	more.sort()
	return out + more


## The kind a tap lights: the last one lit, if any are left, else the first held.
func cig_pick() -> String:
	if inv.count(cig_last) > 0:
		return cig_last
	var held := cigs_held()
	return held[0] if not held.is_empty() else ""


func smoking_lit() -> bool:
	return smoking != null and smoking.lit


## The pilgrim's pack, with its pouch for smokes and lights.
static func _pack() -> Inventory:
	var p := Inventory.new()
	p.make_pouch()
	return p


## Lights a cigarette: it burns down on its own while you keep at whatever you are doing. A tap of the
## smoke key or using one from the pack comes here.
func smoke(id: String) -> bool:
	if id == "" or inv.count(id) < 1:
		hud.notify("You have no cigarettes.")
		return false
	# The man in the coat, talking and not yet drawn: hold one out and he takes it and goes his way
	var coat = _coat_listening(22.0)
	if coat != null and inv.take(id, 1) >= 1:
		shared("_rq_coat_smoke", [Net.me(), int(coat.net_id), smokeways.coat_given()])
		hud.notify("You hold out a cigarette.")
		return true
	if smokeways.ring_ready():
		smokeways.blow_ring()
		return true
	if smoking_lit():
		# One already lit: offer one to a friend at your side, and both of you steady for a while
		var f = _friend_beside(3.5)
		if f == null:
			hud.notify("You have one lit already.")
			return false
		return _share(f, id)
	return _light_kind(id)


## How you would light one here: "lighter", "fire" (a campfire, a town's hearth or a burning beacon),
## "friend" (lean in to one smoking), "match", or "" when there is nothing to light it with.
func light_source() -> String:
	for l in LIGHTERS:
		if inv.count(l) > 0:
			return "lighter"
	if near_fire(player.global_position, 4.0) or _near_lit_beacon(8.0):
		return "fire"
	if _lit_friend_beside(3.5) != null:
		return "friend"
	if inv.count("matches") > 0:
		return "match"
	return ""


func _near_lit_beacon(reach: float) -> bool:
	for i in lit:
		if int(i) >= 0 and int(i) < beacon_nodes.size() and beacon_nodes[int(i)].pos.distance_to(player.global_position) < reach:
			return true
	return false


## Out in the rain with no roof: a match is likelier to fail, and loose smokes are damp.
func _in_rain() -> bool:
	return weather != null and weather.kind == "rain" and float(weather.k) > 0.5 and not weather.sheltered


## A loud thing happened: the Dead Forest swallows sound, so there it carries only so far (WLands.hush_at).
func noise(at: Vector3, radius: float) -> void:
	var heard := radius * (lands.hush_at(at) * lands.carry_at(at) if lands else 1.0)   # (and the Salt Flats carry it)
	super(at, heard)
	if Net.authority():
		_startle(at, heard)
	elif Net.online and radius >= SHOT_SHARED and Time.get_ticks_msec() >= _shot_heard_ms:
		# A joiner's shot: the foes and the beasts are the host's, so the host is told where it was heard from
		# (a few times a second at most), and they hear it there as they would the host's own (Phase 3)
		_shot_heard_ms = Time.get_ticks_msec() + 400
		shared("_w_shot_heard", [at, heard])
	# A shot inside a town's walls, or close outside them (in a town a pilgrim's gun is carried low, so most are
	# fired at its gates), sends its folk running indoors (WTownsfolk.shot_in), on every machine. Not the pit's,
	# nor the night at the wall's: those have folk of their own to see to them.
	if radius >= 30.0 and Time.get_ticks_msec() >= _town_shot_ms:
		var k := settlement_at(at, SHOT_HEARD)
		if k != "" and not (towns and towns.fight_at(at)):
			_town_shot_ms = Time.get_ticks_msec() + 5000
			shared("_w_town_shot", [k, at, Net.me()])


var _shot_heard_ms := 0
const SHOT_SHARED := 30.0   ## a joiner's loud thing this far heard is told to the host (a suppressed shot is not)

## A joiner's shot, heard on the host by its foes and its beasts. (Every machine is told; only the host acts.)
func _w_shot_heard(at: Vector3, heard: float) -> void:
	if not Net.authority() or not at.is_finite() or not is_finite(heard):
		return
	heard = clampf(heard, 0.0, 200.0)
	for e in enemies:
		if is_instance_valid(e) and e.has_method("hear"):
			e.hear(at, heard)
	_startle(at, heard)


## A loud thing heard: the grazers near it bolt (WBeast.startle).
func _startle(at: Vector3, heard: float) -> void:
	for b in beasts.values():
		if is_instance_valid(b):
			b.startle(at, heard)


var _town_shot_ms := 0
const SHOT_HEARD := 30.0   ## a shot this far outside a town's edge is heard in it as a shot at its gates

func _w_town_shot(k: String, at: Vector3, by: int) -> void:
	WTownsfolk.shot_in(self, k, at, by == Net.me())


## How hard the wind blows where you stand, 0..1.
func _wind_here() -> float:
	if weather == null:
		return 0.0
	var spec: Dictionary = weather.KINDS.get(weather.kind, {})
	return clampf(float(spec.get("wind", 0.4)) * float(weather.k) * (1.0 - float(weather.inside)), 0.0, 1.0)


## Strikes a light: false (and says why) when there is nothing to light it with or the match blows out.
## Returns the source used, or "".
func _strike(id := "") -> String:
	var src := light_source()
	if src == "":
		hud.notify("Nothing to light it with. A match, a lighter, or a fire.")
		return ""
	if src == "match":
		inv.take("matches", 1)
		if id != "" and smokeways.has_trait(smokeways.spec_of(id), "dry"):
			return src   # a dry leaf catches at the first strike
		var fail := _wind_here() * 0.4 + (0.3 if _in_rain() else 0.0) + (0.15 if _in_rain() and inv.count("cig_case") == 0 else 0.0)
		if randf() < minf(fail, 0.7):
			sfx("whoosh", -30, null, 3.0)
			hud.notify("The match gutters out. %d left." % inv.count("matches"))
			return ""
	return src


## Lights one of this kind, if a light can be had.
func _light_kind(id: String) -> bool:
	if inv.count(id) < 1:
		return false
	var src := _strike(id)
	if src == "":
		return false
	inv.take(id, 1)
	_light_cig(id)
	cig_last = id
	smoke_log("lit", id)
	var wind := _wind_here()
	if wind >= 0.45 and sea and src != "friend":
		hud.notify("The smoke streams away %s." % _toward_word(sea.wind_ang))
	var damp := _in_rain() and inv.count("cig_case") == 0
	match src:
		"fire":
			hud.notify("You light it off the fire. Your hands steady.")
		"friend":
			var f = _lit_friend_beside(3.5)
			if f != null:
				player.calm_for(LEAN_CALM)
				shared("_w_lean", [Net.me(), int(f.peer_id)])
				hud.notify("You lean in to %s for a light." % Net.name_of(int(f.peer_id)))
		_:
			hud.notify("Damp. It takes a moment, then it catches." if damp else "You light a cigarette. Your hands steady.")
	return true


func _share(f, id: String) -> bool:
	if not smoking_lit():
		if not _light_kind(id):
			return false
	if inv.take(id, 1) < 1:
		return false
	var sp: Dictionary = smokeways.spec_of(id)
	player.calm_for(SHARE_CALM * (2.0 if smokeways.has_trait(sp, "kind") else 1.0))
	shared("_w_smoke_shared", [Net.me(), int(f.peer_id), id, sp])
	smoke_log("shared", id)
	hud.notify("You give %s a smoke." % Net.name_of(int(f.peer_id)))
	return true


## What the smoke key's wheel offers here and now: [what, label].
func smoke_options() -> Array:
	var out: Array = []
	var held := cigs_held()
	var lit_now := smoking_lit()
	if lit_now:
		out.append(["out", "Put it out"])
		out.append(["signal", "Send up a smoke signal"])
		if not player.get("on_break") and not _foe_near(30.0):
			out.append(["break", "Take a smoke break"])
		out.append(["ring", "Blow a ring"])
		if smokeways.ring_round().size() >= 2:
			out.append(["pass", "Pass it round"])
	elif held.size() == 1:
		out.append(["light:" + str(held[0]), "Light one"])
	else:
		for k in held:
			out.append(["light:" + str(k), "Light %s" % smokeways.spec_of(k).get("short", Items.iname(k))])
	var lf = _lit_friend_beside(3.5)
	if not lit_now and lf != null and not held.is_empty():
		out.append(["lean", "Lean in to %s for a light" % Net.name_of(int(lf.peer_id))])
	var f = _friend_beside(3.5)
	var pick := cig_pick()
	if f != null and pick != "" and inv.count(pick) >= (1 if lit_now else 2):
		out.append(["share", "Share with %s" % Net.name_of(int(f.peer_id))])
	if pick != "" and _coat_listening(22.0) != null:
		out.append(["coat", "Offer one to the man in the coat"])
	if pick != "" and _folk_beside(4.0) != null:
		out.append(["folk", "Offer one to the townsman"])
	if inv.count("papers") >= 1:
		for k in CIGS:
			if inv.count(CIGS[k].leaf) >= 1:
				out.append(["roll:" + k, "Roll %s by hand" % CIGS[k].short])
		if inv.count("blend_leaf") >= 1:
			out.append(["roll:cig_house", "Roll a %s by hand" % smokeways.brand_name()])
	if out.is_empty():
		out.append(["none", "No cigarettes"])
	return out


## Does what was chosen on the smoke wheel.
func smoke_do(what: String) -> void:
	if what.begins_with("light:"):
		_light_kind(what.substr(6))
		return
	if what.begins_with("roll:"):
		var k := what.substr(5)
		var leaf: String = "blend_leaf" if k == "cig_house" else str(CIGS.get(k, {}).get("leaf", ""))
		if leaf != "" and inv.count(leaf) >= 1 and inv.count("papers") >= 1:
			inv.take(leaf, 1)
			inv.take("papers", 1)
			if Net.dedicated or hud == null:
				rolled(k, 3)
			else:
				player.input_locked = true
				hud.root.add_child(WRollAct.new().setup(self, k))
		return
	match what:
		"ring":
			smokeways.ready_ring()
		"pass":
			smokeways.pass_on(smokeways.ring_round())
		"signal":
			if smoking_lit():
				smoking.put_out()
				player.set("on_break", false)
				shared("_w_signal", [Net.me(), player.global_position, cig_last])
				sfx("whoosh", -20, null, 0.7)
				hud.notify("You spend the rest of it on a tall column of smoke. Friends will see it a while.")
		"out":
			if smoking_lit():
				smokeways.holding.clear()
				smoking.put_out()
				player.set("on_break", false)
				hud.notify("You pinch it out.")
		"break":
			if smoking_lit():
				player.set("on_break", true)
				hud.notify("You sit and smoke a while. Move to get up.")
		"lean":
			var lf = _lit_friend_beside(3.5)
			var id := cig_pick()
			if lf != null and id != "" and inv.take(id, 1) >= 1:
				_light_cig(id)
				cig_last = id
				smoke_log("lit", id)
				player.calm_for(LEAN_CALM)
				shared("_w_lean", [Net.me(), int(lf.peer_id)])
				hud.notify("You lean in to %s for a light." % Net.name_of(int(lf.peer_id)))
		"share":
			var f = _friend_beside(3.5)
			if f != null:
				_share(f, cig_pick())
		"coat":
			var coat = _coat_listening(22.0)
			var id := cig_pick()
			if coat != null and id != "" and inv.take(id, 1) >= 1:
				shared("_rq_coat_smoke", [Net.me(), int(coat.net_id), smokeways.coat_given()])
				hud.notify("You hold out a cigarette.")
		"folk":
			var folk = _folk_beside(4.0)
			if folk != null:
				folk.offer_smoke()
		"none":
			hud.notify("You have no cigarettes.")


## A foe about within reach.
func _foe_near(reach: float) -> bool:
	for e in enemies:
		if is_instance_valid(e) and e.global_position.distance_to(player.global_position) < reach:
			return true
	return false


## The nearest townsman within reach, or null.
func _folk_beside(reach: float):
	var best = null
	var bd := reach
	for f in get_tree().get_nodes_in_group("townsfolk"):
		if is_instance_valid(f) and f.is_inside_tree():
			var d: float = f.global_position.distance_to(player.global_position)
			if d < bd:
				bd = d
				best = f
	return best


## The man in the coat near you, still only talking (not drawn, not going), or null.
func _coat_listening(reach: float):
	for e in foes.values():
		if is_instance_valid(e) and e.kind == "stranger" and e.is_alive() and int(e.get("_talk")) in [1, 2] \
				and e.global_position.distance_to(player.global_position) < reach:
			return e
	return null


## (host) Someone held a cigarette out to the man in the coat: he takes it and leaves them be.
func _rq_coat_smoke(by: int, id: int, count := 0) -> void:
	if not Net.authority():
		return
	var e = foes.get(id)
	if not is_instance_valid(e) or e.kind != "stranger" or not int(e.get("_talk")) in [1, 2]:
		return
	e._talk = 4
	e._going_t = 4.0
	if WSmokeWays.COAT_WORDS.has(count):
		e._stranger_says(WSmokeWays.COAT_WORDS[count])   # he keeps count, and at some counts says more
		return
	e._stranger_says(["Kind. I'll smoke it on my way. Sleep easy, walker.", "A fair answer. Another night, then.", "Hm. You learn the waste's manners. Go well."][randi() % 3])


func _light_cig(id := "cigarettes") -> void:
	_light_spec(smokeways.spec_of(id))


## Lights one of this make (a kind's spec), with this long left to burn (-1: a whole one).
func _light_spec(spec: Dictionary, left := -1.0) -> void:
	if smoking == null:
		smoking = WSmoke.new()
		player.cam.add_child(smoking)
		smoking.went_out.connect(func():
			player.set("on_break", false)
			shared("_w_cig", [Net.me(), false]))
		smoking.stubbed.connect(func(at: Vector3): smokeways.drop_stub(at, smoking.spec))
		smoking.drew.connect(smokeways.nic.on_draw)
	smoking.light(player, spec, left)
	smokeways.on_lit()
	shared("_w_cig", [Net.me(), true])
	sfx("whoosh", -26, null, 2.2)


## The way the wind blows toward, as a word: "to the east".
func _toward_word(ang: float) -> String:
	return "to the " + WPlaces.dir_word(Vector2.ZERO, Vector2(cos(ang), sin(ang)))


## Rolled by hand: two or three good beats make a fair one; fewer, a loose one that burns fast.
func rolled(k: String, hits: int) -> void:
	if is_instance_valid(player):
		player.input_locked = false
	var id := k if hits >= 2 else "loose:" + k
	give([[id, 1]])   # (a full pack leaves it on the ground)
	smoke_log("rolled")
	if hits >= 3:
		hud.notify("Neat and tight. It will burn even. A bench makes four from two.")
	elif hits == 2:
		hud.notify("A fair roll. It will do.")
	else:
		hud.notify("Loose. It will burn fast.")


## Someone sends up a smoke signal: a tall column over them, bent by the wind, on everyone's compass
## for a minute.
func _w_signal(by: int, at: Vector3, kind: String) -> void:
	if Net.dedicated:
		return
	var c: Color = SIGNAL_TINT.get(kind, Color(0.78, 0.77, 0.74, 0.5))
	# Tar-leaf's thick smoke stands twice as long
	var secs: float = SIGNAL_SECS * (2.0 if smokeways.has_trait(smokeways.spec_of(kind), "thick") else 1.0)
	if smokeways.has_trait(smokeways.spec_of(kind), "thick"):
		c = Color(0.14, 0.13, 0.12, 0.55)
	signals[by] = [at, c, Time.get_ticks_msec() + int(secs * 1000.0)]
	var col := landmark_column(c, 70.0, 0.6)
	add_child(col)
	var push := Vector2(WFire.gust.x, WFire.gust.z)
	col.global_position = at + Vector3(0, 35.0, 0)
	if push.length() > 0.01:
		# Leant with the wind from its foot, so friends read the wind off it too
		var axis := Vector3(-push.y, 0, push.x).normalized()
		var lean := clampf(push.length() * 0.45, 0.0, 0.4)
		col.global_basis = Basis(axis, -lean)
		col.global_position = at + col.global_basis.y * 35.0
	var m := col.material_override as ShaderMaterial
	var tw := col.create_tween()
	tw.tween_interval(secs - 8.0)
	tw.tween_method(func(a: float): m.set_shader_parameter("tint", Color(c.r, c.g, c.b, a)), minf(1.0, c.a * 2.4), 0.0, 8.0)
	tw.tween_callback(col.queue_free)
	if by != Net.me():
		hud.notify("%s sends up smoke. It is on your compass." % Net.name_of(by))


## The smoke signals still standing, for the compass and map.
func signals_now() -> Array:
	var out: Array = []
	var now := Time.get_ticks_msec()
	for by in signals.keys():
		if int(signals[by][2]) < now:
			signals.erase(by)
		else:
			out.append([signals[by][0], signals[by][1], by])
	return out


## Someone's cigarette is lit, or has gone out (for leaning in for a light).
func _w_cig(by: int, on: bool) -> void:
	if on:
		cig_lit[by] = true
	else:
		cig_lit.erase(by)


## The nearest friend standing (not downed) within reach, or null.
func _friend_beside(reach: float):
	var best = null
	var bd := reach
	for pid in avatars:
		var a = avatars[pid]
		if is_instance_valid(a) and a.visible and not a.downed:
			var d: float = a.global_position.distance_to(player.global_position)
			if d < bd:
				bd = d
				best = a
	return best


## The nearest friend beside you with a cigarette lit, or null.
func _lit_friend_beside(reach: float):
	var best = null
	var bd := reach
	for pid in avatars:
		var a = avatars[pid]
		if cig_lit.has(int(pid)) and is_instance_valid(a) and a.visible and not a.downed:
			var d: float = a.global_position.distance_to(player.global_position)
			if d < bd:
				bd = d
				best = a
	return best


## A friend gave someone a smoke: the one it was for lights it and steadies.
func _w_smoke_shared(by: int, to: int, id := "cigarettes", spec := {}) -> void:
	if to != Net.me() or Net.dedicated:
		return
	var sp: Dictionary = spec if spec.has("burn") else smokeways.spec_of(id if CIGS.has(id) else "cigarettes")
	player.calm_for(SHARE_CALM * (2.0 if smokeways.has_trait(sp, "kind") else 1.0))
	if not smoking_lit():
		_light_spec(sp)
	var lbl := str(sp.get("label", ""))
	if lbl != "" and not CIGS.has(id):
		hud.notify("%s gives you one of theirs: %s. Your hands steady." % [Net.name_of(by), lbl])
	else:
		hud.notify("%s gives you a smoke. Your hands steady." % Net.name_of(by))


## A friend leaned in to light theirs off yours: you both steady a little.
func _w_lean(by: int, to: int) -> void:
	if to != Net.me() or Net.dedicated:
		return
	player.calm_for(LEAN_CALM)
	hud.notify("%s leans in for a light." % Net.name_of(by))


## A pilgrim's blend has a brand name (see WSmokeWays): everyone learns it, and the host keeps it.
func _w_brand(_by: int, key: String, nm: String, leaves: Array) -> void:
	if leaves.size() == 2 and WSmokeWays.LEAVES.has(str(leaves[0])) and WSmokeWays.LEAVES.has(str(leaves[1])):
		smokeways.set_brand_entry(key, nm.substr(0, 24), [str(leaves[0]), str(leaves[1])])


## (host) Some of a brand was sold or given in a town.
func _rq_brand_sold(_by: int, key: String, town: String, n: int) -> void:
	if Net.authority() and WPlaces.SETTLEMENTS.has(town):
		smokeways.brand_sold(key, town, clampi(n, 1, 40))
		autosave_soon(10.0)


func _w_brand_towns(key: String, towns: Dictionary, newest: String) -> void:
	smokeways.brand_towns(key, towns, newest)


## A blend you took down from a curing rack: your house blend now.
func _w_blend_done(a: String, b: String) -> void:
	if WSmokeWays.LEAVES.has(a) and WSmokeWays.LEAVES.has(b):
		smokeways.blend_made(a, b)


func _w_stub(by: int, at: Vector3, label: String) -> void:
	smokeways.add_stub(by, at, label.substr(0, 40))


## A cigarette passed round: the next in the ring takes it.
func _w_pass(by: int, to: int, left: float, ring: Array, kind: Dictionary) -> void:
	smokeways.passed(by, to, clampf(left, 0.0, 400.0), ring, kind)


func _w_note_ring(ring: Array, text: String) -> void:
	if Net.me() in ring and not Net.dedicated:
		hud.notify(text)


## Every half second: smoking by a fire gives your breath back quicker, and with a friend smoking beside
## you there too, a little health; a smoke break ends when a foe comes near or the smoke goes out.
func _smoke_tick() -> void:
	if player == null:
		return
	var by_fire := smoking_lit() and near_fire(player.global_position, 6.0)
	var friends := 0
	if by_fire:
		for pid in cig_lit:
			var a = avatars.get(pid)
			if int(pid) != Net.me() and is_instance_valid(a) and a.global_position.distance_to(player.global_position) < 6.0:
				friends += 1
	player.set("fireside_k", 1.0 if by_fire else 0.0)
	if by_fire and friends > 0 and player.health < player.max_health and not player.get("downed"):
		player.health = minf(player.max_health, player.health + 0.5)
	if by_fire and not _fireside_said:
		hud.notify("A smoke by the fire with friends. You breathe easier." if friends > 0 else "A smoke by the fire. Your breath comes back quicker.")
	_fireside_said = by_fire
	smokeways.tick(0.5)
	if player.get("on_break") and (not smoking_lit() or _foe_near(25.0)):
		player.set("on_break", false)
		if _foe_near(25.0):
			hud.notify("Something moves out there. You get up.")


## Your own smoking, kept with your kit for the journal: how many lit, shared, given away, the kinds
## tried and the lighters found.
func smoke_log(what: String, id := "") -> void:
	smoke_stats[what] = int(smoke_stats.get(what, 0)) + 1
	if what in ["given", "shared"]:
		smoke_stats["gave_day"] = day   # (one of the Nine's signs: a smoke by the fire after giving)
	if what == "given" and is_instance_valid(player):
		smokeways.on_spread(id, 1, settlement_at(player.global_position, 10.0))
	if id != "":
		var kinds: Array = smoke_stats.get("kinds", [])
		if not id in kinds:
			kinds.append(id)
		smoke_stats["kinds"] = kinds


## The journal's line on smoking, or "" for one who never has.
# ------------------------------------------------------------------ surveys

## A far land's own places add up: find every one of a kind there and it is surveyed (coin, experience, a
## line in the journal); find all of a land's places and the whole land is (more, and a storied fitting).
## Kept by each pilgrim, as the places they have found are.
const SURVEY_PLURAL := {"barrow": "barrows", "hotspring": "hot springs", "longhouse": "sunk longhouses", "raventree": "raven trees",
	"vent": "steam vents", "archive": "sunk archives", "sign": "lit signs", "lenswork": "lens works", "sleepers": "sleepers' towers",
	"bunker": "bunkers", "opendome": "open domes", "trench": "battery trenches", "cistern": "dry cisterns", "lookout": "lookout rocks",
	"sundial": "sun-dial stones", "bonearch": "bone arches", "drywell": "dry wells", "kurgan": "kurgans", "singring": "singing stones",
	"lonetree": "lone trees", "ford": "fords", "bellpost": "bell posts", "pillbox": "pillboxes"}
const SURVEY_COIN := 4      ## coin for each place of the kind, when a kind is surveyed
const SURVEY_LAND_COIN := 60
var surveys := {}           ## "land:kind" (and "land", for the whole land) -> the day it was surveyed


## On the way to a whole survey, a far land's places add up in steps: a quarter, half and three quarters of them
## found. Each pays in the land's own stuff, and its towns think better of you (standing toward a bed, a gift,
## a warden's name), so a long walk through a far land is never long without something to show for it.
const LAND_STEPS := [[0.25, "a quarter known"], [0.5, "half known"], [0.75, "three quarters known"]]
const LAND_STEP_REP := 2


## The home lands' own stuff, paid at their steps (the Ash Plains have none of their own: lamp oil).
const HOME_STEP_STUFF := {"ash": "oil", "dunes": "red_iron", "forest": "heartwood", "salt": "salt_crystal", "marsh": "tar", "basalt": "obsidian"}
var _home_ruins := {}   ## home land -> its ruins (the waste's own, not the isles' or far lands'), worked out once


func _land_step_check(land: String) -> void:
	var mine: Array = ruins.filter(func(x): return str(x.get("far", "")) == land)
	var lname: String = WIsles.THEMES[land].name
	_step_check(land, mine, lname, str(FAR_FINDS.get(land, "scrap")))


## The same in the six lands of the waste: a quarter, half and three quarters of a land's ruins found.
func _home_step_check(land: String) -> void:
	if not HOME_STEP_STUFF.has(land):
		return
	if _home_ruins.is_empty():
		for x in ruins:
			if x.has("far") or x.has("isle"):
				continue
			var bn := land_at(x.pos)
			if HOME_STEP_STUFF.has(bn):
				if not _home_ruins.has(bn):
					_home_ruins[bn] = []
				_home_ruins[bn].append(x)
	var lname: String = str(WTerrain.BIOME_NAMES.get(land, land.capitalize()))
	_step_check("home:" + land, _home_ruins.get(land, []), lname, str(HOME_STEP_STUFF[land]))


func _step_check(key0: String, mine: Array, lname: String, stuff: String) -> void:
	if mine.size() < 4:
		return
	var found: int = mine.filter(func(x): return known_ruins.has(x.id)).size()
	for i in LAND_STEPS.size():
		var key := "%s@%d" % [key0, i + 1]
		if surveys.has(key) or found < ceili(float(LAND_STEPS[i][0]) * mine.size()):
			continue
		surveys[key] = day
		award("survey", 0.5 + 0.5 * i)
		var gifts: Array = [[stuff, 3 + i]]
		if i == 1:
			gifts.append(["fittings_fine", 1])
		elif i == 2:
			gifts.append(["fittings_rare", 1])
		give(gifts)
		hud.title_card(lname, "%s (%d of %d places)" % [str(LAND_STEPS[i][1]).capitalize(), found, mine.size()])
		sfx("jingle_find", -8)
		shared("_w_land_step", [key0])


## Everyone hears a land grow better known: its towns think better of the fellowship.
func _w_land_step(land: String) -> void:
	var towns: Array
	if land.begins_with("home:"):
		var bn := land.substr(5)
		towns = WPlaces.SETTLEMENTS.keys().filter(func(k): return not WPlaces.SETTLEMENTS[k].has("shore") and land_at(gpos(WPlaces.spos(k))) == bn)
	else:
		towns = WPlaces.SETTLEMENTS.keys().filter(func(k): return str(WPlaces.SETTLEMENTS[k].get("shore", "")) == land)
	for k in towns:
		var before := int(rep.get(k, 0))
		rep[k] = before + LAND_STEP_REP
		if visited.has(k):
			town_roads._honour_check(k, before)
	if not Net.dedicated and not towns.is_empty():
		hud.notify("Word of it reaches %s. Its folk think better of you." % " and ".join(towns.map(func(k): return WPlaces.SETTLEMENTS[k].name)))


func _survey_check(r: Dictionary) -> void:
	var land := str(r.get("far", ""))
	if FAR_KINDS.has(land):
		_land_step_check(land)
	elif not r.has("isle"):
		_home_step_check(land_at(r.pos))
	if not FAR_KINDS.has(land) or surveys.has("%s:%s" % [land, r.kind]) or r.has("rare"):
		if r.has("rare") and FAR_KINDS.has(land):
			_survey_land_check(land)
		return
	var same: Array = ruins.filter(func(x): return str(x.get("far", "")) == land and x.kind == r.kind)
	if not same.all(func(x): return known_ruins.has(x.id)):
		return
	var lname: String = WIsles.THEMES[land].name
	surveys["%s:%s" % [land, r.kind]] = day
	award("survey")
	give([["coin", SURVEY_COIN * same.size()]])
	hud.title_card("Surveyed", "Every %s of %s (%d)" % [SURVEY_PLURAL.get(r.kind, r.kind), lname.replace("The ", "the "), same.size()])
	sfx("jingle_find", -6)
	_survey_land_check(land)


## A whole far land found: every place of it, its rare places too.
func _survey_land_check(land: String) -> void:
	var lname: String = WIsles.THEMES[land].name
	var mine: Array = ruins.filter(func(x): return str(x.get("far", "")) == land)
	if not surveys.has(land) and mine.all(func(x): return known_ruins.has(x.id)):
		surveys[land] = day
		award("survey", 4.0)
		give([["coin", SURVEY_LAND_COIN], ["fittings_storied", 1]])
		hud.title_card("%s, surveyed" % lname, "Every place of the land found")
		hud.notify("You have found every place in %s. Its traders will speak of the one who mapped it." % lname)
	char_save_soon()


## For the journal: how far each far land you have set foot in has been surveyed, or "".
func survey_journal() -> String:
	var bits: Array = []
	for land in FAR_KINDS:
		var mine: Array = ruins.filter(func(x): return str(x.get("far", "")) == land)
		if mine.is_empty() or not mine.any(func(x): return known_ruins.has(x.id)):
			continue
		var kinds := {}
		for x in mine:
			if not x.has("rare"):
				kinds[x.kind] = true
		var done: int = kinds.keys().filter(func(k): return surveys.has("%s:%s" % [land, k])).size()
		var found: int = mine.filter(func(x): return known_ruins.has(x.id)).size()
		bits.append("%s %d/%d places, %d/%d kinds%s" % [WIsles.THEMES[land].name.replace("The ", ""), found, mine.size(), done, kinds.size(), " (surveyed)" if surveys.has(land) else ""])
	return "" if bits.is_empty() else "Surveys:  " + "    ".join(bits)


func smoke_journal() -> String:
	var sm: Dictionary = smoke_stats
	var lighters: Array = LIGHTERS.filter(func(l): return inv.count(l) > 0).map(func(l): return Items.iname(l))
	if sm.is_empty() and lighters.is_empty():
		return ""
	var kinds: Array = (sm.get("kinds", []) as Array).map(func(k): return Items.iname(k))
	var t := "Smokes lit %d, shared %d, given away %d." % [int(sm.get("lit", 0)), int(sm.get("shared", 0)), int(sm.get("given", 0))]
	if not kinds.is_empty():
		t += " Tried: %s." % ", ".join(kinds)
	if not lighters.is_empty():
		t += " Carrying: %s." % ", ".join(lighters)
	var leaves: Array = WSmokeWays.LEAVES.keys().filter(func(l): return (sm.get("kinds", []) as Array).has(WSmokeWays.LEAVES[l]))
	if not leaves.is_empty():
		t += " Leaves smoked: %d of %d." % [leaves.size(), WSmokeWays.LEAVES.size()]
	var habit_line: String = smokeways.nic.journal_line()
	if habit_line != "":
		t += " " + habit_line
	if (sm.get("blend", []) as Array).size() == 2:
		var bk: String = smokeways.my_key()
		var towns: int = (smokeways.brands.get(bk, {}).get("towns", {}) as Dictionary).size()
		t += " Your brand: %s%s." % [smokeways.brand_name(), (", sold in %d town%s" % [towns, "" if towns == 1 else "s"]) if towns > 0 else ""]
	if int(sm.get("perfect", 0)) > 0:
		t += " Perfect rings: %d." % int(sm.perfect)
	var nine: int = (sm.get("nine", {}) as Dictionary).size()
	if nine > 0:
		t += " Seen in the smoke: %d of the Nine." % nine
	if int(sm.get("coat", 0)) > 0:
		t += " Smokes given to the man in the coat: %d." % int(sm.coat)
	return t


## Eating fills the belly; the healer's things only close wounds.
## A quickslot's key (7, 8, 9, G): uses what is on it, as a right click in the pack would, or throws it. False
## when the slot is empty, so the key does what it did before (the milk, the claw, the censer, the chosen grenade).
func use_quick(q: int) -> bool:
	if inv == null or q < 0 or q >= Inventory.QUICK or inv.quick[q] == null or player == null or player.input_locked:
		return false
	var id: String = inv.quick[q].id
	inv.quick_first = q
	if ArmsDB.GRENADES.has(id):
		if player.weapon == null or player.weapon.in_town:
			hud.notify("Not inside the walls.")
		else:
			player.weapon.throw_kind(id)
	else:
		var kind: String = Items.info(id).kind
		if kind == "brew":
			alchemy.drink(id)
		elif kind == "smoke":
			smoke(id)
		else:
			eat(id)
	inv.quick_first = -1
	inv.changed.emit()
	if player.weapon:
		player.weapon._ui()
	return true


func eat(id: String) -> bool:
	var info: Dictionary = Items.info(id)
	var f := float(info.get("food", 0.0))
	var h := float(info.get("heal", 0.0))
	var meal: Dictionary = info.get("meal", {})
	if id == "bandage" and wounds.wants_bandage():
		hud.notify("Keep it for the wound. Hold [%s] to treat it." % WWounds.key())
		return false
	var as_meal := not meal.is_empty() and meal_room(id) >= 0
	if not meal.is_empty() and not as_meal and food >= 99.0:
		hud.notify("You are too full. Wait until a meal wears thin.")
		return false
	if not as_meal and f <= 0.0 and player.health >= player.max_health - 0.5:
		hud.notify("You are not hurt.")
		return false
	if not as_meal and f > 0.0 and food >= 99.0 and player.health >= player.max_health - 0.5:
		hud.notify("You are not hungry.")
		return false
	if inv.take(id, 1) < 1:
		return false
	if id == "elixir":
		_burn = 0.0
		_slow = 0.0
		hud.notify("Warmth runs through you. The burning and the tar are gone.")
	if as_meal:
		_take_meal(id, meal)
	elif not meal.is_empty():
		hud.notify("No room for another meal. It only fills you.")
	wounds.took(id)
	food = minf(100.0, food + f)
	player.health = clampf(player.health + h, 1.0, player.max_health)
	hud.set_health(player.health / player.max_health, true)
	sfx("drink", -6)
	if h < 0.0:
		hud.notify("Raw meat turns your stomach. Cook it first.")
	return true


# ------------------------------------------------------------------ lands that ask for gear

## Each land is harder than the one before, and has a hardship that only gear made from the land
## before it keeps out (Valheim's lands). The Ash Plains are where everyone starts.
const LAND_TIER := {"ash": 1, "dunes": 2, "forest": 2, "salt": 3, "marsh": 3, "basalt": 4}
const TIER_HP := [1.0, 1.5, 2.2, 3.0, 3.6]       ## a foe's health in a land of each danger (5: the Far Shores)
const TIER_HARM := [1.0, 1.3, 1.6, 1.9, 2.1]    ## and the harm it does
const TIER_XP := [1.0, 1.15, 1.3, 1.5, 1.8]     ## a kill there teaches more
## land: [ward carried against it, the hardship in a few words]
const LAND_WARD := {
	"dunes": ["veil", "The heat: your breath comes back slowly."],
	"forest": ["spore_mask", "The spores eat at your health."],
	"salt": ["goggles", "The glare burns you by day."],
	"marsh": ["tar_boots", "The tar holds your feet."],
	"basalt": ["ember_cloak", "The stone's heat burns you."],
	"frost": ["sheepskin", "The cold bites: it eats at your health."],
	"sun": ["water_gourd", "Thirst: by day your water runs out, and your health with it."],
	"steppe": ["bone_compass", "You are lost: the compass wanders, and the map cannot find you."],
}
## What each land yields besides the common stuff: [node kind, item, chance]
const LAND_STUFF := {
	"dunes": ["scrap", "red_iron", 0.4], "forest": ["tree", "heartwood", 0.35], "salt": ["salt", "salt_crystal", 0.35],
	"marsh": ["herb", "tar", 0.5], "basalt": ["rock", "obsidian", 0.35],
}
var _land_t := 0.0


func land_tier(bn: String) -> int:
	return int(LAND_TIER.get(bn, 1))


const GENTLE := 500.0   ## near where the cast-out wake, every land is gentle: no hardship, the weakest forms


## A great one of the waste (a vault's keeper, the Bell-Wound, the Lamp-Eater) is met by a whole
## fellowship, so it grows as a lord of a land does, not only as a common form.
func crowd_great(e) -> void:
	if e == null or not is_instance_valid(e):
		return
	var m := WCrowd.boss(self) / WCrowd.hp(self)
	e.hp *= m
	e.max_hp *= m


## How dangerous the waste is here: it grows with the distance from where you woke, a ring each
## 600 m, and the hard lands (salt, marsh, basalt) are a step worse once you are past the first ring.
func tier_at(p: Vector3) -> int:
	var d := Vector2(p.x, p.z).distance_to(WPlaces.start)
	if d < GENTLE * WPlaces.K:
		return 1
	var ring := 1 + int(d / (600.0 * WPlaces.K))
	# Danger 5 is set by place, never by distance: the Far Shores, once the sea has opened
	if turned() and d > WTerrain.N * WTerrain.CELL * 0.5 and land_at(p) in FAR_SHORE_LANDS:
		return 5
	return clampi(ring + (1 if land_tier(land_at(p)) >= 3 else 0), 1, 4)


const FAR_SHORE_LANDS := ["frost", "sun", "steppe"]
## The stuff each far land yields, gathered there or found in its ruins (see WArms.FAR_STUFF).
const FAR_FINDS := {"quiet": "lens_glass", "domes": "dome_steel", "frost": "ice_iron", "sun": "sunglass", "steppe": "steppe_horn"}

## The far land's own stuff at this spot, or "" in the waste and on the near isles.
func far_find(p: Vector3) -> String:
	if terrain == null:
		return ""
	var il := terrain.isle_at(p.x, p.z, 1.0)
	return str(FAR_FINDS.get(str(il.get("key", "")), "")) if not il.is_empty() else ""


## The same, for a far ruin's or an isle's crate by its id.
## The named find in a delve's chest (crate id), "" for any other: the nth delve of a land has the nth.
func delve_find(id: String) -> String:
	if not id.ends_with("_0"):
		return ""
	var rid := id.trim_suffix("_0")
	for r in ruins:
		if r.id != rid:
			continue
		var land := str(r.get("far", ""))
		if not FAR_DELVES.has(land) or r.kind != FAR_DELVES[land][0]:
			return ""
		var n := 0
		for x in ruins:
			if x.id == rid:
				break
			if str(x.get("far", "")) == land and x.kind == r.kind:
				n += 1
		var it := "find_%s_%d" % [r.kind, n]
		return it if Items.DB.has(it) else ""
	return ""


## Told to the one who opened a delve's chest: what it kept.
func _w_delve_find(item: String) -> void:
	if not Items.DB.has(item):
		return
	hud.title_card("A delve's find", Items.iname(item))
	sfx("jingle_find", -6)
	award("ruin", 2.0)


## A ruin's story as it is told when first come to: a far place's pointers filled in (see WPlaces.RUIN_STORIES):
## <near> the nearest other place of its land (a waste ruin: the nearest other waste ruin), <rare> its land's nearest
## rare place (or <near> where none stands).
func ruin_tale(r: Dictionary) -> String:
	var hint := WRares.home_hint(self, r)
	if hint != "":
		return hint   # a ruin near one of the Round's stations points the way to it
	var tale := WPlaces.ruin_story(str(r.id), str(r.kind))
	if not "<" in tale:
		return tale
	var land := str(r.get("far", ""))
	var here := Vector2(r.pos.x, r.pos.z)
	var near = null
	var rare = null
	for o in ruins:
		if o.id == r.id or str(o.get("far", "")) != land:
			continue
		if land == "" and not o.has("rare") and not str(o.kind) in OLD_RUIN_KINDS:
			continue   # a waste ruin points at the waste's other ruins (and the Round's stations)
		if land == "" and o.has("rare") and str(o.get("far", "")) != "":
			continue
		var d := here.distance_to(Vector2(o.pos.x, o.pos.z))
		if not o.has("rare") and (near == null or d < here.distance_to(Vector2(near.pos.x, near.pos.z))):
			near = o
		if o.has("rare") and (rare == null or d < here.distance_to(Vector2(rare.pos.x, rare.pos.z))):
			rare = o
	if rare == null:
		rare = near
	for pair in [["<near>", near], ["<rare>", rare]]:
		var o = pair[1]
		var words := "the next place along"
		if o != null:
			words = "%s, to the %s" % [o.name, WPlaces.dir_word(here, Vector2(o.pos.x, o.pos.z))]
		tale = tale.replace(str(pair[0]), words)
	return tale


## A rare place's rite (see WRares): what is to be laid down, at the spot it is done. Done once for the world;
## done, it shows on every machine.
func _rare_rite(r: Dictionary) -> void:
	var rd := WRares.of(str(r.id))
	if not rd.has("rite"):
		return
	var at := WRares.rite_pos(r)
	at.y = maxf(at.y, terrain.height_at(at.x, at.z))
	var body := StaticBody3D.new()
	body.collision_layer = 16
	var cs := CollisionShape3D.new()
	var sp := SphereShape3D.new()
	sp.radius = 1.4
	cs.shape = sp
	cs.position.y = 0.9
	body.add_child(cs)
	add_child(body)
	body.global_position = at
	personal_interactable(body, str(rd.rite.prompt), func(): rare_rite(str(r.id)), 0.6)
	_rare_done_show(r)


var _rite_shown := {}   ## the rare places whose rite is shown done here

## A rare place whose rite was done (in this world, by anyone) shows it, once.
func _rare_done_show(r: Dictionary) -> void:
	if flags.has("rite_" + str(r.id)) and not _rite_shown.has(r.id):
		_rite_shown[r.id] = true
		WRares.show_done(self, r)


func _rares_show() -> void:
	for r in ruins:
		if r.has("rare"):
			_rare_done_show(r)


func rare_rite(id: String) -> void:
	var rd := WRares.of(id)
	if rd.is_empty() or not rd.has("rite"):
		return
	var rt: Dictionary = rd.rite
	if flags.has("rite_" + id):
		hud.notify("That was done here already.")
		return
	if rt.get("day", false) is bool and rt.get("day", false) and (clock < 7.0 or clock > 18.0):
		hud.notify(str(rt.night))
		return
	if rt.get("night", false) is bool and rt.get("night", false) and not night:
		hud.notify(str(rt.day))   # a rite of the dark (the Sleepers' Oak)
		return
	if rt.has("item"):
		if inv.count(str(rt.item)) < int(rt.n):
			hud.notify("%s\nIt wants %d %s." % [str(rt.want), int(rt.n), Items.iname(str(rt.item))])
			return
		inv.take(str(rt.item), int(rt.n))
	shared("_rq_rite", [Net.me(), id])


## Host: a rite is done, once for the world. Whoever did it is given the place's find.
func _rq_rite(by: int, id: String) -> void:
	if not Net.authority() or flags.has("rite_" + id) or not WRares.RARES.has(id):
		return
	shared("_w_flag", ["rite_" + id])
	shared("_w_flag", ["rarefind_" + id])
	shared("_w_rite", [id, by])
	Net.call_peer(by, "_w_give", [[[str(WRares.RARES[id].find), 1]]])
	Net.call_peer(by, "_w_rare_find", [str(WRares.RARES[id].find)])


func _w_rite(id: String, by: int) -> void:
	flags["rite_" + id] = true
	for r in ruins:
		if r.id == id:
			_rare_done_show(r)
			if player and player.global_position.distance_to(r.pos) < 80.0 and not Net.dedicated:
				hud.notify(str(WRares.RARES[id].rite.done))


## Everyone near hears a rare place's guard wake.
func _w_rare_wake(id: String) -> void:
	if Net.dedicated or player == null or not WRares.RARES.has(id):
		return
	for r in ruins:
		if r.id == id and player.global_position.distance_to(r.pos) < 90.0:
			hud.notify(str(WRares.RARES[id].wake))


## Told to the one who opened a heap of the plate grind (WHeaps).
func _w_heap_found(key: String) -> void:
	if heaps:
		heaps.found(key)


## Told to the one who found a rare place's find.
## (0.52) Wendel's strongbox, opened by this pilgrim: their own engine block, once (wendel_got, kept with the pilgrim).
## A pilgrim who already has one, in the pack, made into an engine or fitted to their Lamp-Horse, takes none.
var wendel_got := false
func _w_shed_block() -> void:
	if wendel_got:
		return
	wendel_got = true
	if inv.count("wendel_block") > 0 or inv.count("horse_engine") > 0 or (horse != null and "engine" in horse.parts) \
			or (_horse_saved.get("parts", []) is Array and "engine" in _horse_saved.get("parts", [])):
		return
	_w_give([["wendel_block", 1]])
	hud.notify("Among Wendel's spares is a finned engine block bored like the first. It is yours.")


func _w_rare_find(item: String) -> void:
	if not Items.DB.has(item):
		return
	hud.title_card("A rare find", Items.iname(item))
	sfx("jingle_find", -6)
	award("ruin", 3.0)


## Told to the one who opened a grey ship's hold: the ship's keepsake, and the whole fleet once all are found.
func _w_fleet_find(item: String) -> void:
	if not Items.DB.has(item):
		return
	hud.title_card("The Drowned Fleet", Items.iname(item))
	sfx("jingle_find", -6)
	award("ruin", 2.0)
	if deep and deep.ships_found() >= WDeep.SHIPS.size():
		hud.notify("Every ship of the Drowned Fleet has given up its keepsake. They are still looking for the Still Star.")


## For the journal: the delves' named finds, found of all, and the Drowned Fleet's keepsakes.
func finds_journal() -> String:
	var all: Array = Items.DB.keys().filter(func(k): return str(k).begins_with("find_"))
	var got: int = flags.keys().filter(func(k): return str(k).begins_with("delvefind_")).size()
	var ships: int = deep.ships_found() if deep else 0
	var out: Array = []
	if got > 0:
		out.append("Delve finds:  %d of %d" % [got, all.size()])
	if ships > 0:
		out.append("Ships of the Drowned Fleet:  %d of %d" % [ships, WDeep.SHIPS.size()])
	var bowls := bowls_journal()
	if bowls != "":
		out.append(bowls)
	var at_sea: String = open_sea.journal() if open_sea else ""
	if at_sea != "":
		out.append(at_sea)
	return "    ".join(out)


static func far_find_id(id: String) -> String:
	for k in FAR_FINDS:
		if id.begins_with("fs_%s_" % k) or id.begins_with("isle_%s" % k):
			return FAR_FINDS[k]
	return ""

## How many dangers there are, as the pilgrim knows it: the fifth shows only after the turn.
func tiers_known() -> int:
	return 5 if turned() else 4


func gentle_at(p: Vector3) -> bool:
	if hall and hall.inside(p):
		return true
	return Vector2(p.x, p.z).distance_to(WPlaces.start) < GENTLE * WPlaces.K


func land_at(p: Vector3) -> String:
	if terrain and terrain.is_water(p.x, p.z, 0.8):
		return "sea"   # no land's hardship out on the water
	if terrain and maxf(absf(p.x), absf(p.z)) > WTerrain.N * WTerrain.CELL * 0.5:
		# A Far Shore is a land of its own, with its own hardship
		var il := terrain.isle_at(p.x, p.z, 1.2)
		if not il.is_empty() and WIsles.THEMES[il.key].has("land"):
			return str(WIsles.THEMES[il.key].land)
	return terrain.biome_name(p.x, p.z) if terrain else "ash"


## Whether this pilgrim carries the ward against a land's hardship (or the land has none).
func warded(bn: String) -> bool:
	if power_is("dry") and bn in ["sun", "dunes", "basalt"]:
		return true   # the Dry River's power: no heat touches you
	return not LAND_WARD.has(bn) or bn in WArms.worn(arms).wards or home_find_use(bn)


## The first far town or camp a pilgrim comes to has watched their fires across the sea: it knows the name already
## (WSkills.FAR_WELCOME renown, once for each pilgrim).
func far_welcome() -> void:
	var steps := skills.gain_renown(WSkills.FAR_WELCOME)
	skills.changed.emit()
	if hud and not Net.dedicated:
		hud.notify("They have watched your fires from here, across the sea, and they know your name already.%s" % (" Renown %d." % skills.renown if steps > 0 else ""))
	char_save_soon()


## A home land's rare find, carried, keeps out that land's hardship as its ward does (see WRares.HOME_WARDS).
func home_find_use(bn: String) -> bool:
	for it in WRares.HOME_WARDS:
		if str(WRares.HOME_WARDS[it]) == bn and inv and inv.count(it) > 0:
			return true
	return false


func land_warning(bn: String) -> String:
	if warded(bn):
		return ""
	return "\n%s Wear %s." % [LAND_WARD[bn][1], Items.info(LAND_WARD[bn][0]).name]


const CHAMPION_CHANCE := 1.0 / 15.0

## A foe is as strong as the land it rises in, not as the arms it will face: a better gun is felt.
func spawn_at(kind: String, p: Vector3) -> LesserSpeeb:
	# Whatever calls it up (a ruin's guard, a named one, a pack's fellows, a husk's halves, a brood, a saucer's
	# mites), nothing rises in a pilgrim's base: it rises past the edge and must walk in (0.50.1)
	p = out_of_base(p)
	p = off_pilgrims(p)
	var e := super(kind, p)
	if e and Game.wasteland and terrain:
		var tp := tier_at(p)
		# A great one is already made for its own land: it does not take the fifth danger again
		if LesserSpeeb.BOSSES.has(kind):
			tp = mini(tp, 4)
		var land: float = TIER_HP[tp - 1]
		var m: float = land * vow_mult(p, 1.3) * (WCrowd.hp_near(self, p) if e.boss == "" else 1.0)
		e.hp *= m
		e.max_hp *= m
		# Plate thickens with the land too, so piercing rounds and the Sledge stay worth carrying
		e.plate *= land
		# On the isles the armour is thicker: every fleshly foe there wears plate, once the fires have opened the
		# loads that answer it (a great one keeps its own)
		if e.boss == "" and isle_armed(p) and not kind in ISLE_NO_PLATE and not LesserSpeeb.MATTER_OF.get(kind, "") in ["ghost"]:
			e.plate = maxf(e.plate, minf(e.max_hp * ISLE_PLATE, ISLE_PLATE_MOST))   # (a plated form keeps its own, if thicker)
		# In the harder lands (every land past the first ring, after the turn), one in fifteen or so stands out
		if not _own_champion and tier_at(p) >= (2 if turned() else 3) and e.boss == "" and not kind in ["saucer", "unseen", "elite", "box_cat"] and randf() < CHAMPION_CHANCE * (2.0 if tier_at(p) >= 5 else 1.0):
			e.become_champion(LesserSpeeb.CHAMPION.keys()[randi() % LesserSpeeb.CHAMPION.size()])
	return e


## The hardship of the land underfoot, for one without its ward.
var lost := false   ## on the Pale Steppe without a compass: the map cannot find you, the compass wanders

func _land_tick(delta: float) -> void:
	var bn := land_at(player.global_position)
	lost = bn == "steppe" and not warded(bn)
	if warded(bn) or gentle_at(player.global_position) or settlement_at(player.global_position, 4.0) != "" or base_at(player.global_position, 0.0, true) >= 0 or not LAND_WARD.has(bn) or (bn in ["salt", "sun"] and night):
		lost = false   # a town or a home knows where it is
		if ui:
			# The weather may still ask something, out in the open
			var why := weather.hardship(player.global_position) if not gentle_at(player.global_position) and base_at(player.global_position, 0.0) < 0 and settlement_at(player.global_position, 0.0) == "" and not weather.sheltered else ""
			ui.set_hazard(why)
		return
	reach_stage("wards")
	if ui:
		ui.set_hazard("%s  Wear %s." % [LAND_WARD[bn][1], Items.info(LAND_WARD[bn][0]).name])
	match bn:
		"dunes":
			player.stamina_mult *= 0.5
		"forest", "salt", "basalt", "frost", "sun":
			if bn in ["salt", "sun"] and night:
				return
			_land_t -= delta
			if _land_t <= 0.0:
				_land_t = 5.0
				var loss := {"forest": 2.0, "salt": 2.5, "basalt": 4.0, "frost": 4.0, "sun": 3.0}[bn] as float
				if bn in ["sun", "basalt"]:
					loss *= 1.0 - 0.5 * power_k("dry")
				if bn == "frost" and (near_fire(player.global_position) or in_hot_spring(player.global_position)):
					return   # a fire keeps the cold off, and so does the hot water
				player.health = maxf(1.0, player.health - loss)
				hud.set_health(player.health / player.max_health, true)
				_regen_wait = maxf(_regen_wait, 4.0)


# ------------------------------------------------------------------ what foes leave on you

var _burn := 0.0
var _slow := 0.0


## Fire on you (it burns until it goes out) or tar on your legs (you are slow while it lasts).
func afflict(what: String, secs: float) -> void:
	match what:
		"burn":
			if alchemy.on("fireskin"):
				return
			if _burn <= 0.0:
				hud.notify("You are burning.")
			_burn = maxf(_burn, secs)
		"slow":
			if _slow <= 0.0:
				hud.notify("Tar clings to your legs.")
			_slow = maxf(_slow, secs)
		"freeze":
			if _freeze <= 0.0:
				hud.notify("The cold locks your legs.")
			_freeze = maxf(_freeze, secs)
		"held":
			# Gripped by a heavy one: the legs held, a moment
			_freeze = maxf(_freeze, secs)
			player.shake(0.3)
		"root":
			# A mire-grabber has your legs: you cannot walk until it lets go
			if _root <= 0.0:
				hud.notify("The mire has your legs!")
			_root = maxf(_root, secs)
			player.shake(0.25)
		"blind":
			if _blind <= 0.0:
				hud.notify("Ravens in your face!")
			_blind = maxf(_blind, secs)
		"rob":
			# A thief's grip: a quarter of the rounds for the gun in hand, gone with it
			var w = player.weapon
			if w == null or not Items.AMMO.has(w.gun()):
				return
			var id: String = Items.AMMO[w.gun()]
			var n := int(inv.count(id) * 0.25)
			if n <= 0:
				return
			inv.take(id, n)
			_robbed[id] = int(_robbed.get(id, 0)) + n
			hud.notify("It tore %d rounds from you. Slay it to get them back." % n)
		"unrob":
			if _robbed.is_empty():
				return
			var back := []
			for id in _robbed:
				back.append([id, int(_robbed[id])])
			_robbed = {}
			give(back)   # (what a full pack cannot hold is left on the ground, not lost)
			hud.notify("You take back what the thief stole.")


## A form's blow lands on this pilgrim, from the host or from a foe on another machine.
func _w_afflict(what: String, secs: float) -> void:
	afflict(what, secs)


## A bog-light pulls whoever looks at it toward itself, a while (FoeTraits "lure").
func lure(at: Vector3, secs: float) -> void:
	if _lure_t <= 0.0:
		hud.notify("The light draws you on. Look away from it!")
	_lure_at = at
	_lure_t = maxf(_lure_t, secs)


func _w_lure(at: Vector3, secs: float) -> void:
	lure(at, secs)


var _freeze := 0.0
var _root := 0.0
var _lure_t := 0.0
var _lure_at := Vector3.ZERO
var _blind := 0.0
var _robbed := {}   ## ammunition a thief has taken: id -> rounds
var _blind_rect: ColorRect


func _afflict_tick(delta: float) -> void:
	if _root > 0.0:
		_root -= delta
		player.walk_speed *= 0.05
		player.run_speed *= 0.05
	if _lure_t > 0.0:
		# A bog-light's pull: the feet walk toward it (not aboard a boat)
		_lure_t -= delta
		var to := _lure_at - player.global_position
		to.y = 0.0
		if to.length() > 2.0 and (player.get("vessel") == null or not is_instance_valid(player.vessel)):
			player.global_position += to.normalized() * 2.2 * delta
	if _freeze > 0.0:
		_freeze -= delta
		player.walk_speed *= 0.25
		player.run_speed *= 0.25
	if _blind > 0.0 or (_blind_rect and _blind_rect.visible):
		if _blind_rect == null:
			_blind_rect = ColorRect.new()
			_blind_rect.color = Color(0.03, 0.02, 0.04, 0.0)
			_blind_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_blind_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			hud.add_child(_blind_rect)
		_blind = maxf(0.0, _blind - delta)
		var a := clampf(_blind / 0.6, 0.0, 0.88)
		_blind_rect.color.a = a
		_blind_rect.visible = a > 0.01
	if _burn > 0.0:
		_burn -= delta
		player.health = maxf(1.0, player.health - 3.0 * delta)
		hud.set_health(player.health / player.max_health, true)
		_regen_wait = maxf(_regen_wait, 2.0)
	if _slow > 0.0:
		_slow -= delta
		player.walk_speed *= 0.6
		player.run_speed *= 0.6


# ------------------------------------------------------------------ meals and comfort

## Up to three meals at once, each adding health, breath or healing for a while (Valheim's food).
## The same meal again only freshens it once it wears thin; a fourth waits until one does.
const MEALS_MAX := 3
const THIN := 0.3            ## a meal this far gone can be eaten again or replaced
var meals := {}              ## item id -> [seconds left, seconds in all]
var rested := 0.0            ## seconds of rest bonus left: more experience, faster breath
var _meal_hp := 0.0


## Which meal slot this food may take: 0 a free one, 1 to freshen or replace a thin one, -1 none.
## A dish of another grade is the same meal (0.51): a Fine roast takes the place of a Plain one.
func meal_room(id: String) -> int:
	var same := _same_meal(id)
	if same != "":
		if WKitchen.grade_of(id) > WKitchen.grade_of(same):
			return 1   # a better cooking of it may always take its place
		return 1 if float(meals[same][0]) <= float(meals[same][1]) * THIN else -1
	if meals.size() < MEALS_MAX:
		return 0
	for k in meals:
		if float(meals[k][0]) <= float(meals[k][1]) * THIN:
			return 1
	return -1


## The meal now eaten that is this dish, of any grade, or "".
func _same_meal(id: String) -> String:
	var b := WKitchen.base_of(id)
	for k in meals:
		if WKitchen.base_of(str(k)) == b:
			return str(k)
	return ""


func _take_meal(id: String, meal: Dictionary) -> void:
	var same := _same_meal(id)
	if same != "" and same != id:
		meals.erase(same)
	if not meals.has(id) and meals.size() >= MEALS_MAX:
		# The thinnest meal makes way
		var worst := ""
		for k in meals:
			if worst == "" or float(meals[k][0]) < float(meals[worst][0]):
				worst = k
		meals.erase(worst)
	var secs := float(meal.get("mins", 15)) * 60.0
	meals[id] = [secs, secs]
	_meal_stats()
	player.stamina = minf(player.stamina_max, player.stamina + float(meal.get("stam", 0)))
	hud.notify("%s: %s for %d minutes." % [Items.info(id).get("name", id), meal_text(meal), int(meal.get("mins", 15))])


## What a meal gives, in a few plain words.
static func meal_text(meal: Dictionary) -> String:
	var bits := []
	if float(meal.get("hp", 0)) > 0.0:
		bits.append("+%d health" % int(meal.hp))
	if float(meal.get("stam", 0)) > 0.0:
		bits.append("+%d breath" % int(meal.stam))
	if float(meal.get("breath", 0)) > 0.0:
		bits.append("breath back faster")
	if float(meal.get("regen", 0)) > 0.0:
		bits.append("wounds close faster")
	return ", ".join(bits)


func meal_sum(key: String) -> float:
	var t := 0.0
	for k in meals:
		t += float(Items.info(k).get("meal", {}).get(key, 0.0))
	return t


func _meals_tick(delta: float) -> void:
	var gone := []
	for k in meals:
		meals[k][0] = float(meals[k][0]) - delta
		if float(meals[k][0]) <= 0.0:
			gone.append(k)
	for k in gone:
		meals.erase(k)
		hud.notify("Your %s has worn off." % String(Items.info(k).get("name", k)).to_lower())
	if not gone.is_empty():
		_meal_stats()
	var rg := meal_sum("regen")
	if rg > 0.0 and player.health < player.max_health and not downed:
		player.health = minf(player.max_health, player.health + rg * delta)
		hud.set_health(player.health / player.max_health, true)
	if rested > 0.0:
		rested = maxf(0.0, rested - delta)
		if rested <= 0.0:
			hud.notify("You are no longer rested.")
	if is_instance_valid(ui):
		ui.set_boons(meals, rested, scars.status_bits() + (["Ears dulled"] if WEars.mark(self) else []))
		ui.set_ears(str(arms.wear.get("ears", "")))


## Health and breath from the meals now eaten.
func _meal_stats() -> void:
	var hp := meal_sum("hp")
	if absf(hp - _meal_hp) > 0.01:
		_meal_hp = hp
		_apply_skills()
	player.stamina_max = (player.STAMINA_MAX + meal_sum("stam")) * wounds.stamina_mult()
	player.stamina = minf(player.stamina, player.stamina_max)


## How snug the place you sleep is, 1 to 8: a lit fire, a bed, a roof, walls, a light, furniture,
## walls of stone or iron, or a town's inn.
func comfort(at: Vector3) -> int:
	var c := 1
	if settlement_at(at) != "":
		for ib in town_build.inn_beds:
			if (ib as Vector3).distance_to(at) < 4.0:
				return 8
		if city_life and city_life.house_owned() and city_life.house_bed().distance_to(at) < 4.0:
			return 8   # the fellowship's own house in the city rests as the inn does
		if skills and skills.has_reward("hearth_right") and town_roads.far_town(settlement_at(at)):
			return 8   # hearth-right: every far town's hearth is an inn to you
		return 5
	var fire := false
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind in ["campfire", "cookpot", "stove"] and pc.pos.distance_to(at) < 10.0 and burning(pid):
			fire = true
	if builder.near_kind(at, "far_hearth", 10.0):
		c += 1   # a long-hearth: never out, and snugger by one more
		fire = true
	if fire:
		c += 1
	if builder.near_kind(at, "bedroll", 5.0):
		c += 1
	if builder.near_kind(at, "roof", 5.0):
		c += 1
	var walls := 0
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind in ["wall", "window", "doorway", "stonewall", "palisade", "barricade", "dome_barricade", "archway"] and pc.pos.distance_to(at) < 8.0:
			walls += 1
	if walls >= 3:
		c += 1
	if builder.near_kind(at, "lamp", 10.0) or builder.near_kind(at, "torch", 10.0):
		c += 1
	for k in ["table", "chair", "rug", "well"]:
		if builder.near_kind(at, k, 8.0):
			c += 1
			break
	for pid in pieces:
		if pieces[pid].kind in ["wall", "window", "doorway"] and int(pieces[pid].get("tier", 0)) > 0 and pieces[pid].pos.distance_to(at) < 8.0:
			c += 1
			break
	c += WBuildGrand.comfort_bonus(self, at)   # a handsome place or grander is snugger by one (0.53)
	return mini(c, 8)


## Waking from a sleep: the snugger the place, the longer you are rested.
func _wake_rested() -> void:
	var c := comfort(player.global_position)
	var mins := 5 + 5 * c + (10 if builder.near_kind(player.global_position, "featherbed", 3.0) else 0)   # feathers: a softer sleep
	mins += 20 if builder.near_kind(player.global_position, "pelt_bed", 3.0) else 0   # far pelts: softer still
	if skills.has_reward("hearth_right") and town_roads.far_town(settlement_at(player.global_position)):
		mins *= 2
	elif c >= 8 and town_people.night_in_inn:
		mins = int(mins * 1.5)   # a whole night in an inn's bed: the best rest there is (0.41)
	town_people.night_in_inn = false
	WEars.of(self).clear()   # a night of quiet mends the ears
	rested = mins * 60.0
	hud.notify("Rested (comfort %d of 8): more experience and breath for %d minutes." % [c, mins])


## The censer's smoke: forms in it are shown, choke and slow, and lurkers cannot stay under the sand.
func cense(at: Vector3, reach: float) -> void:
	super(at, reach)
	for e in enemies:
		if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(at) < reach:
			e.reveal(1.2, true)


# ------------------------------------------------------------------ beasts to hunt

var beasts := {}          ## id -> WBeast
var _beast_next := 1
var _beast_t := 3.0
var _beast_sync := 0.0


## The host keeps a few beasts grazing near each pilgrim, out in the open, and lets the far ones go.
func _beast_tick(delta: float) -> void:
	_beast_sync -= delta
	if Net.online and _beast_sync <= 0.0 and not beasts.is_empty():
		_beast_sync = 0.25
		var batch: Array = []
		for id in beasts:
			var b: WBeast = beasts[id]
			if is_instance_valid(b) and b.is_alive():
				batch.append([id, b.kind, b.global_position, b.rotation.y] + ([b._told] if not b._told.is_empty() else []))
		shared("_w_beasts", [batch])
	_beast_t -= delta
	if _beast_t > 0.0:
		return
	_beast_t = 4.0
	var tg := targets()
	for id in beasts.keys():
		var b = beasts[id]
		if not is_instance_valid(b):
			beasts.erase(id)
			continue
		if b.is_alive() and not tg.any(func(t): return t.global_position.distance_to(b.global_position) < 280.0):
			shared("_w_beast_gone", [id])
	for t in tg:
		var p: Vector3 = t.global_position
		var near := beasts.values().filter(func(b): return is_instance_valid(b) and b.is_alive() and b.global_position.distance_to(p) < 170.0).size()
		if near >= 5 or randf() > 0.45:
			continue
		var a := randf() * TAU
		var at := p + Vector3(cos(a), 0, sin(a)) * randf_range(70.0, 130.0)
		at.y = terrain.height_at(at.x, at.z)
		if at.y < WIsles.SEA_Y + 0.6:
			continue   # not in the sea; the isles have their own herds
		if safe_at(at) or settlement_at(at, 60.0) != "" or terrain.normal_at(at.x, at.z).y < 0.8:
			continue
		var land := beast_land(at)
		var kinds: Array = WBeast.KINDS.keys().filter(func(k): return land in WBeast.KINDS[k].lands)
		if kinds.is_empty():
			continue
		var k: String = kinds[randi() % kinds.size()]
		if WBeast.KINDS[k].has("bite") and randf() < 0.5:
			k = kinds[randi() % kinds.size()]   # the hunters are met less often than what they hunt
		if WBeast.KINDS[k].has("rare") and randf() > float(WBeast.KINDS[k].rare):
			k = kinds[randi() % kinds.size()]
			if WBeast.KINDS[k].has("rare"):
				continue
		var herd := 1 if k == "tusker" else (randi_range(1, 2) if k == "fowl" else randi_range(1, 3))
		if WBeast.KINDS[k].has("herd"):
			herd = randi_range(int(WBeast.KINDS[k].herd[0]), int(WBeast.KINDS[k].herd[1]))
		var dam: WBeast = null
		for i in herd + (1 if k == "goat" and goat_kid_due() else 0):
			var kk := k if i < herd else "kid"   # a goat herd may have a kid at its mother's side
			var q := at + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
			q.y = terrain.height_at(q.x, q.z) + 0.4
			var nb := _w_beast(_beast_next, kk, q)
			if kk == "kid":
				nb.mother = dam
			dam = nb
			if Net.online:
				shared("_w_beasts", [[[_beast_next, kk, q, 0.0]]])
			_beast_next += 1


## The ruins' small happenings (WRuinEvents): shown on every machine, taken up by one pilgrim, ended by the host.
func _w_ruin_event(id: String, kind: String, at: Vector3, tier: int, sd: int) -> void:
	if ruin_events:
		ruin_events.show(id, kind, at, tier, sd)


func _rq_ruin_event_use(by: int, id: String, sprung: bool) -> void:
	if Net.authority() and ruin_events:
		ruin_events.host_use(by, id, sprung)


func _w_ruin_event_end(id: String, won: bool) -> void:
	if ruin_events:
		ruin_events.end(id, won)


## Which land's beasts graze at a spot: a Far Shore's own on its shore, Quietglass's and the Domes' on those isles
## (WBeast.FAR_FAUNA), the waste's land elsewhere.
func beast_land(at: Vector3) -> String:
	var la := land_at(at)
	if la in FAR_SHORE_LANDS:
		return la
	if maxf(absf(at.x), absf(at.z)) > WTerrain.N * WTerrain.CELL * 0.5:
		var il := terrain.isle_at(at.x, at.z, 1.1)
		if not il.is_empty() and WBeast.FAR_FAUNA.has(str(il.key)):
			return str(il.key)
	return terrain.biome_name(at.x, at.z)


## Whether a goat herd met now has a kid with it: often in the Thaw, when the herds give birth; now and then after.
func goat_kid_due() -> bool:
	return randf() < (WBeast.KID_THAW if WWeather.season_of(day) == 0 else WBeast.KID_CHANCE)


## Catching a wild ash-fowl: come in low, with grain in your pack, and hold the key.
func catch_fowl(b: WBeast) -> void:
	if not is_instance_valid(b) or not b.is_alive():
		return
	if inv.count("grain") < 1:
		hud.notify("It eyes your empty hands. Bring grain.")
		return
	if player.crouch_k < 0.5:
		hud.notify("You stand too tall. It bolts. Come in low.")
		return
	if not inv.room_for("crate_hen", 1):
		hud.notify("No room in your pack for a bird.")
		return
	inv.take("grain", 1)
	shared("_rq_catch_fowl", [Net.me(), b.id])


func _rq_catch_fowl(by: int, id: int) -> void:
	if not Net.authority() or not beasts.has(id) or not is_instance_valid(beasts[id]) or beasts[id].kind != "fowl":
		return
	shared("_w_beast_gone", [id])
	Net.call_peer(by, "_w_give", [[["crate_rooster" if randf() < 0.3 else "crate_hen", 1]]])
	Net.call_peer(by, "_w_note", ["You have it. Into a crate it goes."])


func _w_beast(id: int, k: String, at: Vector3) -> WBeast:
	if beasts.has(id) and is_instance_valid(beasts[id]):
		return beasts[id]
	var t0 := Time.get_ticks_usec() if WPerf.on else 0
	var b := WBeast.new().setup(self, id, k)
	# Place before entering the tree: a moving body put in at the origin and then moved sweeps the whole way
	# in the physics engine, and its first move then tests ground cells along kilometres (36-530 ms hitches).
	b.position = at
	b.rotation.y = randf() * TAU
	add_child(b)
	if WPerf.on:
		WPerf.took("beast:" + k, t0)
	beasts[id] = b
	return b


func _w_beasts(batch: Array) -> void:
	if Net.authority():
		return
	for e in batch:
		var b := _w_beast(int(e[0]), str(e[1]), e[2])
		b.net_set(e[2], float(e[3]))
		if e.size() > 4 and e[4] is Array:
			b.net_told(e[4])


func _w_beast_gone(id: int) -> void:
	if beasts.has(id):
		if is_instance_valid(beasts[id]):
			beasts[id].queue_free()
		beasts.erase(id)


func _rq_beast_hit(id: int, amount: float, by: int, ways := PackedFloat32Array(), pierce := 1.0) -> void:
	if Net.authority() and beasts.has(id) and is_instance_valid(beasts[id]):
		beasts[id].take(amount, by, LesserSpeeb.ways_from(beasts[id], ways), clampf(pierce, 0.0, 3.0))


## The host has a beast fall: everyone sees it drop, and what can be taken from it lies by the body.
func beast_died(b: WBeast, by: int) -> void:
	var items: Array = []
	for d in b.spec.drops:
		var n := randi_range(int(d[1]), int(d[2]))
		if b.clean and str(d[0]) in ["raw_meat", "hide"]:
			n = int(d[2])   # a clean kill: all there is to have
		if b.body and b.body.tainted and str(d[0]) == "raw_meat":
			n = maxi(0, n - maxi(1, int(ceil(n * 0.5))))   # the gut was opened: half the meat is spoiled
		if n > 0:
			items.append([d[0], n])
	if b.kind == "tusker" and settlers and settlers.favour_open("hunter"):
		items.append(["tusk", 1])   # the hunter's favour (WQuests.FAVOURS)
	if LesserSpeeb.harm_head and LesserSpeeb.harm_kind in ["bullet", "shot"]:
		b.cns_drop = true
	shared("_w_beast_die", [b.id, b.global_position] + ([true] if b.cns_drop else []))
	_rq_satchel(by, b.global_position + Vector3(0, 0.3, 0), items, false)


func _w_beast_die(id: int, at: Vector3, limp := false) -> void:
	if not beasts.has(id) or not is_instance_valid(beasts[id]):
		return
	var b: WBeast = beasts[id]
	beasts.erase(id)
	b.global_position = at
	b.cns_drop = limp
	b.die()
	sfx("thud", -6, at)


# ------------------------------------------------------------------ fires that burn wood

## Whether a campfire, cooking station or torch still has wood burning in it.
func burning(pid: int) -> bool:
	var pc: Dictionary = pieces.get(pid, {})
	return not pc.is_empty() and world_hours() < float(pc.get("fuel", world_hours() + 1.0))


## Hours of wood left in a fire.
func fuel_left(pid: int) -> float:
	return maxf(0.0, float(pieces.get(pid, {}).get("fuel", 0.0)) - world_hours())


## Puts wood from the pack on a fire: as much as it will take, up to what is carried.
func add_wood(pid: int, n := -1) -> void:
	if not pieces.has(pid):
		return
	var room := int(floor((FUEL_MAX - fuel_left(pid)) / WOOD_HOURS))
	var want := room if n < 0 else mini(n, room)
	want = mini(want, inv.count("wood"))
	if room <= 0:
		hud.notify("It is full of wood. It will burn for %d days." % int(fuel_left(pid) / 24.0))
		return
	if want <= 0:
		hud.notify("You have no wood.")
		return
	inv.take("wood", want)
	sfx("carve", -8)
	shared("_rq_fuel", [pid, want])
	hud.notify("+%d wood. It will burn for %s." % [want, _days_text(fuel_left(pid) + want * WOOD_HOURS)])


func _days_text(hours: float) -> String:
	if hours >= 36.0:
		return "%d days" % int(round(hours / 24.0))
	return "%d hours" % int(ceil(hours))


# ------------------------------------------------------------------ a furnace at work
## Smelting takes time (0.43): makings go into a furnace, the charcoal burns, and what is made comes out one
## piece at a time, to be taken out when it is done. The work in hand is kept on the furnace itself (its crop:
## "recipe|times|per piece|hours a piece", sown: the world hour it was begun), so it goes on while the
## pilgrim is away or asleep, survives a save, and any friend at the furnace sees it and may take it out.

## The furnace recipe of this id.
static func smelt_recipe(rid: String) -> Dictionary:
	for r in Items.RECIPES:
		if r.get("furnace", false) and str(r.id) == rid:
			return r
	return {}


## The work in a furnace: {id, times, per, hours, start, paid}, or {} when it stands cold. paid is what one
## time's makings cost the one who lit it (their Thrift, their trade), in "k:n,k:n"; a job from before it was kept
## gives back the makings at the recipe's own measure.
func smelt_job(pid: int) -> Dictionary:
	var pc: Dictionary = pieces.get(pid, {})
	if pc.is_empty() or pc.kind != "furnace" or str(pc.get("crop", "")) == "":
		return {}
	var parts := str(pc.crop).split("|")
	if parts.size() < 4:
		return {}
	var paid := {}
	if parts.size() >= 5:
		for kv in parts[4].split(",", false):
			var two := kv.split(":")
			if two.size() == 2:
				paid[two[0]] = int(two[1])
	return {"id": parts[0], "times": int(parts[1]), "per": int(parts[2]), "hours": maxf(0.01, float(parts[3])), "start": float(pc.get("sown", 0.0)), "paid": paid}


## A furnace job's words, as kept on the furnace (see smelt_job).
static func _smelt_crop(rid: String, times: int, per: int, hours: float, paid: Dictionary) -> String:
	var bits: Array = []
	for k in paid:
		bits.append("%s:%d" % [k, int(paid[k])])
	return "%s|%d|%d|%s|%s" % [rid, times, per, str(hours), ",".join(bits)]


## How many of the job's pieces are done by now.
func smelt_done(pid: int) -> int:
	var j := smelt_job(pid)
	if j.is_empty():
		return 0
	return clampi(int(floor((world_hours() - float(j.start)) / float(j.hours))), 0, int(j.times))


## World hours until the whole job is done.
func smelt_left(pid: int) -> float:
	var j := smelt_job(pid)
	if j.is_empty():
		return 0.0
	return maxf(0.0, float(j.start) + float(j.times) * float(j.hours) - world_hours())


## The nearest furnace to a place, within reach (-1 if none).
func furnace_at(p: Vector3, reach := 6.5) -> int:
	var best := -1
	var bd := reach
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind == "furnace":
			var d := Vector2(pc.pos.x - p.x, pc.pos.z - p.z).length()
			if d < bd and absf(pc.pos.y - p.y) < 4.0:
				bd = d
				best = pid
	return best


## (host) Makings already paid go into a furnace; a furnace already at work gives them back. paid is what one
## time's makings cost the smelter, kept so that raking the fire out gives back what went in and no more.
func _rq_smelt(by: int, pid: int, rid: String, times: int, per: int, paid = null) -> void:
	if not Net.authority():
		return
	var r := smelt_recipe(rid)
	if r.is_empty() or times < 1:
		return
	times = mini(times, 999)
	per = clampi(per, 1, int(r.n) + 2)   # the recipe, a skill's one more and a smith's one more, never a sender's say
	var each := _smelt_paid(r, paid)
	if not pieces.has(pid) or pieces[pid].kind != "furnace" or not smelt_job(pid).is_empty():
		Net.call_peer(by, "_w_give", [_smelt_makings(r, times, each)])
		return
	shared("_w_smelt", [pid, _smelt_crop(rid, times, per, float(r.get("hours", 0.5)), each), world_hours()])


## What one time's makings cost, as the smelter says, held to the recipe's own goods and to no more than an
## untrained hand pays (WTrades.OPEN_MULT); the recipe's own measure when nothing is said.
static func _smelt_paid(r: Dictionary, paid) -> Dictionary:
	if not paid is Dictionary:
		return r.cost.duplicate()
	var out := {}
	for k in r.cost:
		out[k] = clampi(int((paid as Dictionary).get(k, 0)), 0, int(r.cost[k]) * WTrades.OPEN_MULT)
	return out


## The makings of a number of times, as [id, n]: what was paid for each time (else the recipe's measure).
func _smelt_makings(r: Dictionary, times: int, each := {}) -> Array:
	var out: Array = []
	var c: Dictionary = each if not each.is_empty() else r.cost
	for k in c:
		if int(c[k]) * times > 0:
			out.append([k, int(c[k]) * times])
	return out


## (host) What is done comes out to the one at the furnace; the rest goes on.
func _rq_smelt_take(by: int, pid: int) -> void:
	if not Net.authority():
		return
	var j := smelt_job(pid)
	var done := smelt_done(pid)
	if j.is_empty() or done < 1:
		return
	Net.call_peer(by, "_w_give", [[[str(j.id), done * int(j.per)]]])
	Net.call_peer(by, "_w_smelt_taken", [str(j.id), done * int(j.per)])
	if done >= int(j.times):
		shared("_w_smelt", [pid, "", 0.0])
	else:
		shared("_w_smelt", [pid, _smelt_crop(str(j.id), int(j.times) - done, int(j.per), float(j.hours), j.paid if not j.paid.is_empty() else smelt_recipe(str(j.id)).get("cost", {})), float(j.start) + done * float(j.hours)])


## (host) The fire is raked out: what is done comes out, and the makings of the rest are given back.
func _rq_smelt_stop(by: int, pid: int) -> void:
	if not Net.authority():
		return
	var j := smelt_job(pid)
	if j.is_empty():
		return
	var done := smelt_done(pid)
	var give: Array = []
	if done > 0:
		give.append([str(j.id), done * int(j.per)])
	give.append_array(_smelt_makings(smelt_recipe(str(j.id)), int(j.times) - done, j.paid))
	Net.call_peer(by, "_w_give", [give])
	shared("_w_smelt", [pid, "", 0.0])


func _w_smelt(pid: int, job: String, start: float) -> void:
	if not pieces.has(pid):
		return
	pieces[pid].crop = job
	pieces[pid].sown = start
	_furnace_look(pid)
	if is_instance_valid(ui):
		ui.furnace_changed(pid)
	autosave_soon(10.0)


## Taken out at a furnace: counted as made (the deeds and the journal), as at a bench.
func _w_smelt_taken(rid: String, n: int) -> void:
	for t in maxi(1, n / maxi(1, int(smelt_recipe(rid).get("n", 1)))):
		award("make")
	sfx("hit_metal", -10, null, 0.7)


## A furnace glows while it works, and stands dull when cold or done.
func _furnace_look(pid: int) -> void:
	var pc: Dictionary = pieces.get(pid, {})
	if pc.is_empty() or not pc.node is Node3D or not is_instance_valid(pc.node) or not pc.node.has_meta("glow"):
		return
	var working := not smelt_job(pid).is_empty() and smelt_left(pid) > 0.0
	(pc.node.get_meta("glow") as OmniLight3D).light_energy = 2.4 if working else 0.35


func _rq_fuel(pid: int, n: int) -> void:
	if not Net.authority() or not pieces.has(pid):
		return
	var start := maxf(world_hours(), float(pieces[pid].get("fuel", 0.0)))
	shared("_w_fuel", [pid, minf(start + n * WOOD_HOURS, world_hours() + FUEL_MAX)])


func _w_fuel(pid: int, until: float) -> void:
	if not pieces.has(pid):
		return
	pieces[pid].fuel = until
	_fire_look(pid)
	autosave_soon(10.0)


## A fire with no wood left goes dark.
func _fire_look(pid: int) -> void:
	var pc: Dictionary = pieces[pid]
	if not pc.node.has_meta("fire"):
		return
	var lit := burning(pid)
	for nd in pc.node.get_meta("fire"):
		if is_instance_valid(nd):
			nd.visible = lit


# ------------------------------------------------------------------ planters

func world_hours() -> float:
	return day * 24.0 + clock


## (host) The clock moved on by some hours (a sleep, a nap): past midnight, a new day. (To 0.52 a night slept
## before midnight set the clock back to dawn without a new day, so the world's hours ran backward: kits, crops and
## children never grew.)
func pass_hours(hours: float) -> void:
	clock += maxf(0.0, hours)
	while clock >= 24.0:
		clock -= 24.0
		day += 1


func crop_left(pid: int) -> float:
	var pc: Dictionary = pieces.get(pid, {})
	if pc.is_empty() or pc.get("crop", "") == "":
		return -1.0
	return maxf(0.0, float(Items.info(pc.crop).get("hours", SMOKE_HOURS)) - (world_hours() - float(pc.sown)))


func _rq_plant(by: int, pid: int, seed: String) -> void:
	if not Net.authority():
		return
	var rack: bool = pieces.has(pid) and pieces[pid].kind == "rack"
	var smoke: bool = pieces.has(pid) and pieces[pid].kind == "smokehouse"
	if smoke:
		if pieces[pid].crop != "" or not Items.info(seed).has("smokes"):
			Net.call_peer(by, "_w_give", [[[seed, RACK_N]]])
			return
		shared("_w_plant", [pid, seed, world_hours()])
		return
	if not pieces.has(pid) or not pieces[pid].kind in ["planter", "rack"] or pieces[pid].crop != "" or rack != Items.info(seed).has("cures"):
		if seed.begins_with("blend:"):
			var two := seed.substr(6).split("+")
			Net.call_peer(by, "_w_give", [[[two[0], RACK_N / 2], [two[1], RACK_N / 2]]])
			return
		Net.call_peer(by, "_w_give", [[[seed, RACK_N if Items.info(seed).has("cures") else 1]]])
		return
	shared("_w_plant", [pid, seed, world_hours()])


func _rq_harvest(by: int, pid: int) -> void:
	if not Net.authority() or not pieces.has(pid) or pieces[pid].crop == "" or crop_left(pid) > 0.0:
		return
	var info: Dictionary = Items.info(pieces[pid].crop)
	if pieces[pid].kind == "smokehouse":
		shared("_w_plant", [pid, "", 0.0])
		Net.call_peer(by, "_w_give", [[[str(info.get("smokes", "smoked_meat")), RACK_N]]])
		return
	if pieces[pid].kind == "rack":
		var hung: String = pieces[pid].crop
		shared("_w_plant", [pid, "", 0.0])
		Net.call_peer(by, "_w_give", [[[info.cures, RACK_N]]])
		if hung.begins_with("blend:"):
			var two := hung.substr(6).split("+")
			Net.call_peer(by, "_w_blend_done", [two[0], two[1]])
		return
	var n := randi_range(int(info["yield"][0]), int(info["yield"][1]))
	var give := [[info.grows, n]]
	if randf() < 0.5:
		give.append([pieces[pid].crop, 1])
	shared("_w_plant", [pid, "", 0.0])
	Net.call_peer(by, "_w_give", [give])
	quests.home_did("harvest", 1, str(info.grows))   # (the home tales: a crop taken in)


func _w_plant(pid: int, seed: String, sown: float) -> void:
	if not pieces.has(pid):
		return
	pieces[pid].crop = seed
	pieces[pid].sown = sown
	_crop_look(pid)
	if is_instance_valid(ui):
		ui.planter_changed(pid)
	autosave_soon(10.0)


## Meat hung in a smokehouse: red when fresh, dark brown as it smokes.
func _smoke_look(pid: int) -> void:
	var pc: Dictionary = pieces[pid]
	var crop: Node3D = pc.node.get_meta("crop")
	var want := -1.0 if pc.crop == "" else clampf(1.0 - crop_left(pid) / SMOKE_HOURS, 0.0, 1.0)
	if crop.has_meta("smoked") and absf(float(crop.get_meta("smoked")) - want) < 0.05:
		return
	crop.set_meta("smoked", want)
	for c in crop.get_children():
		c.queue_free()
	if want < 0.0:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.24, 0.22).lerp(Color(0.3, 0.16, 0.1), want)
	for i in RACK_N:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.22, 0.4 - want * 0.06, 0.12)
		mi.mesh = bm
		mi.material_override = mat
		mi.position = Vector3(-0.6 + i * 0.4, 1.72, 0.0)
		crop.add_child(mi)


## Leaves hung on a curing rack: green-brown when fresh, darker as they cure.
func _rack_look(pid: int) -> void:
	var pc: Dictionary = pieces[pid]
	var crop: Node3D = pc.node.get_meta("crop")
	var want := -1.0 if pc.crop == "" else clampf(1.0 - crop_left(pid) / float(Items.info(pc.crop).hours), 0.0, 1.0)
	if crop.has_meta("cured") and absf(float(crop.get_meta("cured")) - want) < 0.05:
		return
	crop.set_meta("cured", want)
	for c in crop.get_children():
		c.queue_free()
	if want < 0.0:
		return
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.5, 0.25).lerp(Color(0.36, 0.24, 0.12), want)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in RACK_N * 2:
		var leaf := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.22, 0.42 - want * 0.08)
		leaf.mesh = qm
		leaf.material_override = mat
		leaf.position = Vector3(-0.7 + (i % RACK_N) * 0.46, (1.1 if i < RACK_N else 1.65) - 0.22, 0.0)
		leaf.rotation.y = 0.3 * float(i % 3 - 1)
		crop.add_child(leaf)


## (host) Rain on a curing rack with no roof over it slows the curing: half the time it stood wet is
## added back.
var _rack_wet := {}
func _rack_rain(dt_hours: float) -> void:
	if not Net.authority() or weather == null:
		return
	var wet: bool = weather.kind == "rain" and float(weather.k) > 0.5
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind != "rack" or pc.crop == "" or crop_left(pid) <= 0.0:
			continue
		if wet and not weather._roofed(pc.pos + Vector3(0, 0.2, 0)):
			_rack_wet[pid] = float(_rack_wet.get(pid, 0.0)) + dt_hours * 0.5
			if _rack_wet[pid] >= 0.25:
				shared("_w_plant", [pid, pc.crop, float(pc.sown) + float(_rack_wet[pid])])
				_rack_wet[pid] = 0.0


# ------------------------------------------------------------------ chickens (see WFlock)

## A coop is guarded by a light burning near it (a torch, lamp or brazier) or walls close round it.
func coop_guarded(at: Vector3) -> bool:
	return builder.near_kind(at, "lamp", 10.0) or builder.near_kind(at, "torch", 8.0) or _walled(at)


func _walled(at: Vector3) -> bool:
	var walls := 0
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind in ["wall", "window", "doorway", "stonewall", "palisade"] and (pc.pos as Vector3).distance_to(at) < 7.0:
			walls += 1
	return walls >= 4


## (host) A raid on a camp: an unguarded coop near it may lose a bird or two. Never more than two.
func _raid_coops(camp: Vector3) -> void:
	if not Net.authority() or not flock or camp == Vector3.INF:
		return
	var left := 2
	for pid in pieces.keys():
		var pc: Dictionary = pieces[pid]
		if left <= 0 or pc.kind != "coop" or (pc.pos as Vector3).distance_to(camp) > 40.0 or coop_guarded(pc.pos):
			continue
		var n := flock.take(pid, mini(left, randi_range(0, 2)))
		left -= n
		if n > 0:
			shared("_w_note", ["The raiders took %d of your birds." % n if n > 1 else "The raiders took one of your birds."])


## (host) Now and then at dusk a scavenger comes for an unguarded coop and takes a bird.
var _dusk_day := -1
func _dusk_scavenger() -> void:
	if not Net.authority() or not flock or _dusk_day == day or clock < 19.0 or clock > 21.0:
		return
	_dusk_day = day
	for pid in pieces.keys():
		var pc: Dictionary = pieces[pid]
		if pc.kind != "coop" or pc.get("flock", {}).get("birds", []).is_empty() or coop_guarded(pc.pos) or randf() > 0.2:
			continue
		if flock.take(pid, 1) > 0:
			shared("_w_note", ["Something came out of the dusk and took a bird from your coop. A light by it keeps them off."])

var flock: WFlock


func _rq_coop(by: int, pid: int, act: String, arg) -> void:
	if flock:
		flock.rq(by, pid, act, arg)


func _w_flock(pid: int, f: Dictionary) -> void:
	if flock:
		flock.set_flock(pid, f)


## Draws the crop in a planter at its present growth.
const RACK_N := 4   ## leaves hung on a curing rack at once (and pieces of meat in a smokehouse)
const SMOKE_HOURS := 24.0   ## a day in the smokehouse

func _crop_look(pid: int) -> void:
	var pc: Dictionary = pieces[pid]
	if pc.kind in ["long_table", "oil_trench"] and pc.node.has_meta("crop"):
		(pc.node.get_meta("crop") as Node3D).visible = str(pc.crop) != "" and (pc.kind == "oil_trench" or table_laid(pid))
		return
	if pc.kind == "rack" and pc.node.has_meta("crop"):
		_rack_look(pid)
		return
	if pc.kind == "smokehouse" and pc.node.has_meta("crop"):
		_smoke_look(pid)
		return
	if pc.kind != "planter" or not pc.node.has_meta("crop"):
		return
	var crop: Node3D = pc.node.get_meta("crop")
	var want := 0.0 if pc.crop == "" else 1.0 - crop_left(pid) / float(Items.info(pc.crop).hours)
	if crop.has_meta("grown") and absf(float(crop.get_meta("grown")) - want) < 0.05:
		return
	crop.set_meta("grown", want)
	for c in crop.get_children():
		c.queue_free()
	if pc.crop == "":
		return
	var m: Material = _m.leaf if pc.crop in ["tuber_seed"] or str(pc.crop).ends_with("_leaf_seed") else _m.herb
	for i in 6:
		var x := -0.6 + (i % 3) * 0.6
		var z := -0.25 + (i / 3) * 0.5
		var h := 0.08 + want * 0.5
		var leaf := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.18 + want * 0.15, h, 0.18 + want * 0.15)
		leaf.mesh = bm
		leaf.material_override = m
		leaf.position = Vector3(x, h * 0.5, z)
		leaf.rotation.y = i * 0.7
		crop.add_child(leaf)
		if want >= 1.0:
			var bloom := MeshInstance3D.new()
			var sm := SphereMesh.new()
			sm.radius = 0.07
			sm.height = 0.14
			bloom.mesh = sm
			bloom.material_override = _m.bone if pc.crop == "herb_seed" else _m.wood
			bloom.position = Vector3(x, h + 0.04, z)
			crop.add_child(bloom)


## For the list of fellowships: how far this world has come.
func lobby_detail() -> String:
	return "Day %d  ·  %d of 9 fires lit" % [day, lit.size()]


# ------------------------------------------------------------------ beds and their owners

## The name a bed is kept for: the pilgrim's own name, the same from one night to the next.
func bed_name(peer := 0) -> String:
	if not Net.online:
		return Net.my_name()
	return Net.name_of(peer if peer != 0 else Net.me())


## The bed or bedroll at a place, or -1.
func bed_at(p) -> int:
	if not (p is Vector3):
		return -1
	for pid in pieces:
		if WBuilder.acts(pieces[pid].kind) == "bedroll" and (pieces[pid].pos as Vector3).distance_to(p) < 1.0:
			return pid
	return -1


func bed_owner(pid: int) -> String:
	return str(pieces.get(pid, {}).get("owner", ""))


## A bed this pilgrim may wake in: no one's, or their own.
func bed_mine_or_free(pid: int) -> bool:
	var o := bed_owner(pid)
	return o == "" or o == bed_name()


## Asked by a pilgrim: a bed is given to someone (by name), or freed (""). Only one whose bed it is,
## anyone while it is no one's, or the host, may give it.
func _rq_bed_owner(by: int, pid: int, to: String) -> void:
	if not Net.authority() or not pieces.has(pid) or WBuilder.acts(pieces[pid].kind) != "bedroll":
		return
	var o := bed_owner(pid)
	if o != "" and o != bed_name(by) and by != 1 and Net.online:
		return
	shared("_w_bed_owner", [pid, to.strip_edges().left(20), false])


func _w_bed_owner(pid: int, to: String, quiet := false) -> void:
	if not pieces.has(pid):
		return
	var was := bed_owner(pid)
	pieces[pid].owner = to
	_bed_label(pid)
	if quiet:
		return
	var p: Vector3 = pieces[pid].pos
	if to != "" and to == bed_name():
		bedroll = p
		hud.notify("This bed is yours now. You will wake here.")
	elif was == bed_name() and to != was:
		if bedroll is Vector3 and (bedroll as Vector3).distance_to(p) < 1.0:
			bedroll = null
		hud.notify("Your bed is %s now." % ("no one's" if to == "" else to + "'s"))
	if is_instance_valid(ui):
		ui.bed_changed(pid)
	autosave_soon(5.0)


## Whose bed it is, in the colour of the one who keeps it, over it.
func _bed_label(pid: int) -> void:
	var pc: Dictionary = pieces[pid]
	if not is_instance_valid(pc.get("node")):
		return
	var lab: Label3D = pc.node.get_meta("bed_label") if pc.node.has_meta("bed_label") else null
	if lab == null:
		lab = Label3D.new()
		lab.font_size = 30
		lab.pixel_size = 0.005
		lab.position = Vector3(0, 1.1, 0)
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.outline_size = 6
		lab.visibility_range_end = 10.0
		pc.node.add_child(lab)
		pc.node.set_meta("bed_label", lab)
	var o := str(pc.get("owner", ""))
	lab.text = "" if o == "" else "%s's bed" % o
	lab.modulate = Color(0.95, 0.88, 0.7)
	for id in Net.players:
		if Net.name_of(id) == o:
			lab.modulate = Net.color_of(id).lightened(0.3)


# ------------------------------------------------------------------ waystones

func _rq_portal_name(pid: int, name: String) -> void:
	if Net.authority() and pieces.has(pid) and (WBuilder.acts(pieces[pid].kind) in ["portal", "chest"] or (pieces[pid].kind == "campfire" and settlers.at_fire(pid).size() >= WSettlers.NAME_AT)):
		shared("_w_portal_name", [pid, name.strip_edges().left(24)])


func _w_portal_name(pid: int, name: String) -> void:
	if not pieces.has(pid) or not (WBuilder.acts(pieces[pid].kind) in ["portal", "chest"] or pieces[pid].kind == "campfire"):
		return
	pieces[pid].name = name
	if pieces[pid].kind == "campfire":
		# A settler town's name (0.50): over its fire, on the map and the compass
		_town_label(pid)
		if is_instance_valid(ui):
			ui.planter_changed(pid)
		if name != "" and ready_world and player and player.global_position.distance_to(pieces[pid].pos) < 200.0:
			hud.notify("This place is %s now." % name)
		autosave_soon(5.0)
		return
	if WBuilder.acts(pieces[pid].kind) == "chest":
		_chest_label(pid)
		if is_instance_valid(ui):
			ui.container_changed("p%d" % pid)
		autosave_soon(5.0)
		return
	for q in pieces:
		_portal_look(q)
	if is_instance_valid(ui):
		ui.planter_changed(pid)
	autosave_soon(5.0)


## The waystone that answers this one: another of the same name.
func portal_pair(pid: int) -> int:
	var pc: Dictionary = pieces.get(pid, {})
	if pc.is_empty() or str(pc.get("name", "")) == "":
		return -1
	for q in pieces:
		if q != pid and pieces[q].kind == "portal" and str(pieces[q].get("name", "")).to_lower() == str(pc.name).to_lower():
			return q
	return -1


## A named chest shows its name above it, so a base's stores can be told apart.
## A named fire's sign: the town's name, high over it, seen from a way off.
func _town_label(pid: int) -> void:
	var pc: Dictionary = pieces[pid]
	if not is_instance_valid(pc.node):
		return
	var lab: Label3D = pc.node.get_meta("label") if pc.node.has_meta("label") else null
	if lab == null:
		lab = Label3D.new()
		lab.font_size = 48
		lab.pixel_size = 0.008
		lab.position = Vector3(0, 3.2, 0)
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.modulate = Color(0.95, 0.85, 0.6)
		lab.outline_size = 8
		lab.visibility_range_end = 60.0
		pc.node.add_child(lab)
		pc.node.set_meta("label", lab)
	lab.text = str(pc.name)


## The named settler towns: [fire, its position, its name].
func towns_of_own() -> Array:
	var out: Array = []
	for pid in pieces:
		if pieces[pid].kind == "campfire" and str(pieces[pid].get("name", "")) != "":
			out.append([pid, pieces[pid].pos, str(pieces[pid].name)])
	return out


const BASE_MERGE := 60.0   ## campfires this near one another are one base on the map

## The fellowship's bases, for the map and the compass (0.51): each campfire, or a few close together, as one,
## named or not. Each is [position, name ("" for a camp not yet named), whether a fire there burns]. A named fire
## gives the base its name and its place on the map.
func bases_on_map() -> Array:
	var out: Array = []
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind != "campfire":
			continue
		var p: Vector3 = pc.pos
		var nm := str(pc.get("name", ""))
		var lit := burning(pid)
		var joined := false
		for b in out:
			if Vector2(b[0].x - p.x, b[0].z - p.z).length() < BASE_MERGE:
				if nm != "" and b[1] == "":
					b[0] = p
					b[1] = nm
				b[2] = b[2] or lit
				joined = true
				break
		if not joined:
			out.append([p, nm, lit])
	return out


func _chest_label(pid: int) -> void:
	var pc: Dictionary = pieces[pid]
	if not is_instance_valid(pc.node):
		return
	var lab: Label3D = pc.node.get_meta("label") if pc.node.has_meta("label") else null
	if lab == null:
		lab = Label3D.new()
		lab.font_size = 34
		lab.pixel_size = 0.005
		lab.position = Vector3(0, 1.25, 0)
		lab.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lab.modulate = Color(0.95, 0.88, 0.7)
		lab.outline_size = 6
		lab.visibility_range_end = 12.0
		pc.node.add_child(lab)
		pc.node.set_meta("label", lab)
	lab.text = str(pc.name)


## The waystone rules (gameplay bible): people travel fast, cargo goes by road and sea.
## Waystones wake with the fourth fire; one end must stand in a lit beacon's ground or a town; both on one
## land (the waste and each isle are lands of their own), save that a far isle links to the waste along a
## lit sea lane. A waystone whose anchor beacon goes dark dims and says why; it is never taken down.
const WAY_CARGO := ["vault_engines", "beacon_oil", "deep_oil", "fleet_log", "bell_ichor", "red_iron", "red_ore", "ice_ore", "salt_crystal", "obsidian"]

func waystone_land(p: Vector3) -> String:
	if terrain == null:
		return "waste"
	var il := terrain.isle_at(p.x, p.z, 1.2)
	return str(il.key) if not il.is_empty() else "waste"


## Whether a waystone stands where it may anchor a link: in a lit beacon's ground or a town.
func waystone_anchored(p: Vector3) -> bool:
	for i in lit:
		if Vector2(p.x, p.z).distance_to(WPlaces.bpos(i)) < WPlaces.BEACON_SAFE:
			return true
	return settlement_at(p, TOWN_SAFE) != ""


## Why two waystones of one name do not link, or "" if they do.
func waystone_why(a: int, b: int) -> String:
	if not pieces.has(a) or not pieces.has(b):
		return "?"
	if not has_verb(4):
		return "The waystones sleep until the fourth fire burns."
	var pa: Vector3 = pieces[a].pos
	var pb: Vector3 = pieces[b].pos
	if not waystone_anchored(pa) and not waystone_anchored(pb):
		for i in WPlaces.BEACONS.size():
			if not i in lit and (Vector2(pa.x, pa.z).distance_to(WPlaces.bpos(i)) < WPlaces.BEACON_SAFE or Vector2(pb.x, pb.z).distance_to(WPlaces.bpos(i)) < WPlaces.BEACON_SAFE):
				return "Dim: %s has gone dark. Light it again to wake this link." % WPlaces.BEACONS[i].name
		return "Dim: one of the pair must stand in a lit beacon's ground or a town."
	var la := waystone_land(pa)
	var lb := waystone_land(pb)
	if la == lb:
		return ""
	var far := lb if la == "waste" else (la if lb == "waste" else "")
	if far != "" and lights and lights.houses.any(func(h): return h.lane == far):
		return "" if lights.lane_lit(far) else "Dim: the waste links to that isle only when both lights on its sea lane burn."
	return "Dim: the two stand on different lands. Go by boat."


## Why this pilgrim may not step through now, or "".
func waystone_carry_why() -> String:
	if player.mount != null:
		return "Get down first: %s will not pass a waystone." % ("the Lamp-Horse" if player.mount is WHorse else "a cat")
	if ember_by == Net.me():
		return "An ember will not pass a waystone. Carry it by road."
	var heavy := heavy_cargo()
	if heavy != "":
		return "%s will not pass a waystone. Cargo goes by road and sea." % Items.iname(heavy)
	return ""


## Cargo in this pilgrim's pack, which goes only by road and sea (not through waystones, not in the Rag-Bag):
## beacon oil, ore, far materials, the keys. Its id, or "".
func heavy_cargo() -> String:
	for slot in inv.slots:
		if slot == null:
			continue
		var id := str(slot.id) if slot is Dictionary else str(slot[0])
		if id in WAY_CARGO or id in WArms.FAR_STUFF or id.begins_with("heart_") or id.begins_with("coal_"):
			return id
	return ""


func _portal_look(pid: int) -> void:
	var pc: Dictionary = pieces[pid]
	if pc.kind != "portal" or not pc.node.has_meta("veil"):
		return
	var pair := portal_pair(pid)
	var on := pair >= 0 and waystone_why(pid, pair) == ""
	(pc.node.get_meta("veil") as StandardMaterial3D).albedo_color.a = 0.45 if on else 0.0
	(pc.node.get_meta("light") as OmniLight3D).light_energy = 1.4 if on else 0.0
	(pc.node.get_meta("label") as Label3D).text = str(pc.name)


func step_through(pid: int) -> void:
	var to := portal_pair(pid)
	if to < 0:
		return
	var why := waystone_why(pid, to)
	if why == "":
		why = waystone_carry_why()
	if why != "":
		hud.notify(why)
		sfx("deny", -10)
		return
	var pc: Dictionary = pieces[to]
	var fwd := Vector3(sin(pc.yaw), 0, cos(pc.yaw))
	sfx("choir", -8)
	player.input_locked = true
	await hud.fade_to(1.0, 0.35)
	player.place(pc.pos + fwd * 2.2 + Vector3(0, 0.5, 0), pc.yaw + PI)
	quests.home_deed("travel")   # (the home tales: a waystone walked through)
	await get_tree().create_timer(0.3, false).timeout
	await hud.fade_to(0.0, 0.6)
	player.input_locked = false


# ------------------------------------------------------------------ sleeping through the night

var sleep_votes := {}       ## peer id -> true, kept by the host
var _my_vote := false
var _vote_spot := Vector3.ZERO


func vote_sleep(on: bool) -> void:
	_my_vote = on
	_vote_spot = player.global_position
	# Where one lies down: sheltered (a town, a lit beacon, a snug camp) sleeps sound; out in the open the
	# band of the town's reach says how likely the night is to be broken (0.41)
	shared("_rq_sleep", [Net.me(), on, -1 if sheltered_at(_vote_spot) else reach_band(_vote_spot)])


var _sleep_band := {}   ## peer id -> the reach band they lie down in, -1 when sheltered (the host's)

func _rq_sleep(by: int, on: bool, band := -1) -> void:
	if not Net.authority():
		return
	if on:
		sleep_votes[by] = true
		_sleep_band[by] = band
	else:
		sleep_votes.erase(by)
		_sleep_band.erase(by)
	var need: Array = Net.pilgrims() if Net.online else [Net.me()]
	var have := 0
	for id in need:
		if sleep_votes.has(id):
			have += 1
	# In a great fellowship one or two may be far off on their own: three in four lying down is enough
	var enough := need.size() if need.size() <= 4 else int(ceil(need.size() * 0.75))
	shared("_w_sleep_count", [have, enough])
	if have >= enough and need.size() > 0 and night:
		var worst := -1
		for id in sleep_votes:
			worst = maxi(worst, int(_sleep_band.get(id, -1)))
		sleep_votes.clear()
		_sleep_band.clear()
		if worst >= 0 and randf() < float(REACH_BROKEN[worst]) and clock_to_dawn() > 2.5:
			shared("_w_sleep_broken", [randf_range(1.5, minf(4.5, clock_to_dawn() - 1.0))])
		else:
			shared("_w_sleep_through", [])


## Hours of dark left before dawn.
func clock_to_dawn() -> float:
	return fposmod(weather.dawn() - clock, 24.0)


## A night slept out in the open, broken (0.41): some hours pass, then something finds the camp, and the
## night goes on. Rest comes back only part way; whoever lay sheltered is woken by the noise all the same.
func _w_sleep_broken(hours: float) -> void:
	_my_vote = false
	if is_instance_valid(ui):
		ui.close_all()
	player.input_locked = true
	await hud.fade_to(1.0, 1.5)
	if Net.authority():
		pass_hours(hours)
	rest = maxf(rest, minf(OPEN_REST, rest + hours * 12.0))
	food = maxf(0.0, food - 5.0)
	await get_tree().create_timer(1.0, false).timeout
	await hud.fade_to(0.0, 0.8)
	player.input_locked = false
	hud.notify("You wake to something moving in the dark. The night is not over.")
	sfx("shriek_%d" % (randi() % 4), -4, player.global_position + Vector3(randf_range(-30, 30), 0, randf_range(-30, 30)), 1.6)
	if Net.authority():
		_night_wave(1.3)


func _w_sleep_count(have: int, of: int) -> void:
	if is_instance_valid(ui):
		ui.sleep_count(have, of)


func _w_sleep_through() -> void:
	_my_vote = false
	if is_instance_valid(ui):
		ui.close_all()
	player.input_locked = true
	# (before the host moves the clock on: a joiner may hear of that at any time after)
	var mended := scars.bed_night(clock_to_dawn()) if in_a_bed(player.global_position) else ""
	await hud.fade_to(1.0, 1.5)
	if Net.authority():
		var to := fposmod(weather.dawn() - 0.02 - clock, 24.0)
		if to > 20.0:
			clock = weather.dawn() - 0.02   # (already at dawn's edge: a moment back, as ever, not a whole day on)
		else:
			pass_hours(to)
	# A whole night's sleep only where the night does not come; out in the open one sleeps light (0.41)
	var sound := sheltered_at(player.global_position)
	rest = 100.0 if sound else maxf(rest, OPEN_REST)
	food = maxf(0.0, food - 15.0)
	player.health = player.max_health
	wounds.slept()
	_wake_rested()
	if mended != "":
		hud.notify(mended)
	if not sound:
		hud.notify("You slept light, out here past the towns' reach. A roof and walls, or a town's bed, would rest you better.")
	hud.set_health(1.0, true)
	await get_tree().create_timer(1.5, false).timeout
	await hud.fade_to(0.0, 2.0)
	player.input_locked = false


## Whether one lying down here lies in a bed: one of the camp's own, of wood, feathers or pelts, or an inn's. A plain
## bedroll, a tent or the ground by a fire is none.
func in_a_bed(at: Vector3) -> bool:
	for k in ["bed", "featherbed", "pelt_bed"]:
		if builder.near_kind(at, k, 3.0):
			return true
	return town_people.night_in_inn and comfort(at) >= 8


## A short sleep by day: the body rests, the world does not wait.
func nap() -> void:
	player.input_locked = true
	await hud.fade_to(1.0, 1.0)
	rest = 100.0
	if not Net.online:
		pass_hours(2.0)
	await get_tree().create_timer(1.0, false).timeout
	await hud.fade_to(0.0, 1.5)
	player.input_locked = false
	_wake_rested()


## Forms that stray onto safe ground at night are taken by it, unless they came to raid.
func _keep_safe() -> void:
	for e in enemies:
		if not is_instance_valid(e) or not e.is_alive() or e.boss != "":
			continue
		var p: Vector3 = e.global_position
		# A raid is meant to come into a camp, but none of the night's raiders may stand within a town's watch:
		# there it has no one it may hunt, and it would stand there still until dawn ("raid" alone also marks
		# what a check or a story puts down on purpose)
		if (settlement_at(p, TOWN_SAFE - 6.0) != "" and (not e.has_meta("raid") or e.has_meta("night_raid"))) or (not e.has_meta("raid") and (snug_base_at(p, -4.0) >= 0 or beacon_ground(p) or watch_fire_at(p))):
			e.die(false)   # a bare fire's or a torch's ward keeps things from rising, not out (0.41)


## Closed in, for how a shot sounds: in the hall below the waste, or under a roof (a house, a ruin's vault).
func enclosed(at: Vector3) -> bool:
	if hall != null and hall.inside(at):
		return true
	return weather != null and weather.is_inside_tree() and weather._roofed(at)


## Within a settlement's watch no foe may harm anyone, nor hunt them from outside its walls; but not in the city's pit
## while a fight is on, nor out of doors in a town the night has come to (0.41).
func sheltered(p: Vector3) -> bool:
	# Every foe asks this of every pilgrim every step: worked out once a step for each place asked about
	# (and again whenever a fight starts or ends in a town, which can happen within the step)
	var f := Engine.get_physics_frames()
	var st: int = hash([towns.pit_on, towns.wall_at, night, nights]) if towns else int(night)
	if f != _shelter_step or st != _shelter_state:
		_shelter_step = f
		_shelter_state = st
		_shelter_memo.clear()
	if _shelter_memo.has(p):
		return _shelter_memo[p]
	var r: bool = settlement_at(p, TOWN_SAFE) != "" and not (towns and towns.fight_at(p))
	_shelter_memo[p] = r
	return r

var _shelter_step := -1
var _shelter_state := 0
var _shelter_memo: Dictionary = {}


## A settlement's watch about one standing in it, for a foe shut out of it: (centre x, its reach, centre z).
func shelter_ring(p: Vector3) -> Vector3:
	var k := settlement_at(p, TOWN_SAFE)
	if k == "":
		return Vector3.INF
	var c := WPlaces.spos(k)
	return Vector3(c.x, float(WPlaces.SETTLEMENTS[k].radius) + TOWN_SAFE, c.y)


## Whether a gun is carried on safe here: in a town, unless there is a fight on in it (0.41).
func on_safe(p: Vector3) -> bool:
	return settlement_at(p) != "" and not (towns and towns.fight_at(p, true))


func foe_harm() -> float:
	return NIGHT_HARM if night else 1.0


## Rarely, a camp is found in the night. The fellowship is told with a bell and a banner.
func _maybe_raid() -> void:
	if nights < 2:
		return
	var camps: Array = []
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind != "campfire" or raiding.has(pid) or settlement_at(pc.pos, TOWN_SAFE) != "":
			continue   # (a fire within a town's watch is the town's to keep)
		# The further from a town, the likelier the night finds a camp; a snug one half as often (0.41)
		var odds: float = float(REACH_RAID[reach_band(pc.pos)]) * (0.5 if snug_fire(pid) else 1.0)
		if randf() > odds:
			continue
		for t in targets():
			if t.global_position.distance_to(pc.pos) < 80.0:
				camps.append(pid)
				break
	if camps.is_empty():
		return
	var pid: int = camps[randi() % camps.size()]
	raiding[pid] = 90.0
	shared("_w_raid", [pieces[pid].pos])
	get_tree().create_timer(40.0, false).timeout.connect(func():
		if is_instance_valid(self):
			_raid_coops(pieces[pid].pos if pieces.has(pid) else Vector3.INF))
	var c: Vector3 = pieces[pid].pos
	var n := WCrowd.scale(self, 7 + mini(nights, 8))
	var roster: Array = forms_at(c)
	for k in n:
		get_tree().create_timer(randf_range(2.0, 20.0), false).timeout.connect(func():
			if is_instance_valid(self) and night:
				var e = _spawn_near(roster[randi() % roster.size()], c, rise_at("raid").x, rise_at("raid").y, true, true)
				if e:
					e.set_meta("raid", true)
					e.set_meta("night_raid", true))


## Whether this pilgrim carries the power with this key (see POWERS) now.
func power_is(k: String) -> bool:
	return power != "" and power_left > 0.0 and str(POWERS.get(power, {}).get("key", "")) == k


## Lays a trophy on a shrine: from now on the fellowship may take its power at any shrine.
func lay_trophy(t: String) -> void:
	if inv.take(t, 1) < 1:
		return
	shared("_w_flag", ["shrine_" + t])
	sfx("choir", -6)
	hud.notify("You lay %s on the shrine. Its power is yours to take up now." % Items.iname(t))


# ------------------------------------------------------------------ stages
## Each system is shown when its land first needs it, once in a world. What has been shown is kept in
## the world's flags, so one who joins late sees every system the world has reached, without the cards.
const STAGES := {
	"dread": ["Fear", "In the open dark your fear rises and the edges of sight darken. A fire, a town or a lit lantern eases it."],
	"wards": ["Hardships", "This land bites. Gear made from the land's own stuff wards it off. Towns and roofs are safe."],
	"trades": ["Trades", "Each player keeps one trade and makes something no one else can. Choose yours in the pack."],
	"standing": ["Road safety", "Every town knows how safe its roads are. Kill enemies near it and break nearby camps to make them safer. The map shows each as a ring."],
	"seasons": ["Seasons", "The seasons turn every five days. Each changes the night and the weather. You hear of it a day ahead."],
}


func staged(k: String) -> bool:
	return flags.has("stage_" + k)


## A system is needed here for the first time: everyone in the world is shown it.
func reach_stage(k: String) -> void:
	if not staged(k) and STAGES.has(k):
		shared("_w_stage", [k])


func _w_stage(k: String) -> void:
	if staged(k) or not STAGES.has(k):
		return
	flags["stage_" + k] = true
	if not Net.dedicated and hud:
		_stage_card(k)
	autosave_soon(3.0)


## A system's card waits while a screen is open (Trades came on the first word with Maud and covered what she
## said), and is told in the calm gold of a lesson, not the red of an alarm (the first-hour pass).
func _stage_card(k: String) -> void:
	var waited := 0.0
	while is_instance_valid(ui) and ui.get("_panel") != null and waited < 180.0:
		await get_tree().create_timer(0.5, false).timeout
		waited += 0.5
	if is_instance_valid(hud):
		hud.alert_banner(STAGES[k][0], STAGES[k][1], true)


## An older world has gone past some stages already: mark them, without the cards.
func _stages_catch_up() -> void:
	if nights > 0 or day > 1:
		flags["stage_dread"] = true
	if day >= WWeather.SEASON_DAYS:
		flags["stage_seasons"] = true
	for k in WPlaces.SETTLEMENTS:
		if visited.has(k):
			flags["stage_trades"] = true
		if town_roads.safety_of(k) < 25:
			flags["stage_standing"] = true


## After the page (WAfter): a pilgrim asks the host, and the host tells everyone what is settled.
func _rq_after(by: int, act: String, args: Array) -> void:
	if afterward and Net.authority():
		afterward.host_rq(by, act, args)


func _w_after(act: String, args: Array) -> void:
	if afterward:
		afterward.on_shared(act, args)


## The cartography table (WChart): a pilgrim brings their map to the host, the host inks in what is new and
## tells everyone, then answers the one at the table, who copies the chart onto their own map.
func _rq_chart(by: int, packed) -> void:
	if Net.authority():
		chart.host_ink(by, packed)


func _w_chart(packed, by_name: String) -> void:
	chart.on_inked(packed, str(by_name))


func _w_chart_read(added: int) -> void:
	chart.read(added)


## (Host, told to all) something the towns will talk of (WNews): a caravan left to its attackers.
func _w_news(kind: String, town: String) -> void:
	WNews.note(self, kind, town)


func _w_flag(f: String) -> void:
	if f.begins_with("bandend_") and not flags.has(f):
		WNews.note(self, f)   # the day a band's story ended, for the towns' talk of it (WBandTalk)
	flags[f] = true
	if f.begins_with("shrine_"):
		for sb in shrine_bowls:
			_shrine_bowl_show(sb)
	autosave_soon(3.0)


func take_power(t: String) -> void:
	if not flags.has("shrine_" + t):
		return
	power = t
	power_left = POWER_SECS
	_apply_skills()
	sfx("choir", -8)
	hud.title_card("", POWERS[t].name)
	hud.notify(POWERS[t].text)


func _power_tick(delta: float) -> void:
	if power_left <= 0.0:
		return
	power_left -= delta
	if power_left <= 0.0:
		power_left = 0.0
		hud.notify("The %s leaves you." % POWERS.get(power, {"name": "power"}).name)
		power = ""
		_apply_skills()


## Whether the night with this number (the first night is 1) brings the great raid.
static func great_night(n: int) -> bool:
	return n > 0 and n % GREAT_EVERY == 0


## How many nights until the great raid: 0 is tonight.
func nights_to_great() -> int:
	return (GREAT_EVERY - (nights + 1) % GREAT_EVERY) % GREAT_EVERY


## Said at dawn, and when a pilgrim wakes: the great raid is coming, and when.
func _great_warning() -> void:
	if flags.get("ending", "") in ["writer", "unlit"]:
		return   # the Mouth is closed, or has what it wanted: no great raid comes again
	match nights_to_great():
		0:
			hud.alert_banner("The seventh night", "The great raid comes at dusk. Hold your camp, or find a wall.")
		1:
			hud.notify("The great raid comes tomorrow night: %s. Mend your walls and lay in shells." % GREAT_HOSTS[great_host()].name.to_lower())
		2:
			hud.notify("Two nights to the great raid. Enemies are gathering.")


## The seventh night: three waves fall on every camp a pilgrim is keeping, or on the pilgrims themselves.
## Never on a town: one within a town's watch with no camp near draws the host nowhere (it had come down among
## the houses, where the watch's peace left it standing still with no one it might hunt). Each wave looks
## again, so one who walks out of the gates in the night is found.
func _great_raid() -> void:
	var spots := _great_spots()
	var host := great_host()
	great = {"spawned": 0, "spots": spots, "host": host}
	for c in spots:
		shared("_w_great", [c, host])
	if spots.is_empty():
		shared("_w_great", [Vector3.INF, host])
	var per := WCrowd.scale(self, 8 + mini(nights / 2, 8))
	# Each coming's moment and kind drawn from its own dice, the same odds as ever: for a bench run the same dice each
	# time (the raid bench's numbers swung with how many rushers one night happened to bring, 0.53)
	var dice := RandomNumberGenerator.new()
	if WPerf.on:
		dice.seed = hash("great raid") + nights
	else:
		dice.randomize()
	for wave in 3:
		get_tree().create_timer(wave * 100.0 + 1.0, false).timeout.connect(func():
			if not is_instance_valid(self) or not night:
				return
			var now := _great_spots()
			var told: Array = great.get("spots", [])
			for c in now:
				if not told.any(func(o): return o.distance_to(c) < 60.0):
					told.append(c)
					shared("_w_great", [c, host])
			great["spots"] = told
			for c in now:
				# Half of each wave is the night's own host, the rest the land's forms; the last wave brings its lead
				var roster: Array = forms_at(c)
				var band: Array = GREAT_HOSTS[host].band
				if wave == 2:
					for lead in GREAT_HOSTS[host].leads:
						var le = _spawn_near(lead, c, rise_at("raid").x, rise_at("raid").y, true, true)
						if le:
							le.set_meta("raid", true)
							le.set_meta("night_raid", true)
							le.set_meta("great", true)
							great.spawned = int(great.get("spawned", 0)) + 1
				for k in per + wave * 2:
					var roll := [dice.randf(), dice.randi(), dice.randf(), dice.randi()]
					get_tree().create_timer(dice.randf_range(0.0, 25.0), false).timeout.connect(func():
						if is_instance_valid(self) and night:
							var kind: String = "elite" if roll[0] < 0.06 + wave * 0.04 else (band[roll[1] % band.size()] if roll[2] < 0.5 else roster[roll[3] % roster.size()])
							var e = _spawn_near(kind, c, rise_at("raid").x, rise_at("raid").y, true, true)
							if e:
								e.set_meta("raid", true)
								e.set_meta("night_raid", true)
								e.set_meta("great", true)
								great.spawned = int(great.get("spawned", 0)) + 1))


## Where the great raid falls tonight, one place for each pilgrim (those close together share one).
func _great_spots() -> Array:
	var spots: Array = []
	for t in targets():
		var c := great_spot(t.global_position)
		if c == Vector3.INF:
			continue
		if not spots.any(func(o): return o.distance_to(c) < 60.0):
			spots.append(c)
	return spots


## Where the great raid falls for one standing here: the camp they keep near by (a lit campfire within 150 m,
## never one within a town's watch), else where they stand in the open; Vector3.INF within a town's watch
## with no camp near, for the town's walls keep the night out.
func great_spot(at: Vector3) -> Vector3:
	var best := -1
	var bd := 150.0
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind == "campfire" and pc.pos.distance_to(at) < bd and settlement_at(pc.pos, TOWN_SAFE) == "":
			bd = pc.pos.distance_to(at)
			best = pid
	if best >= 0:
		return pieces[best].pos
	if settlement_at(at, TOWN_SAFE) != "":
		return Vector3.INF
	return at


## The seventh night's host changes as the lands are lit: the dead come first, then the Unlit march
## to put the beacons out again, then (after the turn) the sea itself, and at last the old iron of the deep lands.
const GREAT_HOSTS := {
	"far": {"name": "The Far Host", "band": ["rime_walker", "canyon_strider", "grass_stalker", "dust_choir", "geyser_wight"], "leads": ["mound_guard", "sand_maw"],
		"text": "The Far Shores have crossed the sea: rime-walkers, striders and stalkers, and the mound-guards behind them."},
	"pilgrims": {"name": "The Hollow Pilgrimage", "band": ["hollow", "hollow", "vigil", "saltbone"], "leads": ["warden"],
		"text": "The dead walk on your camp, a Gravewarden behind them."},
	"unlit": {"name": "The Unlit War Band", "band": ["unlit_gun", "unlit_gun", "unlit_blade", "unlit_mark", "unlit_flame"], "leads": ["unlit_brute", "unlit_brute"],
		"text": "The Unlit march to put out what you have lit. Mind their marksmen, and their breakers."},
	"tide": {"name": "The Drowned Tide", "band": ["drowned", "drowned", "kelp_drowner", "nykur", "lurker"], "leads": ["draugr", "draugr", "tar_giant"],
		"text": "The sea comes up the shore after you: the drowned, the kelp-wound and the grey horses of the water."},
	"iron": {"name": "The Iron Host", "band": ["deacon", "drowned", "unlit_blade", "hollow"], "leads": ["knight", "colossus"],
		"text": "Old iron comes out of the deep lands: knights, and a colossus."},
}

## Which host comes on the seventh night, by how many beacons burn.
func great_host() -> String:
	if flags.has("second_vow") or lit.size() >= 8:
		return "far"   # eight fires, or the Second Vow: what lives beyond the sea comes for the camp
	if lit.size() >= 7:
		return "iron"
	if lit.size() >= 5:
		return "tide"   # the turn: once five burn, the seventh night comes up out of the sea
	if lit.size() >= 3:
		return "unlit"
	return "pilgrims"


func _w_great(at: Vector3, host := "pilgrims") -> void:
	sfx("bell", 0)
	for k in 3:
		get_tree().create_timer(0.8 * (k + 1), false).timeout.connect(func(): sfx("bell", -3, null, 0.75))
	var gh: Dictionary = GREAT_HOSTS.get(host, GREAT_HOSTS.pilgrims)
	if at == Vector3.INF:
		# Everyone is within a town's watch, with no camp near: the host walks the open waste instead
		hud.alert_banner(gh.name, "It walks the open waste tonight. The town's walls keep it out; step outside them, and it finds you.")
		return
	var d := int(player.global_position.distance_to(at))
	hud.alert_banner(gh.name, ("They are coming for your camp, %d m away. " % d if d > 40 else "Three waves. Hold until dawn. ") + gh.text)


## Dawn after the seventh night: if the raid was beaten back, the fellowship shares what it carried.
func _great_dawn() -> void:
	if great.is_empty():
		return
	var spawned := int(great.get("spawned", 0))
	var alive := 0
	for e in enemies:
		if is_instance_valid(e) and e.is_alive() and e.has_meta("great"):
			alive += 1
	great = {}
	if spawned < 4 or alive > spawned / 2:
		return
	var r := RandomNumberGenerator.new()
	r.randomize()
	var spoils: Array = Items.roll("vault", 3, r)
	spoils.append(["salt", 40 + nights * 4])
	if r.randf() < 0.5:
		spoils.append(["fittings_rare", 1])
	shared("_w_great_spoils", [spoils])


func _w_great_spoils(spoils: Array) -> void:
	hud.title_card("", "The raid is broken")
	hud.notify("The enemies leave what they carried. Everyone shares it.")
	give(spoils)
	award("beacon", 0.6)


var raid_at := Vector3.ZERO   ## the camp last raided, for its music (everyone)
var raid_t := 0.0             ## seconds its raid music may still play


func _w_raid(at: Vector3) -> void:
	raid_at = at
	raid_t = 150.0
	sfx("bell", 0)
	get_tree().create_timer(0.7, false).timeout.connect(func(): sfx("bell", -3, null, 0.8))
	var d := int(player.global_position.distance_to(at))
	hud.alert_banner("Your camp is under attack", "%d m away. Hold the fire until dawn." % d if d > 30 else "Hold the fire until dawn.")


var _vigil_side := 0.0   ## the bearing the next vigil wave comes from
var _vigil_waves := {}   ## host: vigil (beacon) -> waves sent so far (see WVigils)


## One of a vigil wave: far off (RISE) on the wave's side, never close to a keeper, and made to run in.
func _vigil_foe(kind: String, bowl: Vector3) -> void:
	for attempt in 8:
		var a := _vigil_side + randf_range(-0.45, 0.45)
		var c := bowl + Vector3(cos(a), 0, sin(a)) * randf_range(rise_at("vigil").x, rise_at("vigil").y)
		var close := false
		for t in targets():
			if t.global_position.distance_to(c) < 45.0:
				close = true
		if close:
			continue
		var e = _spawn_near(kind, c, 0.0, 6.0)
		if e:
			e.set_meta("raid", true)
			e.set_meta("rush", true)
		return


## A vigil wave is on its way: a horn from its side, so the keepers turn to meet it.
func _w_vigil_wave(from: Vector3) -> void:
	sfx("great_roar", 2, from, 0.8)
	if player and player.global_position.distance_to(from) < 220.0:
		player.shake(0.12)


func _vigil_tick(delta: float) -> void:
	for i in vigils.keys():
		var b: Dictionary = beacon_nodes[i]
		vigils[i] -= delta
		var near := false
		for t in targets():
			if t.global_position.distance_to(b.pos) < (80.0 if i == 8 else 50.0):   # (the ninth's fight is at the lip)
				near = true
		if i == 8 and finale.fell:
			near = true   # it fell to those who kept it, wherever they stood
		if not near:
			vigils[i] -= delta * 4.0   # with no keeper at the bowl it burns down fast
		_front_tick(i, delta)
		if i == 8:
			finale.host_tick(delta)   # the thing below comes up (WMouth)
			if not vigils.has(i):
				continue   # it put the flame out
		b.flame.scale = Vector3.ONE * clampf(1.0 - vigils[i] / 150.0, 0.3, 1.0)
		_vigil_t -= delta
		# The first vigil is most pilgrims' first fight: smaller waves and fewer at once
		var at_once := WCrowd.scale_near(self, b.pos, WVigils.at_once(i), 90.0)   # met by those keeping it, not the whole fellowship
		if _vigil_t <= 0.0 and alive_count() < at_once:
			_vigil_t = 7.0 if i < 8 else 5.0
			# Each wave comes out of the dark from one side, well off, and runs at the keepers: seen coming,
			# and met head on, not risen all around them. The side turns from wave to wave.
			_vigil_side = wrapf(_vigil_side + randf_range(1.2, 2.6) * (1 if randf() < 0.5 else -1), 0.0, TAU)
			var n := mini(WCrowd.scale_near(self, b.pos, WVigils.wave_size(i, nights), 90.0), at_once - alive_count())
			# Drawn from the land the bowl stands in, at its danger (the first gentle); a fouled bowl's drowned
			var wn := int(_vigil_waves.get(i, 0))
			_vigil_waves[i] = wn + 1
			if WVigils.fouled_wave(self, i, wn) and wn < WVigils.FOULED_EVERY:
				shared("_w_note", ["The drowned climb up out of the dark, wet from the deep. The Mouth has breathed on this bowl."])
			for k in WVigils.wave(self, i, n, wn):
				_vigil_foe(k, b.pos)
			if WVigils.lion(self, i, wn):
				_vigil_foe("elite", b.pos)
			if n > 0:
				shared("_w_vigil_wave", [b.pos + Vector3(cos(_vigil_side), 0, sin(_vigil_side)) * rise_at("vigil").x])
		if i == 8 and not finale.holds():
			vigils[i] = minf(vigils[i], 0.0)   # the Voice Below has fallen: the ninth flame holds now
		if vigils[i] <= 0.0:
			if near and not _front_held(i):
				vigils[i] = 0.0   # the bowl holds, and waits for the camp
				continue
			if near and i == 8 and finale.holds():
				vigils[i] = 0.0   # the ninth holds only once the thing below has fallen
				continue
			# Credit: everyone near the bowl as it catches, and everyone who fought at its front
			var who := {}
			for t in targets():
				if t.global_position.distance_to(b.pos) < BEACON_THERE:
					who[pid_of(t)] = true
			if fronts.has(i):
				who.merge(fronts[i].fought)
				fronts.erase(i)
			var paid: Dictionary = vigil_paid.get(i, {})
			vigil_paid.erase(i)
			if not near and not paid.is_empty():
				Net.call_peer(int(paid.by), "_w_give", [paid.items])   # nothing on the road is lost for good
			if near and not paid.is_empty():
				for it in paid.items:
					if HOME_TOKENS.has(it[0]):
						shared("_w_flag", ["token_" + str(HOME_TOKENS[it[0]])])   # that great one's fire is in a bowl now
			shared("_w_vigil_end", [i, near, who.keys()])


# ------------------------------------------------------------------ ruins

func _build_ruin(r: Dictionary) -> void:
	var c: Vector3 = r.pos
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(r.id)
	var n := Node3D.new()
	n.position = c
	n.rotation.y = rr.randf() * TAU
	add_child(n)
	if r.kind == "ford":
		n.rotation.y = _ford_yaw(c)   # its stones run out across the water
	var rd := RandomNumberGenerator.new()
	rd.seed = hash(r.id) + 5
	WDress.ruin(self, r.kind, n, rd, land_at(c), ruin_look(r))
	r["yaw"] = n.rotation.y
	if r.kind == "hotspring":
		hot_springs.append(c)
	elif r.kind == "singring":
		# The stones hum at night, and a pale light stands among them
		var hum := AudioStreamPlayer3D.new()
		var st = load("res://assets/audio/drone.ogg").duplicate()
		st.loop = true
		hum.stream = st
		hum.unit_size = 5.0
		hum.max_distance = 45.0
		hum.volume_db = -12.0
		hum.pitch_scale = 0.8 + float(absi(hash(r.id)) % 5) * 0.04
		n.add_child(hum)
		hum.position = Vector3(0, 1.5, 0)
		var gl := OmniLight3D.new()
		gl.light_color = Color(0.7, 0.8, 1.0)
		gl.light_energy = 0.0
		gl.omni_range = 9.0
		n.add_child(gl)
		gl.position = Vector3(0, 2.0, 0)
		sing_rings.append([c, hum, gl])
	elif r.kind == "bellpost":
		bell_posts.append([c + Vector3(0, 4.0, 0), 0.0])
	# What may be searched: the far lands' chests roll their own land's table
	var kind: Dictionary = WPlaces.RUIN_KINDS[r.kind]
	var table: String = kind.loot
	if r.has("far") and Items.LOOT.has("far_" + str(r.far)):
		table = "far_" + str(r.far)
	if r.has("rare"):
		_rare_rite(r)
	for k in int(kind.crates):
		var ca := rr.randf() * TAU
		var off := Vector3(cos(ca), 0, sin(ca)) * rr.randf_range(4.2, 5.8)
		if r.kind == "vault":
			off = Vector3((k - 1) * 2.0, 0, 3.5)
		elif DELVE_KEEPERS.has(r.kind):
			off = Vector3(0, 0, -11.2)   # at the far end of the passage, in the room
		elif r.kind == "hotspring":
			off = Vector3(4.6, 0, 1.2)
		elif r.kind == "kurgan":
			off = Vector3(0, 0, -10.6)   # in the timber room under the middle of the mound
		elif r.kind == "singring":
			off = Vector3(1.8, 0, 1.2)
		elif r.kind == "ford":
			off = Vector3(2.4, 0, 3.4)   # up the bank, away from the water
		elif r.kind == "cistern":
			off = Vector3(0, 0, -5.9)   # in the sealed store at the back, at the bottom
		elif r.kind == "lookout":
			off = Vector3(1.2, 0, -1.4)   # up top, under the shade
		elif r.kind == "keep":
			off = Vector3(1.4, 0, -2.2)   # in the yard, by the keepers' bench
		elif WRares.CHEST.has(r.kind):
			off = WRares.CHEST[r.kind]
		var p := n.to_global(off)
		p.y = terrain.height_at(p.x, p.z)
		if r.kind == "cistern":
			p.y = maxf(p.y, float(n.get_meta("floor_y", p.y)))
			r["top_y"] = float(n.get_meta("top_y", p.y + 4.0))   # the store's roof: the chest is always under it
		elif r.kind == "lookout":
			p.y = float(n.get_meta("top_y", p.y))
		_crate("%s_%d" % [r.id, k], p, table, rr.randf() * TAU, r.kind == "vault" and k == 1)




var _cut_wood: StandardMaterial3D

func _cut_wood_mat() -> StandardMaterial3D:
	if _cut_wood == null:
		_cut_wood = StandardMaterial3D.new()
		_cut_wood.albedo_color = Color(0.85, 0.5, 0.22, 0.32)
		_cut_wood.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_cut_wood.roughness = 0.9
	return _cut_wood


func _add_scan(parent: Node3D, key: String, size: float, at := Vector3.ZERO, turn := 0.0, reach := 420.0) -> Node3D:
	var inst := WProps.node(key)   # the land's shapes, drawn in code (WProps)
	inst.scale = Vector3.ONE * size
	inst.rotation.y = turn
	parent.add_child(inst)
	inst.position = at
	for g in inst.find_children("*", "GeometryInstance3D", true, false):
		g.visibility_range_end = reach
		g.visibility_range_end_margin = 20.0
	return inst


func _add(parent: Node3D, mi: Node3D, local: Vector3) -> Node3D:
	if mi.get_parent():
		mi.reparent(parent, false)
	else:
		parent.add_child(mi)
	mi.position = local
	return mi


func _bones(parent: Node3D, at: Vector3, rr: RandomNumberGenerator) -> void:
	for k in 5:
		var b := box(Vector3.ZERO, Vector3(0.08, 0.08, rr.randf_range(0.3, 0.6)), _m.bone, false)
		_add(parent, b, at + Vector3(rr.randf_range(-0.5, 0.5), 0.05, rr.randf_range(-0.5, 0.5)))
		b.rotation.y = rr.randf() * TAU
	_add(parent, sphere(Vector3.ZERO, 0.13, _m.bone), at + Vector3(0.3, 0.12, 0.2))


func _crate(id: String, p: Vector3, table: String, yaw: float, sealed := false) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	add_child(n)
	var body := StaticBody3D.new()
	body.collision_layer = 1 | 16
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.1, 0.8, 0.8)
	cs.shape = bs
	cs.position.y = 0.4
	body.add_child(cs)
	n.add_child(body)
	WDress.crate(n, sealed)
	var lid := box(Vector3.ZERO, Vector3(0.95, 0.06, 1.0) if not sealed else Vector3(0.7, 0.05, 0.7), _m.darkwood if not sealed else _m.rust, false)
	_add(n, lid, Vector3(0, 0.63 if not sealed else 0.74, 0))
	crates[id] = {"pos": p, "table": table, "lid": lid, "body": body, "sealed": sealed, "day": -99}
	var prompt := "Force the iron chest (Pry Bar)" if sealed else "Search"
	personal_interactable(body, prompt, func(): _search(id), 0.6)


## What a quest seeks, set on its crate so it is seen from a way off: the thing's own model (or a
## satchel), turning slowly in a pale light. Taken away when the quest moves on.
func crate_mark(id: String, item: String) -> void:
	if not crates.has(id) or crates[id].has("mark"):
		return
	var c: Dictionary = crates[id]
	var holder := Node3D.new()
	add_child(holder)
	holder.position = c.pos + Vector3(0, 1.05, 0)
	var m: Array = Items.MODELS.get(item, ["food", "bag"])
	var piece := WIsleLife.make(m[0], m[1])
	holder.add_child(piece)
	var bb := WIsleLife.bounds(m[0] + "/" + m[1], piece)
	var s := 0.55 / maxf(0.05, maxf(bb.size.x, maxf(bb.size.y, bb.size.z)))
	piece.scale = Vector3.ONE * s
	piece.position = -bb.get_center() * s
	if m.size() > 2 and m[2]:
		var tint := StandardMaterial3D.new()
		tint.albedo_color = Items.info(item).color
		for mi in piece.find_children("*", "MeshInstance3D", true, false) + ([piece] if piece is MeshInstance3D else []):
			(mi as GeometryInstance3D).material_override = tint
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.9, 0.65)
	l.light_energy = 1.2
	l.omni_range = 3.5
	holder.add_child(l)
	var tw := holder.create_tween().set_loops()
	tw.tween_property(holder, "rotation:y", TAU, 6.0).from(0.0)
	c["mark"] = holder


func crate_unmark(id: String) -> void:
	if crates.has(id) and crates[id].has("mark"):
		if is_instance_valid(crates[id].mark):
			crates[id].mark.queue_free()
		crates[id].erase("mark")


func _search(id: String) -> void:
	var c: Dictionary = crates[id]
	if c.sealed and inv.count("prybar") <= 0 and not containers.has(id):
		hud.say("The iron is sealed with lead. It wants a pry bar.", 3.5)
		return
	sfx("carve", -8, c.pos)
	shared("_rq_open", [Net.me(), id])


# ------------------------------------------------------------------ containers (the host keeps what is in them)

func _rq_open(by: int, id: String) -> void:
	if not Net.authority():
		return
	if crates.has(id):
		var c: Dictionary = crates[id]
		# A searched place fills again, slowly, as the waste moves things about
		if day - int(c.day) >= 3 or not containers.has(id):
			var rr := RandomNumberGenerator.new()
			rr.randomize()
			var bag := Inventory.new(12)
			if containers.has(id):
				bag.from_data(containers[id])   # what was left or stored here stays; the new finds go in beside it
			for it in Items.roll(c.table, maxi(1, int(round((rr.randi_range(2, 4) + (2 if c.sealed else 0)) * WRules.yield_mult()))), rr):
				bag.add(it[0], it[1])
			var far_stuff := far_find_id(id)
			if far_stuff != "":
				bag.add(far_stuff, rr.randi_range(1, 3))
			var book := _book_for(id, rr)
			if book != "":
				bag.add(book, 1)
				flags["found_" + book] = true
				if book in Items.ISLE_BOOKS.values() and quests:
					quests.offer_stories.call_deferred()   # an isle's heart searched: Gaffer has the Lift-Book (WAirship)
			# A spirit-cat relic, once, in a shrine's offerings or a sealed vault
			# A leaf of Brelm's journal, now and then, in the waste's ruins
			var leaf := endings.next_leaf()
			if leaf != "" and not id.begins_with("isle_") and not id.begins_with("kraken") and rr.randf() < 0.18:
				bag.add(leaf, 1)
				shared("_w_flag", ["found_" + leaf])
			var relic: String = {"shrine": "spirit_ember", "vault": "spirit_ash"}.get(c.table, "")
			if relic != "" and not flags.has("found_" + relic) and rr.randf() < 0.35:
				bag.add(relic, 1)
				shared("_w_flag", ["found_" + relic])
			containers[id] = bag.to_data()
			shared("_w_crate_day", [id, day])
		# The keys of the road: the Bell-Wound's ichor in the tower, the Fleet Log in Quietglass once its lane is lit
		var key_find := ""
		if id.begins_with("kraken_"):
			key_find = "bell_ichor"
		elif id == "fleet_flagship_0" and flags.has("tale_felled_drowned_captain"):
			key_find = "fleet_log"   # the Lamp-Mother's captain let go of it (WIsleFolk)
		elif (id.begins_with("fs_quiet_") or id.begins_with("isle_quiet")) and lights and lights.lane_lit("quiet") and (isle_folk == null or isle_folk.flagship == Vector2.INF):
			key_find = "fleet_log"   # (a world with no strand for the Lamp-Mother: as before, in any chest of Quietglass)
		if key_find != "" and containers.has(id):
			var kb := Inventory.new(14)
			kb.from_data(containers[id])
			if kb.count(key_find) <= 0:
				kb.add(key_find, 1)
				containers[id] = kb.to_data()
		# A delve's chest keeps one named find, the first time it is opened
		var dfind := delve_find(id)
		if dfind != "" and containers.has(id) and not flags.has("delvefind_" + id):
			var fb := Inventory.new(14)
			fb.from_data(containers[id])
			fb.add(dfind, 1)
			containers[id] = fb.to_data()
			shared("_w_flag", ["delvefind_" + id])
			Net.call_peer(by, "_w_delve_find", [dfind])
		# A rare place kept by a guard keeps its named find in its chest, the first time it is opened
		var rfind := WRares.chest_find(id)
		if rfind != "" and containers.has(id) and not flags.has("rarefind_" + id.trim_suffix("_0")):
			var rb := Inventory.new(14)
			rb.from_data(containers[id])
			rb.add(rfind, 1)
			containers[id] = rb.to_data()
			shared("_w_flag", ["rarefind_" + id.trim_suffix("_0")])
			Net.call_peer(by, "_w_rare_find", [rfind])
		# Wendel's strongbox (WHorse): crusted shut with salt until four fires burn, then his ledger and engine block
		if WRares.of(id.trim_suffix("_0")).get("shed", false) and id.ends_with("_0") and containers.has(id) and not flags.has("rarefind_" + id.trim_suffix("_0")):
			var shed := WHorse.shed_finds(self, id)
			if shed.is_empty():
				Net.call_peer(by, "_w_note", [WRares.SHED_SHUT])
			else:
				var hb := Inventory.new(14)
				hb.from_data(containers[id])
				var over: Array = []   # a strongbox stuffed full: what will not go in goes to the opener, never lost
				for f in shed:
					if hb.add(str(f), 1) > 0:
						over.append([str(f), 1])
				containers[id] = hb.to_data()
				if not over.is_empty():
					Net.call_peer(by, "_w_give", [over])
				shared("_w_flag", ["rarefind_" + id.trim_suffix("_0")])
				Net.call_peer(by, "_w_rare_find", [str(shed[0])])
		# (0.52) Each pilgrim takes an engine block of their own from it, the first time they open it once four fires burn
		if WRares.of(id.trim_suffix("_0")).get("shed", false) and id.ends_with("_0") and has_verb(WRares.SHED_FIRES):
			Net.call_peer(by, "_w_shed_block", [])
		# A sea rare place kept by a guard (WOpenSea): its named find, once the guard is down, the first time
		var osfind: String = open_sea.chest_find(id) if open_sea else ""
		if osfind != "" and containers.has(id):
			var ob := Inventory.new(14)
			ob.from_data(containers[id])
			ob.add(osfind, 1)
			containers[id] = ob.to_data()
			shared("_w_flag", ["seafind_" + id.trim_suffix("_0")])
			Net.call_peer(by, "_w_rare_find", [osfind])
		# A grey ship of the Drowned Fleet keeps its own keepsake, the first time its hold is opened
		var sfind: String = deep.ship_find(id) if deep else ""
		if sfind != "" and containers.has(id):
			var sb := Inventory.new(14)
			sb.from_data(containers[id])
			sb.add(sfind, 1)
			containers[id] = sb.to_data()
			shared("_w_flag", ["found_" + sfind])
			Net.call_peer(by, "_w_fleet_find", [sfind])
		if heaps:
			heaps.on_open(by, id)   # a heap of the plate grind, once
			heaps.salvage_open(by, id)   # a squatter's salvage, once
		if settlers:
			settlers.on_open(id)    # a settler's favour's find, once
		var cache := quests.cache_items(id)
		var shut := quests.keep_why(id)   # a keep whose way is not yet done keeps its day-book back
		if shut != "":
			Net.call_peer(by, "_w_note", [shut])
		if not cache.is_empty():
			var bag := Inventory.new(14)
			bag.from_data(containers[id])
			for it in cache:
				bag.add(it[0], it[1])
			containers[id] = bag.to_data()
		shared("_w_cont", [id, containers[id]])
	if not containers.has(id):
		shared("_w_cont", [id, Inventory.new(12).to_data()])
	Net.call_peer(by, "_w_opened", [id])


## A lost book in a searched place, if one is to be found there: each isle's heart keeps its own,
## and now and then a ruin of the waste turns up the next of the waste's books.
func _book_for(crate_id: String, rr: RandomNumberGenerator) -> String:
	# The Tenth Page was torn up and carried off by those who fled: its leaves lie in sealed chests
	if crates.has(crate_id) and crates[crate_id].sealed:
		for k in 6:
			var pg := "page_%d" % (k + 1)
			if not flags.has("found_" + pg) and not flags.has(pg):
				return pg
	if crate_id.begins_with("isle_"):
		var bits := crate_id.split("_")
		var bk := str(Items.ISLE_BOOKS.get(bits[1], ""))
		if bk != "" and bits[bits.size() - 1] == "0" and not flags.has("found_" + bk):
			return bk
		return ""
	if rr.randf() > 0.15:
		return ""
	for bk in Items.LAND_BOOKS:
		if not flags.has("found_" + bk) and not flags.has(bk):
			return bk
	return ""


## Reading a lost book teaches the whole fellowship what is in it.
func read_book(id: String) -> bool:
	if flags.has(id):
		hud.notify("The fellowship knows this one already. It may be sold.")
		return false
	if inv.take(id, 1) < 1:
		return false
	shared("_w_book", [id, Net.me()])
	return true


func _w_book(id: String, by: int) -> void:
	flags[id] = true
	flags["found_" + id] = true
	var info: Dictionary = Items.info(id)
	hud.title_card(info.name, "A leaf of the Tenth Page" if id.begins_with("page_") else ("Brelm's journal, %d of %d" % [endings.leaves_read(), WEndings.LEAVES] if id.begins_with("jpage_") else "A lost book"))
	var who := "You read" if by == Net.me() else "%s reads" % Net.name_of(by)
	hud.notify("%s %s.\n%s" % [who, info.name, info.text])
	sfx("bell", -12, null, 1.2)
	if by == Net.me():
		award("ruin", 2.0)
	if ready_world:
		autosave_soon(3.0)


## The page at the head of the table: the host settles what is done with it, once for the world.
func _rq_dread(at: Vector3, tier: int) -> void:
	dread.host_spawn(at, tier)


func _rq_ending(by: int, kind: String) -> void:
	if not Net.authority() or flags.has("ending") or hall == null:
		return
	var q: Dictionary = quests.quests.get("story_ferryway", {})
	if q.is_empty() or q.state != "active" or quests.step_of(q).get("t", "") != "page":
		return
	if kind == "writer" and hall.pages_read() < 6:
		return
	if kind == "unlit" and not flags.has("unlit_pact"):
		return
	if kind == "pilgrim" and not endings.can_pilgrim():
		return
	if not kind in ["writer", "unlit", "pilgrim"]:
		kind = "keeper"
	# A vote: everyone at the page chooses; the hall waits a minute for those still on the stair
	if end_votes.is_empty():
		end_t = END_WAIT
		_end_first = by
	end_votes[by] = kind
	var all_in := Net.pilgrims().all(func(id): return end_votes.has(int(id))) if Net.online else true
	if all_in or (Net.online and Net.pilgrims().size() <= 1):
		_end_settle()
	else:
		shared("_w_end_votes", [end_votes.duplicate(), end_t])


const END_WAIT := 60.0
var end_votes := {}     ## host: pilgrim -> the ending they chose at the page
var end_t := -1.0
var _end_first := 0


## Host: the page answers the most votes; a tie goes to the host (or, with no host at the page, the first to choose).
func _end_settle() -> void:
	var q: Dictionary = quests.quests.get("story_ferryway", {})
	if end_votes.is_empty() or flags.has("ending") or q.is_empty():
		end_votes.clear()
		end_t = -1.0
		return
	var breaker: int = Net.me() if end_votes.has(Net.me()) and not Net.dedicated else _end_first
	var kind := end_tally(end_votes, breaker)
	var by: int = breaker if end_votes.get(breaker, "") == kind else end_votes.keys().filter(func(id): return end_votes[id] == kind)[0]
	end_votes.clear()
	end_t = -1.0
	shared("_w_ending", [kind, by])
	quests.advance(q.id, int(q.stage))


## The most votes win; a tie goes to the breaker's choice, if theirs is among the tied.
static func end_tally(votes: Dictionary, breaker: int) -> String:
	var count := {}
	for id in votes:
		count[votes[id]] = int(count.get(votes[id], 0)) + 1
	var top := 0
	for k in count:
		top = maxi(top, int(count[k]))
	var tied: Array = count.keys().filter(func(k): return int(count[k]) == top)
	tied.sort()
	if tied.size() > 1 and votes.has(breaker) and votes[breaker] in tied:
		return votes[breaker]
	return tied[0]


func _end_vote_tick(delta: float) -> void:
	if end_t < 0.0:
		return
	end_t -= delta
	if end_t <= 0.0:
		_end_settle()


func _w_end_votes(votes: Dictionary, left: float) -> void:
	if Net.dedicated:
		return
	var names: Array = []
	for id in votes:
		names.append("%s: %s" % [Net.name_of(int(id)), ENDINGS.get(votes[id], ENDINGS.keeper)[0]])
	hud.notify("At the page. %s. The hall waits %d seconds for the rest." % [", ".join(names), int(left)])


const ENDINGS := {
	"keeper": ["The Keeper", "You leave the page white. The pen stays where it lay.\n\nUp in the waste the nine fires burn. The Mouth is held for as long as someone keeps them.\n\nThe waste is not saved. It is kept. And now you keep it."],
	"unlit": ["The Unlit", "You leave the page. Behind the table there is a stair, and Ruth's people are waiting on it with their lamps put out.\n\nYou go down into the Mouth, and you are not seen again.\n\nUp in the waste the forms stop coming at night. The fires burn on. No one can quite remember your name."],
	"pilgrim": ["The Pilgrim", "A thin man stands at the end of the table. He has no face you can keep hold of. He holds out a book, worn soft, its last page blank.\n\n\"He walked it once,\" he says. \"Now you.\"\n\nYou take Brelm's journal, and the vow with it. The road begins again: the same waste, harder, and you are its hermit now. This is the Second Vow."],
	"writer": ["The Writer", "You take up the pen, and write what the five could not: that you were seen, and it was enough.\n\nThe page stays written. The Mouth closes, and does not open again. The nights grow quiet, and no great raid comes.\n\nThe stars are gone. But the waste goes on: great ones still walk abroad, the towns still keep their feasts, and there is work for anyone who wants it."],
}


func _w_ending(kind: String, by: int) -> void:
	flags["ending"] = kind
	if kind == "pilgrim":
		flags["second_vow"] = true
		flags["vow_at"] = world_hours()   # from now the lit fires gutter, and must be tended
	sfx("choir", -4)
	var e: Array = ENDINGS.get(kind, ENDINGS.keeper)
	hud.title_card(e[0], "The end of the road")
	if ui:
		ui.open_ending(e[0], e[1], "" if by == Net.me() else "%s stood at the page." % Net.name_of(by))
	if ready_world:
		autosave_soon(3.0)


func _w_crate_day(id: String, d: int) -> void:
	if crates.has(id):
		crates[id].day = d
		crates[id].lid.rotation = Vector3(0.0, 0.5, 1.3)
		crates[id].lid.position = Vector3(0.75, 0.35, 0.0)


func _w_cont(id: String, data: Array) -> void:
	containers[id] = data
	if _owns_world:
		autosave_soon(1.5)   # what a chest holds is kept with the world: write it soon
	if ui:
		ui.container_changed(id)


func _w_opened(id: String) -> void:
	ui.open_container(id)


## Towns (0.41, WTowns): a coffer asked for, word of a caravan or a wall, and standing earned in a town.
func _rq_coffer(by: int, k: String) -> void:
	if Net.authority() and towns:
		towns.rq_coffer(by, k)


func _w_town(op: String, args: Array) -> void:
	if towns:
		towns.on_shared(op, args)


## The city's attractions (WCityLife, WSluice): something told to all (a lot sold, a rung climbed, a ride run).
func _w_city(op: String, args: Array) -> void:
	if city_life:
		city_life.on_shared(op, args)


## (Host) something asked of the city by a pilgrim (the house bought).
func _rq_city(op: String, args: Array) -> void:
	if city_life and Net.authority():
		city_life.on_rq(op, args)


## The Guild Post (WPost): a ride told to the fellowship, set upon, held, paid, or in.
func _w_post(op: String, args: Array) -> void:
	if post:
		post.on_shared(op, args)


## (host) A post rider is in: the crate set down by the fire.
func _rq_post_drop(by: int, id: String, fire: Array, items: Array) -> void:
	if post:
		post.host_drop(by, id, fire, items)


func _w_town_rep(who: String, k: String, n: int) -> void:
	if not WPlaces.SETTLEMENTS.has(k):
		return
	var before := int(rep.get(k, 0))
	rep[k] = before + n
	if who == Net.my_name() and not Net.dedicated:
		town_roads._honour_check(k, before)


## Takes one slot of a container into the asker's pack.
func _rq_take(by: int, id: String, i: int, n := 0) -> void:
	if not Net.authority() or not containers.has(id):
		return
	var data: Array = containers[id]
	if i < 0 or i >= data.size() or data[i] == null:
		return
	var it: Array = data[i]
	if n > 0 and n < int(it[1]):
		# Part of the stack: the rest stays
		data[i] = [it[0], int(it[1]) - n]
		it = [it[0], n]
	else:
		data[i] = null
	shared("_w_cont", [id, data])
	Net.call_peer(by, "_w_give", [[it]])
	_check_satchel(id)


## Takes as much of a container as the pack has room for, in one ask. Returns how many stacks were asked for.
func take_all(id: String, auto := false) -> int:
	var data: Array = containers.get(id, [])
	var room := inv.copy()
	var idxs: Array = []
	var left_behind := false
	for i in data.size():
		var it = data[i]
		if it == null:
			continue
		if room.room_for(str(it[0]), int(it[1])):
			room.add(str(it[0]), int(it[1]))
			idxs.append(i)
		else:
			left_behind = true
	if auto and idxs.is_empty():
		return 0   # walked over with a full pack: say nothing, the satchel stays
	if not idxs.is_empty():
		shared("_rq_take_many", [Net.me(), id, idxs])
		sfx("step", -4, null, 0.7)
	if left_behind:
		hud.notify("Your pack is full. Some is left behind.")
	elif idxs.is_empty() and data.is_empty():
		hud.notify("Nothing here.")
	return idxs.size()


## Puts away every stack in the pack of a kind a container already holds (held interact on a chest, and the
## chest's own button). Returns how many stacks went in.
func store_matching(id: String) -> int:
	var here := {}
	for it in containers.get(id, []):
		if it != null:
			here[str(it[0])] = true
	var moved := 0
	var names: Array = []
	for i in inv.slots.size():
		var s = inv.slots[i]
		if s == null or not here.has(s.id):
			continue
		var n := int(s.n)
		inv.take_slot(i)
		shared("_rq_put", [Net.me(), id, s.id, n])
		moved += 1
		if names.size() < 3 and not Items.iname(s.id) in names:
			names.append(Items.iname(s.id))
	if moved == 0:
		hud.notify("Nothing you carry is kept here yet.")
	else:
		sfx("step", -4, null, 0.7)
		hud.notify("Stored: %s%s" % [", ".join(names), "…" if moved > names.size() else ""])
		char_save_soon()
	return moved


## Stow all (0.50): every material in the pack goes into this chest, then into the base's other chests, onto the
## stacks already there first. Arms, gear, food, books and errands stay in the pack. How many stacks went.
func stow_materials(id: String) -> int:
	if not containers.has(id):
		return 0
	var items: Array = []
	var names: Array = []
	for i in inv.slots.size():
		var s = inv.slots[i]
		if s == null or str(Items.info(s.id).get("kind", "")) != "material":
			continue
		inv.take_slot(i)
		items.append([s.id, int(s.n)])
		if names.size() < 3 and not Items.iname(s.id) in names:
			names.append(Items.iname(s.id))
	if items.is_empty():
		hud.notify("You carry no materials to stow.")
		return 0
	shared("_rq_stow", [Net.me(), id, items])
	sfx("step", -4, null, 0.7)
	hud.notify("Stowed: %s%s" % [", ".join(names), "…" if items.size() > names.size() else ""])
	char_save_soon()
	return items.size()


## The chests a stow fills, this one first: the others within its base's ground (a campfire's), or none.
func stow_chests(id: String) -> Array:
	var out: Array = [id]
	var pid := int(id.substr(1)) if id.begins_with("p") and id.substr(1).is_valid_int() else -1
	if not pieces.has(pid):
		return out
	var fire := base_at(pieces[pid].pos, 0.0, true)
	if fire < 0 or not pieces.has(fire):
		return out
	for cid in settlers.chests_at(fire):
		if cid != id:
			out.append(cid)
	return out


func _rq_stow(by: int, id: String, items: Array) -> void:
	if not Net.authority():
		return
	var back: Array = []
	var cids: Array = stow_chests(id) if containers.has(id) else []
	var bags := {}
	for cid in cids:
		var bag := Inventory.new(containers[cid].size())
		bag.from_data(containers[cid])
		bags[cid] = bag
	for it in items:
		if not (it is Array and it.size() >= 2):
			continue
		var item := str(it[0])
		var n := int(it[1])
		# Onto a stack of its kind first, in any of the chests; then into the first with room
		for cid in cids:
			if n > 0 and (bags[cid] as Inventory).count(item) > 0:
				n = (bags[cid] as Inventory).add(item, n)
		for cid in cids:
			if n > 0:
				n = (bags[cid] as Inventory).add(item, n)
		if n > 0:
			back.append([item, n])
	for cid in cids:
		if (bags[cid] as Inventory).to_data() != containers[cid]:
			shared("_w_cont", [cid, (bags[cid] as Inventory).to_data()])
	if not back.is_empty():
		Net.call_peer(by, "_w_give", [back])


## The host changes the world's settings; everyone takes them up.
func set_rules(r: Dictionary) -> void:
	if Net.authority():
		var c := WRules.clean(r)
		for row in WRules.ALL:
			if WRules.is_vow(row[0]):
				c[row[0]] = int(rules.get(row[0], 0))   # a vow is kept for the life of the world
		shared("_w_rules", [c])


func _w_rules(r: Dictionary) -> void:
	rules = WRules.clean(r)
	Game.wrules = rules
	autosave_soon(2.0)


## A spot marked on the map, shown to everyone on the map and the compass. Marking near a mark takes it away.
func toggle_mark(p: Vector3, near := 60.0) -> void:
	shared("_w_mark", [Vector3(p.x, 0, p.z), Net.me(), near])


func _w_mark(p: Vector3, by: int, near := 60.0) -> void:
	for i in map_marks.size():
		var q: Vector3 = map_marks[i][0]
		if Vector2(q.x - p.x, q.z - p.z).length() < near:
			map_marks.remove_at(i)
			autosave_soon(5.0)
			return
	map_marks.append([p, by])
	while map_marks.size() > MAX_MARKS:
		map_marks.pop_front()
	autosave_soon(5.0)


func clear_marks() -> void:
	shared("_w_clear_marks", [])


func _w_clear_marks() -> void:
	map_marks.clear()
	autosave_soon(5.0)


func _rq_take_many(by: int, id: String, idxs: Array) -> void:
	if not Net.authority() or not containers.has(id):
		return
	var data: Array = containers[id]
	var got: Array = []
	for i in idxs:
		i = int(i)
		if i >= 0 and i < data.size() and data[i] != null:
			got.append(data[i])
			data[i] = null
	if got.is_empty():
		return
	shared("_w_cont", [id, data])
	Net.call_peer(by, "_w_give", [got])
	_check_satchel(id)


func _rq_put(by: int, id: String, item: String, n: int) -> void:
	# Every pilgrim hears this; only the host acts on it. (The others giving the item back is what
	# once let a joiner keep what they had just put away.)
	if not Net.authority():
		return
	if not containers.has(id):
		Net.call_peer(by, "_w_give", [[[item, n]]])
		return
	var bag := Inventory.new(containers[id].size())
	bag.from_data(containers[id])
	var left := bag.add(item, n)
	shared("_w_cont", [id, bag.to_data()])
	if left > 0:
		Net.call_peer(by, "_w_give", [[[item, left]]])


## Things given into this pilgrim's hands. What does not fit is left at their feet.
func _w_give(items: Array) -> void:
	var spill: Array = []
	for it in items:
		var id: String = it[0]
		var n: int = it[1]
		var left := inv.add(id, n)
		if n - left > 0:
			hud.notify("+%d %s" % [n - left, Items.iname(id)])
		if left > 0:
			spill.append([id, left])
	if not spill.is_empty():
		_drop_ms = Time.get_ticks_msec()
		hud.notify("Your pack is full. The rest is left on the ground.")
		shared("_rq_satchel", [Net.me(), player.global_position, spill, false])
	quests.refresh_hud()
	char_save_soon()


func give(items: Array) -> void:
	_w_give(items)


## A pilgrim with no hearing protection, worn or carried, twists cotton from the shirt's hem (into the pouch's
## earpro place): one from a save before new pilgrims were given it (0.45), and one waking from a
## fall that left it behind. Returns whether it was given.
func twist_cotton() -> bool:
	if str(arms.wear.get("ears", "")) != "" or WArms.ears_pick(arms, func(i): return inv.count(i)) != "":
		return false
	return inv.add("cotton_plugs", 1) == 0


## The hearing protection key: takes off what is worn in the Ears slot, or puts back on the one worn last
## (else the best in the pack). Either way it goes to or comes from the pack, as on the clothing screen.
func toggle_ears() -> void:
	var on := str(arms.wear.get("ears", ""))
	if on != "":
		if not inv.room_for(on, 1):
			hud.notify("No room in your pack to take off the %s." % WArms.WEAR[on].name)
			return
		arms.wear.erase("ears")
		arms.ears_last = on
		give([[on, 1]])
		hud.notify("You take off the %s." % WArms.WEAR[on].name)
	else:
		var id := WArms.ears_pick(arms, func(i): return inv.count(i))
		if id == "":
			hud.notify("You have no hearing protection in your pack. Make some under Clothing.")
			return
		if inv.take(id, 1) < 1:
			return
		arms.wear["ears"] = id
		arms.ears_last = id
		hud.notify("You put on the %s." % WArms.WEAR[id].name)
	sfx("carve", -10)
	rearm()
	_armour_hud()


## Takes up the arms now chosen, without refilling what is thrown or used.
func rearm() -> void:
	Net.send_look()
	var wp: Arms = player.weapon
	var had := [wp.grenade, wp.grenades, wp.gadget, wp.charges, wp.gun()]
	wp.equip_loadout()
	if wp.grenade == had[0] and not wp.pack:   # (in the waste the grenades are in the pack, and stay there)
		wp.grenades = had[1]
	if wp.gadget == had[2]:
		wp.charges = had[3]
	if wp.gun() != had[4] and wp.guns.has(had[4]):
		wp.cur = wp.guns.find(had[4])
		wp._show_model()
	wp._show_melee()
	wp._ui()
	autosave_soon(5.0)


## One survivor hands things to another close by. The host carries it across.
func _rq_gift(by: int, to: int, items: Array) -> void:
	if Net.authority():
		Net.call_peer(to, "_w_gift", [items, by])


func _w_gift(items: Array, by: int) -> void:
	hud.notify("%s hands you something." % Net.name_of(by))
	_w_give(items)


# ------------------------------------------------------------------ satchels: what is dropped, or left by the fallen

## merge: a foe's leavings (0.50.1), put in with a loose bag of them lying near rather than a bag of their own.
const SATCHEL_MERGE := 6.0

func _rq_satchel(_by: int, p: Vector3, items: Array, grave: bool, owner := "", keep := false, merge := false) -> void:
	if not Net.authority():
		return
	if merge and not grave and owner == "" and not keep:
		for os in satchels:
			var o: Dictionary = satchels[os]
			if o.grave or str(o.get("owner", "")) != "" or o.get("keep", false) or Vector2(o.pos.x - p.x, o.pos.z - p.z).length() > SATCHEL_MERGE:
				continue
			var had: Array = containers.get(os, [])
			var into := Inventory.new(maxi(12, had.size() + items.size()))
			into.from_data(had)
			var all_in := true
			for it in items:
				if into.add(it[0], it[1]) > 0:
					all_in = false
			if all_in:
				o["day"] = day   # (the fight's bag lasts from its last leavings)
				shared("_w_cont", [os, into.to_data()])
				return
	var sid := "s%d" % satchel_next
	satchel_next += 1
	var bag := Inventory.new(maxi(12, items.size()))
	for it in items:
		bag.add(it[0], it[1])
	shared("_w_cont", [sid, bag.to_data()])
	shared("_w_satchel", [sid, p, grave, owner, day, keep])
	if grave and scars:
		scars.grave_made(sid, Net.name_of(_by) if Net.online and Net.players.has(_by) else Net.my_name())   # (0.42) its sitter and its scavengers


## Loot from a great one or an event falls for each pilgrim of the fellowship, a satchel apiece that
## only its owner sees, so no one argues over one bag. Alone, or offline, it is one satchel for all.
## `roll` makes the items afresh for each, so no two bags are the same.
func drop_for_each(at: Vector3, roll: Callable) -> int:
	if not Net.authority():
		return 0
	var names := []
	if Net.online:
		for id in Net.players:
			var nm := str(Net.players[id].name)
			if not nm in names:
				names.append(nm)
	if names.size() < 2:
		_rq_satchel(0, at, roll.call(), false)
		return 1
	for i in names.size():
		var off := Vector3(1.4, 0, 0).rotated(Vector3.UP, TAU * i / names.size())
		_rq_satchel(0, at + off, roll.call(), false, names[i])
	return names.size()


func _w_satchel(sid: String, p: Vector3, grave: bool, owner := "", made := -1, keep := false) -> void:
	if satchels.has(sid):
		return
	if made < 0:
		made = day
	var n := Node3D.new()
	add_child(n)
	n.global_position = ground_below(p)
	if player and Time.get_ticks_msec() - _drop_ms < 4000 and player.global_position.distance_to(n.global_position) < 4.0:
		_auto_wait[sid] = true   # just put down here: leave it be until we walk off
	if owner != "" and owner != Net.my_name() and not Net.dedicated:
		# Another pilgrim's share: kept, but not seen or touched here
		n.visible = false
		satchels[sid] = {"node": n, "pos": p, "grave": grave, "owner": owner, "day": made, "keep": keep}
		return
	var body := StaticBody3D.new()
	body.collision_layer = 16
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 0.6
	cs.shape = sh
	cs.position.y = 0.3
	body.add_child(cs)
	n.add_child(body)
	var bag := sphere(Vector3.ZERO, 0.35, _m.cloth, false, 0.7)
	_add(n, bag, Vector3(0, 0.25, 0))
	var neck := cyl(Vector3.ZERO, 0.09, 0.16, _m.cloth, false, 0.14, 8)
	_add(n, neck, Vector3(0, 0.55, 0))
	_loot_glow(n, sid, grave)
	if grave:
		var l := OmniLight3D.new()
		l.light_color = Color(0.7, 0.8, 1.0)
		l.light_energy = 1.2
		l.omni_range = 4.0
		l.position.y = 1.0
		n.add_child(l)
	personal_interactable(body, "Your belongings" if grave else "Satchel", func(): shared("_rq_open", [Net.me(), sid]))
	body.set_meta("on_hold", func(): take_all(sid))
	body.set_meta("hold_prompt", "Take all")
	satchels[sid] = {"node": n, "pos": p, "grave": grave, "owner": owner, "day": made, "keep": keep}


## Satchels left lying (a foe's few rounds, a bag no one came back for) are blown away by the ash after
## a few days, so a long world does not fill with them. Your belongings, where you fell, are never taken,
## and nothing goes while someone stands near it.
const SATCHEL_DAYS := 4
const SATCHEL_MAX := 300
const SATCHEL_NEAR := 20.0   ## nothing goes while someone stands this near it

func _age_satchels() -> void:
	if not Net.authority():
		return
	var near: Array = []
	if not Net.dedicated and is_instance_valid(player):
		near.append(player.global_position)
	for id in avatars:
		if is_instance_valid(avatars[id]) and avatars[id].is_inside_tree():
			near.append(avatars[id].global_position)
	var keep: Array = []
	var gone: Array = []
	var wanted: Dictionary = quests.wanted_items() if quests else {}
	for sid in satchels:
		var s: Dictionary = satchels[sid]
		if s.grave or s.get("keep", false):
			continue
		if _holds_any(sid, wanted):
			continue   # what a tale waits for is never let go to the dust (polish pass)
		var by_someone := false
		for q in near:
			# (only right by it, 0.50.1: at 80 m, the bags of the nights' fights about a base where someone always is
			# never went, and lay thick about it)
			if Vector2(q.x - s.pos.x, q.z - s.pos.z).length() < SATCHEL_NEAR:
				by_someone = true
				break
		if by_someone:
			continue
		if day - int(s.get("day", day)) >= SATCHEL_DAYS:
			gone.append(sid)
		else:
			keep.append(sid)
	# Too many even so: the oldest go first
	if satchels.size() - gone.size() > SATCHEL_MAX:
		keep.sort_custom(func(a, b): return int(satchels[a].get("day", 0)) < int(satchels[b].get("day", 0)))
		gone.append_array(keep.slice(0, satchels.size() - gone.size() - SATCHEL_MAX))
	for sid in gone:
		shared("_w_satchel_gone", [sid])


## Whether a satchel holds any of these items.
func _holds_any(sid: String, items: Dictionary) -> bool:
	if items.is_empty():
		return false
	for it in containers.get(sid, []):
		if it != null and it is Array and items.has(str(it[0])):
			return true
	return false


## A soft column of light over something left on the ground, and motes rising from it, so a drop is seen
## from afar. Its colour says what is inside: blue for your belongings, gold for the common, amber for the rare.
func _loot_glow(n: Node3D, sid: String, grave: bool) -> void:
	var best := 0
	for it in containers.get(sid, []):
		if it != null:
			var info: Dictionary = Items.info(str(it[0]))
			best = maxi(best, int(info.get("value", 0)) if not info.kind in ["trophy", "quest"] else 999)
	var c := Color(0.55, 0.75, 1.0) if grave else (Color(1.0, 0.55, 0.2) if best >= 40 else Color(1.0, 0.85, 0.5))
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_texture = _beam_tex()
	mat.texture_repeat = false
	mat.albedo_color = Color(c, 0.8)
	var beam := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.4, 5.0)
	beam.mesh = q
	beam.material_override = mat
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beam.position.y = 2.6
	n.add_child(beam)
	var motes := CPUParticles3D.new()
	motes.amount = 6
	motes.lifetime = 2.4
	motes.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	motes.emission_sphere_radius = 0.3
	motes.direction = Vector3.UP
	motes.spread = 12.0
	motes.gravity = Vector3(0, 0.25, 0)
	motes.initial_velocity_min = 0.5
	motes.initial_velocity_max = 0.9
	motes.scale_amount_min = 0.6
	motes.scale_amount_max = 1.0
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.2))
	sc.add_point(Vector2(0.3, 1.0))
	sc.add_point(Vector2(1, 0.0))
	motes.scale_amount_curve = sc
	var pm := QuadMesh.new()
	pm.size = Vector2(0.12, 0.12)
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mm.albedo_color = c.lightened(0.3)
	var dot := GradientTexture2D.new()
	var dg := Gradient.new()
	dg.set_color(0, Color(1, 1, 1, 1))
	dg.set_color(1, Color(1, 1, 1, 0))
	dot.gradient = dg
	dot.fill = GradientTexture2D.FILL_RADIAL
	dot.fill_from = Vector2(0.5, 0.5)
	dot.fill_to = Vector2(0.5, 0.0)
	dot.width = 16
	dot.height = 16
	mm.albedo_texture = dot
	pm.material = mm
	motes.mesh = pm
	motes.position.y = 0.4
	n.add_child(motes)
	var t := create_tween().set_loops()
	t.bind_node(beam)
	t.tween_property(beam, "transparency", 0.35, 1.2).set_trans(Tween.TRANS_SINE)
	t.tween_property(beam, "transparency", 0.0, 1.2).set_trans(Tween.TRANS_SINE)


var _beam_cache: ImageTexture


## White, bright in the middle and at the foot, fading to nothing at the sides and the top.
func _beam_tex() -> ImageTexture:
	if _beam_cache == null:
		var img := Image.create(16, 64, false, Image.FORMAT_RGBA8)
		for y in 64:
			var v := pow(float(y) / 63.0, 1.6)   # 0 at the top, 1 at the foot
			for x in 16:
				var u := 1.0 - absf((x + 0.5) / 8.0 - 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, clampf(u * u * v, 0.0, 1.0)))
		_beam_cache = ImageTexture.create_from_image(img)
	return _beam_cache


## The first solid ground under a point: a floor, a roof, a rock, or the land itself.
func ground_below(p: Vector3) -> Vector3:
	var g := terrain.height_at(p.x, p.z)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.5, 0), Vector3(p.x, g - 1.0, p.z), 1)
	var r := get_world_3d().direct_space_state.intersect_ray(q)
	if not r.is_empty() and r.position.y > g:
		return r.position
	return Vector3(p.x, g, p.z)


func _check_satchel(id: String) -> void:
	if not satchels.has(id):
		return
	for s in containers[id]:
		if s != null:
			return
	shared("_w_satchel_gone", [id])


## (0.42) Scavengers at a grave, at dusk: word to the one who fell there.
func _w_scavenged(by: String, p: Vector3) -> void:
	WNews.note(self, "graverobbed", WNews.town_near(self, p))   # talked of in the nearest town (the Calendar, section 7)
	if Net.dedicated or (by != "" and by != Net.my_name()):
		return
	var at := player.global_position
	hud.notify("Scavengers have been at what you left where you fell, %d paces %s." % [int(Vector2(p.x - at.x, p.z - at.z).length()),
		WPlaces.dir_word(Vector2(at.x, at.z), Vector2(p.x, p.z))])


## (0.42) Something has come to sit on a grave in the dark.
func _w_grave_guard(p: Vector3) -> void:
	WNews.note(self, "gravesat", WNews.town_near(self, p))
	if Net.dedicated or player.global_position.distance_to(p) > WFalls.GUARD_NEAR + 20.0:
		return
	hud.notify("Something sits on the belongings of the fallen, and does not mean to move.")
	sfx("growl_1", -6, p)


func net_revived(by: int, strength := 0.5) -> void:
	var was := downed and not failing
	super.net_revived(by, strength)
	if was and not downed:
		scars.on_raised()   # (0.42) up again, but not whole
		wounds.raised()


func _w_satchel_gone(id: String) -> void:
	if satchels.has(id):
		satchels[id].node.queue_free()
		satchels.erase(id)
	containers.erase(id)
	if ui:
		ui.container_changed(id)


# ------------------------------------------------------------------ what may be gathered

const NODE_KINDS := {
	"tree": {"prompt": "Cut deadwood", "tool": "hatchet", "charges": 4},
	"rock": {"prompt": "Break stone", "tool": "pick", "charges": 4},
	"scrap": {"prompt": "Pick through the scrap", "tool": "", "charges": 3},
	"salt": {"prompt": "Chip salt", "tool": "pick", "charges": 4},
	"herb": {"prompt": "Gather ash-bloom", "tool": "", "charges": 2},
	"bone": {"prompt": "Gather bones", "tool": "", "charges": 2},
	"ammo": {"prompt": "Gather spilled rounds", "tool": "", "charges": 1},
}
const AMMO_PILE_KINDS := ["shells", "rounds", "rifle"]


func _scatter_nodes() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = world_seed + 9090
	var tries := 0
	var want_n := int(NODES_N * WPlaces.K * WPlaces.K)   # as thick on the ground in a wider world (0.41)
	while nodes.size() < want_n and tries < want_n * 6:
		tries += 1
		var p2 := Vector2(r.randf_range(-900, 900), r.randf_range(-900, 900)) * WPlaces.K
		var kinds := _node_kind(p2, r)
		if kinds == "":
			continue
		var near_settle := false
		for k in WPlaces.SETTLEMENTS:
			if p2.distance_to(WPlaces.spos(k)) < lay_r(k) + 8.0:
				near_settle = true
		for bp in WPlaces.beacon_points():
			if p2.distance_to(bp) < 12.0:
				near_settle = true
		if near_settle:
			continue
		var p := gpos(p2)
		if _legacy_normal(p2).y < 0.8:
			continue
		_make_node(nodes.size(), kinds, p, r)
	# A few of each close by the first camp, so the cast-out are not lost entirely
	var start := WPlaces.spos("cinderwick")
	for kk in ["tree", "tree", "rock", "rock", "scrap", "scrap", "herb", "bone", "salt"]:
		for t in 30:
			var p2: Vector2 = start + Vector2(r.randf_range(-120, 120), r.randf_range(-20, 200))
			if p2.distance_to(start) > 50.0:
				_make_node(nodes.size(), kk, gpos(p2), r)
				break
	# The far reaches, with their own dice: what is gathered there is added after all the rest
	var fr := RandomNumberGenerator.new()
	fr.seed = world_seed + 9191
	var far := 0
	tries = 0
	var want_far := int(NODES_FAR * WPlaces.K * WPlaces.K)
	while far < want_far and tries < want_far * 6:
		tries += 1
		var p2 := far_point(fr)
		var kinds := _node_kind(p2, fr)
		if kinds == "" or not _clear_of_places(p2, 45.0, 12.0):
			continue
		var p := gpos(p2)
		if terrain.normal_at(p.x, p.z).y < 0.8:
			continue
		_make_node(nodes.size(), kinds, p, fr)
		far += 1


## Spilled rounds, after everything else (so nothing before them moves): one by most ruins, a few near the first camp.
func _scatter_ammo() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = world_seed + 9393
	var spots: Array = []
	for ru in ruins:
		if ru.has("isle") or ru.has("far") or r.randf() < 0.3:
			continue
		var rp: Vector3 = ru.pos
		var a := r.randf() * TAU
		spots.append(Vector2(rp.x, rp.z) + Vector2(cos(a), sin(a)) * r.randf_range(7.0, 15.0))
	var start := WPlaces.spos("cinderwick")
	for i in 6:
		var a := r.randf() * TAU
		spots.append(start + Vector2(cos(a), sin(a)) * r.randf_range(35.0, 80.0))
	for p2 in spots:
		var p := gpos(p2)
		if terrain.normal_at(p.x, p.z).y < 0.8 or p.y < -0.5:
			continue
		_make_node(nodes.size(), "ammo", p, r)


## Off the far lands' towns, lairs and ruins.
func _far_clear(p2: Vector2, il: Dictionary) -> bool:
	if p2.distance_to(WIsles.lair_spot(il)) < 30.0:
		return false
	for k in WPlaces.SETTLEMENTS:
		var st: Dictionary = WPlaces.SETTLEMENTS[k]
		if st.has("shore") and p2.distance_to(WPlaces.spos(k)) < float(st.radius) + 8.0:
			return false
	for ru in ruins:
		if ru.get("far", "") == il.key and p2.distance_to(Vector2(ru.pos.x, ru.pos.z)) < 12.0:
			return false
	return true


## What grows and lies on the isles, by their own dice, after everything on the mainland.
func _scatter_isle_nodes(far_ones: bool) -> void:
	for il in terrain.isles:
		if WIsles.far(il) != far_ones:
			continue
		var th: Dictionary = WIsles.THEMES[il.key]
		var r := RandomNumberGenerator.new()
		r.seed = world_seed + 6060 + hash(il.key)
		var heart: Vector2 = terrain.isle_heart(il)
		var made := 0
		var want := int(70.0 * clampf(pow(float(il.r) / 300.0, 2.0), 1.0, 4.0)) if far_ones else 70   # the far shores are wide, but each node costs
		for tries in (want * 9 if far_ones else 600):   # the near isles roll as they always did, for old saves
			if made >= want:
				break
			var a := r.randf() * TAU
			var p2: Vector2 = il.c + Vector2(cos(a), sin(a)) * sqrt(r.randf()) * float(il.r) * 0.85
			if p2.distance_to(heart) < 30.0:
				continue
			if far_ones and not _far_clear(p2, il):
				continue
			var p := gpos(p2)
			if p.y < WIsles.SEA_Y + 0.6 or terrain.normal_at(p.x, p.z).y < 0.8:
				continue
			var t: Array = th.nodes
			var total := 0
			for row in t:
				total += int(row[1])
			var roll := r.randi_range(1, total)
			var kind := ""
			for row in t:
				roll -= int(row[1])
				if roll <= 0:
					kind = row[0]
					break
			_make_node(nodes.size(), kind, p, r)
			made += 1


## The lie of the land as it was before the waste grew, so that the old middle is gathered from as it was.
func _legacy_normal(p2: Vector2) -> Vector3:
	if maxf(absf(p2.x), absf(p2.y)) < 800.0 * WPlaces.K:
		var p := gpos(p2)
		return terrain.normal_at(p.x, p.z)
	var e := WTerrain.CELL
	var lr := func(x: float, z: float) -> float: return terrain.legacy_raw(x, z)
	return Vector3(lr.call(p2.x - e, p2.y) - lr.call(p2.x + e, p2.y), 2.0 * e, lr.call(p2.x, p2.y - e) - lr.call(p2.x, p2.y + e)).normalized()


## What each land yields, by weight.
const BIOME_NODES := {
	"ash": [["tree", 4], ["rock", 3], ["scrap", 2], ["herb", 1], ["bone", 1]],
	"dunes": [["scrap", 5], ["bone", 2], ["rock", 1], ["herb", 1]],
	"salt": [["salt", 6], ["scrap", 2], ["bone", 2]],
	"forest": [["tree", 8], ["rock", 1], ["herb", 2], ["bone", 1]],
	"basalt": [["rock", 7], ["scrap", 1], ["salt", 1], ["herb", 1]],
	"marsh": [["herb", 4], ["bone", 3], ["tree", 2], ["scrap", 1]],
}
const BIOME_TEXT := {
	"ash": "Gray dust to the horizon. Deadwood and old iron lie half buried in it.",
	"dunes": "Red sand over red iron. The caravans died here, and their wreckage is everywhere.",
	"salt": "White crust that cracks underfoot. Nothing hides here, and nothing can hide you.",
	"forest": "Trees that died standing, close as a crowd. Good timber. Poor sight lines.",
	"basalt": "Black stone, high and broken. The quarries of the waste, and the hardest walking.",
	"marsh": "Black tar under a skin of water. It drags at your boots, and things live in it.",
}
## What the night sends, by land (0.52). The six commons (Ash Stalker, Bile Choir, Cinder Mote, Tar Crawler, the
## Hollowed, Howler) walk every land from the first night; each other form has a home land of its own (two at most),
## and comes in one danger at a time there (LesserSpeeb.FORM_TIER). A form twice in a list is met twice as often.
const BIOME_FORMS := {
	"ash": ["rusher", "rusher", "spitter", "swarm", "spider", "howler", "hollow", "hollow",
		"bloater", "cinder_hound", "cinder_hound", "idol", "bile_elder", "vigil", "dirge_howler"],
	"dunes": ["rusher", "rusher", "spitter", "spitter", "swarm",
		"lurker", "lurker", "rust_stalker", "rust_stalker", "wisp", "gaunt", "gaunt", "sand_maw", "wagon_back"],
	"salt": ["rusher", "swarm", "swarm", "howler",
		"saltbone", "saltbone", "saltrifle", "saltrifle", "vigil", "rime_bones", "rime_bones", "iron_idol", "salt_hauler"],
	"forest": ["rusher", "spider", "spider", "howler", "hollow", "hollow",
		"mourner", "mourner", "deacon", "brute", "ash_weaver", "harrow", "colossus"],
	"basalt": ["rusher", "spitter", "spider",
		"wisp", "wisp", "idol", "idol", "brute", "pyre_sack", "glass_crawler", "knight", "cinder_hauler", "cinder_hauler"],
	"marsh": ["swarm", "swarm", "spider", "spider", "hollow",
		"drowned", "drowned", "bog_crawler", "bog_crawler", "tar_giant", "ash_weaver", "colossus"],
}


## What rises at a place: an isle's own foes, or its land's.
## Near where the cast-out wake only the weakest come, wherever the land would send worse.
const GENTLE_FORMS := ["rusher", "rusher", "spitter", "swarm", "spider", "howler"]




func forms_at(p: Vector3) -> Array:
	if gentle_at(p):
		return GENTLE_FORMS
	var il := terrain.isle_at(p.x, p.z, 1.3)
	var all: Array = WIsles.THEMES[il.key].forms if not il.is_empty() else BIOME_FORMS[terrain.biome_name(p.x, p.z)]
	var t := tier_at(p)
	# (0.52) The waste grows teeth as the fires come back: the mainland sends no form of a danger beyond what the
	# fires lit so far allow (FIRE_TIER), and nowhere do the plated forms rise before the fires have opened the loads
	# that answer plate (piercing rounds). Distance still sets how strong each form is (spawn_at).
	var cap := t if not il.is_empty() else mini(t, form_cap())
	var plated_ok := most_lit() >= PLATE_FIRES
	var out: Array = all.filter(func(k): return int(LesserSpeeb.FORM_TIER.get(k, 1)) <= cap and (plated_ok or not plated_form(k)))
	# The Second Vow: the Far Shores' forms walk the waste too (never in the gentle ground, or a town)
	if flags.has("second_vow") and il.is_empty() and t >= 2 and settlement_at(p, 40.0) == "":
		out += far_forms().filter(func(k): return int(LesserSpeeb.FORM_TIER.get(k, 1)) <= t + 1)
	elif night and lit.size() >= STIR_FIRES and il.is_empty() and t >= 2 and settlement_at(p, 40.0) == "":
		# Eight fires, and the waste stirs: by night the forms of each shore whose bowl is still dark walk it too.
		# When a bowl burns, its shore's forms go home.
		out += stir_forms().filter(func(k): return int(LesserSpeeb.FORM_TIER.get(k, 1)) <= t + 1)
	return out if not out.is_empty() else GENTLE_FORMS


## (0.52) The highest danger of form the mainland sends, by the most fires ever lit (0, 1, 2, 3, 4 and more): new
## kinds come with the road, a land at a time, not all in the first hours (debug_foecurve keeps the pace).
const FIRE_TIER := [2, 2, 3, 3, 4]
## Plated forms rise only once this many fires have opened piercing rounds at the armoury (WArms.OPENS).
static var PLATE_FIRES: int = WArms.opens_at("piercing_rounds")
const PLATED := 100.0   ## a form with this much plate of its own counts as plated
## On the isles, once plated forms rise, every fleshly foe wears plate of this share of its health: the isles are
## where the armour is (debug_foecurve).
const ISLE_PLATE := 0.4
const ISLE_PLATE_MOST := 240.0   ## (at most: a Hollow Colossus is not made a wall)
const ISLE_HARM := 1.3   ## and strikes this much harder: the isles are where the danger is (debug_foecurve; 1.2 before the guns' harm came from their rounds, 0.52)
## ...from the fires that open rockets, the Battle Axe and the Glaive (WArms.OPENS): a raft trip before then meets the
## isles' own forms at the isles' danger, but not the extra plate.
static var ISLE_PLATE_FIRES: int = WArms.opens_at("rocket")
const ISLE_NO_PLATE := ["swarm", "mite", "wisp", "vigil", "flicker", "bog_light", "saucer", "bloater", "herd_ghost", "unseen", "box_cat"]


## The isles wear their armour here: an isle (near or far, or a Far Shore), once the fires have opened rockets.
func isle_armed(p: Vector3) -> bool:
	return terrain != null and most_lit() >= ISLE_PLATE_FIRES and not terrain.isle_at(p.x, p.z, 1.3).is_empty()


func form_cap() -> int:
	return int(FIRE_TIER[mini(most_lit(), FIRE_TIER.size() - 1)])


static func plated_form(k: String) -> bool:
	var sp := _form_spec(k)
	var pl := float(sp.get("plate", LesserSpeeb.KINDS.get(str(sp.get("base", "")), {}).get("plate", 0.0)))
	return pl >= PLATED


## From this many fires the waste stirs by night (forms_at), and a great one may walk abroad at dawn (_roam_great).
const STIR_FIRES := 8
const ROAM_STIR := 0.15   ## the chance of that walk at dawn, before the keeping


## The forms of the Far Shores whose bowl is still dark, once each.
func stir_forms() -> Array:
	var out: Array = []
	for land in FAR_SHORE_LANDS:
		if flags.has("shrine_" + land):
			continue
		for k in WIsles.THEMES[land].forms:
			if not k in out:
				out.append(k)
	return out


## The forms of the Far Shores, once each.
func far_forms() -> Array:
	var out: Array = []
	for land in FAR_SHORE_LANDS:
		for k in WIsles.THEMES[land].forms:
			if not k in out:
				out.append(k)
	return out


static func _form_spec(k: String) -> Dictionary:
	return LesserSpeeb.KINDS.get(k, LesserSpeeb.VARIANTS.get(k, {}))


## A mixed pack of what this land breeds: one that leads it (a heavy, a caster or a howler), two to four
## lesser ones, and now and then one that strikes from afar. Fewer when the land has little to choose from.
func pack_at(p: Vector3, fodder := -1) -> Array:
	var roster := forms_at(p)
	var leads: Array = roster.filter(func(k): var sp := _form_spec(k); return float(sp.get("hp", 0.0)) >= 120.0 or k in ["howler", "idol", "deacon", "warden", "choir", "dust_choir"])
	var far: Array = roster.filter(func(k): var sp := _form_spec(k); return str(sp.get("role", "")) == "gun" or k in ["spitter", "saltrifle", "unlit_mark"])
	var low: Array = roster.filter(func(k): return not k in leads and not k in far)
	if low.is_empty():
		low = roster
	var out: Array = []
	if not leads.is_empty():
		out.append(leads[randi() % leads.size()])
	for i in (fodder if fodder >= 0 else randi_range(2, 4)):
		out.append(low[randi() % low.size()])
	if not far.is_empty() and randf() < 0.35:
		out.append(far[randi() % far.size()])
	return out


func _node_kind(p: Vector2, r: RandomNumberGenerator) -> String:
	var t: Array = BIOME_NODES[terrain.biome_name(p.x, p.y)]
	var total := 0
	for row in t:
		total += int(row[1])
	var roll := r.randi_range(1, total + 2)
	for row in t:
		roll -= int(row[1])
		if roll <= 0:
			return row[0]
	return ""


func _make_node(id: int, kind: String, p: Vector3, r: RandomNumberGenerator) -> void:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = r.randf() * TAU
	add_child(n)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	n.add_child(body)
	var cs := CollisionShape3D.new()
	body.add_child(cs)
	match kind:
		"tree":
			# A dead quiver trunk (WProps), stood up as a dead tree of the waste
			var h := r.randf_range(4.0, 7.5)
			var tr := _add_scan(n, "dead_quiver_trunk", h / 2.0, Vector3(0, -0.15, 0), r.randf() * TAU)
			tr.rotation.x = r.randf_range(-0.08, 0.08)
			if r.randf() < 0.5:
				_add_scan(n, "dead_quiver_branch_01", r.randf_range(2.0, 3.0), Vector3(r.randf_range(-1.0, 1.0), 0, r.randf_range(-1.0, 1.0)), r.randf() * TAU)
			# Wood you can cut stands out from the dead trees you cannot: warm, sound wood
			# (A red rag band and a pale axe-notch box once marked it too: on the thin, leaning trunks they
			# stood off the wood as a floating red disc and a yellow box, so they are gone)
			for mi in n.find_children("*", "MeshInstance3D", true, false):
				(mi as MeshInstance3D).material_overlay = _cut_wood_mat()
			var cap := CapsuleShape3D.new()
			cap.radius = 0.35
			cap.height = h
			cs.shape = cap
			cs.position.y = h * 0.5
		"rock":
			# One of the land's stones (WProps): a boulder, or a smaller rock grown to size
			var s := r.randf_range(1.0, 1.8)
			match r.randi_range(0, 2):
				0:
					_add_scan(n, "namaqualand_boulder_03", s * 0.62, Vector3(0, -0.12, 0), r.randf() * TAU)
				1:
					_add_scan(n, "rock_07", s * 7.5, Vector3(0, -0.1, 0), r.randf() * TAU)
				_:
					_add_scan(n, "moon_rock_02", s * 8.0, Vector3(0, -0.15, 0), r.randf() * TAU)
			var sp := SphereShape3D.new()
			sp.radius = s * 0.85
			cs.shape = sp
			cs.position.y = s * 0.2
		"scrap":
			for k in 5:
				var b := box(Vector3.ZERO, Vector3(r.randf_range(0.4, 1.4), r.randf_range(0.1, 0.5), r.randf_range(0.4, 1.4)), _m.rust if k % 2 == 0 else _m.iron, false)
				_add(n, b, Vector3(r.randf_range(-0.6, 0.6), 0.15 + k * 0.12, r.randf_range(-0.6, 0.6)))
				b.rotation = Vector3(r.randf_range(-0.5, 0.5), r.randf() * TAU, r.randf_range(-0.5, 0.5))
			var bs := BoxShape3D.new()
			bs.size = Vector3(1.6, 0.9, 1.6)
			cs.shape = bs
			cs.position.y = 0.45
		"salt":
			for k in 5:
				var hgt := r.randf_range(0.6, 1.6)
				var cr := MeshInstance3D.new()
				var pm := PrismMesh.new()
				pm.size = Vector3(0.4, hgt, 0.4)
				cr.mesh = pm
				cr.material_override = _m.salt
				_add(n, cr, Vector3(r.randf_range(-0.5, 0.5), hgt * 0.5, r.randf_range(-0.5, 0.5)))
				cr.rotation = Vector3(r.randf_range(-0.4, 0.4), r.randf() * TAU, r.randf_range(-0.4, 0.4))
			var bs := BoxShape3D.new()
			bs.size = Vector3(1.4, 1.2, 1.4)
			cs.shape = bs
			cs.position.y = 0.6
		"herb":
			for k in 7:
				var st := cyl(Vector3.ZERO, 0.02, 0.5, _m.herb, false, -1.0, 4)
				_add(n, st, Vector3(r.randf_range(-0.4, 0.4), 0.25, r.randf_range(-0.4, 0.4)))
				_add(n, sphere(Vector3.ZERO, 0.09, glow_mat(Color(0.9, 0.92, 0.82), 0.4), false), st.position + Vector3(0, 0.27, 0))
			var bs := BoxShape3D.new()
			bs.size = Vector3(1.0, 0.6, 1.0)
			cs.shape = bs
			cs.position.y = 0.3
			body.collision_layer = 16
		"ammo":
			# Rounds spilled from a split box (the ammo set, CC-BY, Rotten Design)
			var item: String = AMMO_PILE_KINDS[id % AMMO_PILE_KINDS.size()]
			var heap := AmmoLook.pile(item, r, r.randi_range(16, 28))
			heap.set_meta("keep_apart", true)
			n.add_child(heap)
			var lid := box(Vector3.ZERO, Vector3(0.42, 0.04, 0.26), _m.darkwood, false)
			_add(n, lid, Vector3(0.35, 0.03, -0.2))
			lid.rotation = Vector3(0.12, r.randf() * TAU, 0.05)
			var bs := BoxShape3D.new()
			bs.size = Vector3(0.9, 0.3, 0.9)
			cs.shape = bs
			cs.position.y = 0.15
			body.collision_layer = 16
		"bone":
			_bones(n, Vector3.ZERO, r)
			_add(n, cyl(Vector3.ZERO, 0.12, 1.6, _m.bone, false, 0.05, 6), Vector3(0.4, 0.2, 0)).rotation.z = 1.2
			var bs := BoxShape3D.new()
			bs.size = Vector3(1.2, 0.5, 1.2)
			cs.shape = bs
			cs.position.y = 0.25
			body.collision_layer = 16
	body.collision_layer |= 16
	# All its pieces drawn as a few meshes, one for each look: a pile of rounds is otherwise fifty
	WBatch.flatten(n)
	var nk: Dictionary = NODE_KINDS[kind]
	nodes.append({"id": id, "kind": kind, "pos": p, "node": n, "body": body, "charges": int(nk.charges), "back": 0})
	personal_interactable(body, nk.prompt, func(): _gather(id), 1.6)
	body.set_meta("node", id)


func _gather(id: int) -> void:
	var nd: Dictionary = nodes[id]
	if nd.charges <= 0:
		return
	if player.mount:
		hud.notify("Get down from %s to gather." % mount_name())
		return
	shared("_rq_gather", [Net.me(), id])
	var last: bool = int(nd.charges) <= 1
	# The swing, then the blow lands a beat later: struck wood, stone, iron or leaf each sound of themselves
	sfx("swing", -10, null, randf_range(0.95, 1.1))
	if player.cam:
		var cam := player.cam
		var tw := create_tween()
		tw.tween_property(cam, "rotation:x", cam.rotation.x - 0.035, 0.08).set_ease(Tween.EASE_OUT)
		tw.tween_property(cam, "rotation:x", cam.rotation.x, 0.16).set_ease(Tween.EASE_IN_OUT)
	get_tree().create_timer(0.1, false).timeout.connect(func():
		if not is_instance_valid(self):
			return
		_gather_sound(str(nd.kind), nd.pos, last)
		player.shake(0.24 if last else 0.13)
		_gather_fx(nd, last))


## What a blow at each kind of node sounds like (and the last blow, heavier and lower).
const GATHER_SOUNDS := {"tree": [["chop", -3.0], ["carve", -9.0]], "rock": [["crumble", -3.0], ["thud", -8.0]], "salt": [["crumble", -4.0], ["hit_metal", -16.0]],
	"scrap": [["hit_metal", -6.0], ["thud", -12.0]], "ammo": [["hit_metal", -8.0], ["cloth", -10.0]], "herb": [["cloth", -6.0]], "bone": [["crumble", -6.0], ["thud", -12.0]]}
var gather_heard: Array = []   ## the sounds of the last blow (for the tests)

func _gather_sound(kind: String, at: Vector3, last: bool) -> void:
	gather_heard.clear()
	for snd in GATHER_SOUNDS.get(kind, [["carve", -6.0]]):
		gather_heard.append(snd[0])
		sfx(snd[0], float(snd[1]) + (3.0 if last else 0.0), at, randf_range(0.9, 1.1) * (0.82 if last else 1.0) * (1.35 if kind == "bone" else 1.0))


const CHIP_COLOURS := {"tree": Color(0.55, 0.4, 0.26), "rock": Color(0.5, 0.48, 0.45), "salt": Color(0.92, 0.92, 0.9),
	"scrap": Color(0.45, 0.3, 0.2), "herb": Color(0.6, 0.7, 0.45), "bone": Color(0.88, 0.85, 0.76), "ammo": Color(0.75, 0.6, 0.3)}
static var _chip_mats := {}
var gather_chips := 0   ## chips thrown so far (for the tests)

## What a blow at a node looks like: it shivers, and bits of it fly; the last blow throws more.
func _gather_fx(nd: Dictionary, last: bool) -> void:
	if Net.dedicated or not nd.node is Node3D or not is_instance_valid(nd.node):
		return
	var n: Node3D = nd.node
	var tw := create_tween()
	var r0 := n.rotation
	tw.tween_property(n, "rotation", r0 + Vector3(0.06, 0, -0.05), 0.05)
	tw.tween_property(n, "rotation", r0 + Vector3(-0.04, 0, 0.04), 0.06)
	tw.tween_property(n, "rotation", r0, 0.08)
	var to_me := player.global_position - n.global_position
	to_me.y = 0.0
	to_me = to_me.normalized() if to_me.length() > 0.1 else Vector3.FORWARD
	var kind := str(nd.kind)
	_gather_chips(kind, n.global_position + Vector3(0, 0.9 if kind == "tree" else 0.4, 0) + to_me * 0.4, to_me, last)


## Bits of what was struck fly from it toward the one who struck, and lie a moment on the ground.
func _gather_chips(kind: String, from: Vector3, to_me: Vector3, last: bool) -> void:
	if not _chip_mats.has(kind):
		var m := StandardMaterial3D.new()
		m.albedo_color = CHIP_COLOURS.get(kind, Color(0.5, 0.5, 0.5))
		m.roughness = 1.0
		_chip_mats[kind] = m
	for i in (14 if last else 6):
		var c := MeshInstance3D.new()
		var bm := BoxMesh.new()
		var sz := randf_range(0.05, 0.12)
		bm.size = Vector3(sz, sz * 0.6, sz * 1.3)
		c.mesh = bm
		c.material_override = _chip_mats[kind]
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(c)
		c.global_position = from
		gather_chips += 1
		var out := (to_me + Vector3(randf_range(-0.9, 0.9), 0, randf_range(-0.9, 0.9))).normalized() * randf_range(0.6, 1.6)
		var land := from + out
		land.y = terrain.height_at(land.x, land.z) + 0.03 if terrain else from.y - 0.4
		var up := from.lerp(land, 0.5) + Vector3(0, randf_range(0.3, 0.7), 0)
		var ct := create_tween()
		ct.tween_property(c, "global_position", up, 0.12).set_ease(Tween.EASE_OUT)
		ct.parallel().tween_property(c, "rotation", Vector3(randf() * 6, randf() * 6, randf() * 6), 0.3)
		ct.tween_property(c, "global_position", land, 0.16).set_ease(Tween.EASE_IN)
		ct.tween_interval(1.2)
		ct.tween_property(c, "scale", Vector3.ONE * 0.01, 0.3)
		ct.tween_callback(c.queue_free)


func _rq_gather(by: int, id: int) -> void:
	if not Net.authority() or id < 0 or id >= nodes.size():
		return
	var nd: Dictionary = nodes[id]
	if nd.charges <= 0:
		return
	var out: Array = []
	var rr := RandomNumberGenerator.new()
	rr.randomize()
	match nd.kind:
		"tree":
			out.append(["wood", rr.randi_range(3, 5)])
		"rock":
			out.append(["stone", rr.randi_range(3, 5)])
			if rr.randf() < 0.25:
				out.append(["salt", rr.randi_range(2, 5)])
		"scrap":
			out.append(["scrap", rr.randi_range(1, 3)])
			if rr.randf() < 0.4:
				out.append(["cloth", rr.randi_range(1, 2)])
			if rr.randf() < 0.3:
				var kind: String = ["shells", "shells", "rounds", "rounds", "rifle"][rr.randi_range(0, 4)]
				out.append([kind, rr.randi_range(2, 6) * (3 if kind == "rifle" else 1)])
			if rr.randf() < 0.08:
				out.append(["coin", 1])
		"salt":
			out.append(["salt", rr.randi_range(6, 12)])
		"herb":
			out.append(["herb", rr.randi_range(1, 3)])
			if land_at(nd.pos if nd.pos is Vector3 else Vector3(nd.pos.x, 0, nd.pos.y)) in ["ash", "basalt"] and rr.randf() < 0.4:
				out.append(["ash_moss", 1])   # it grows in ash
		"ammo":
			var item: String = AMMO_PILE_KINDS[id % AMMO_PILE_KINDS.size()]
			out.append([item, rr.randi_range(8, 16) * (2 if item == "rifle" else 1)])
		"bone":
			out.append(["bone", rr.randi_range(2, 4)])
			if rr.randf() < 0.2:
				out.append(["cloth", 1])
	var np: Vector3 = nd.pos if nd.pos is Vector3 else Vector3(nd.pos.x, 0, nd.pos.y)
	out.append_array(_land_finds(str(nd.kind), np, rr))
	shared("_w_node", [id, nd.charges - 1, day + 2])
	Net.call_peer(by, "_w_gathered", [id, out])


## What the land gives besides with a blow at a node of this kind here: heartwood in the forest,
## red iron in the dunes, and out past the sea the far land's own stuff (the trees of the woods too).
func _land_finds(kind: String, np: Vector3, rr: RandomNumberGenerator) -> Array:
	var out: Array = []
	var ls: Array = LAND_STUFF.get(land_at(np), [])
	if not ls.is_empty() and ls[0] == kind and rr.randf() < float(ls[2]):
		out.append([str(ORE_OF.get(ls[1], ls[1])), rr.randi_range(1, 2)])
	var leaf: Array = smokeways.land_leaf(kind, land_at(np), rr)   # each land's own wild leaf, now and then
	if not leaf.is_empty():
		out.append(leaf)
	# Out past the sea, the land's own stuff comes up with whatever else is taken
	var ff := far_find(np)
	if ff != "" and kind != "herb" and rr.randf() < 0.3:
		out.append([str(ORE_OF.get(ff, ff)), rr.randi_range(1, 2)])
	return out


## Iron comes out of the ground as ore, to be smelted at a furnace with charcoal (0.43). Chests, caravans,
## traders and tales still give the worked iron, so a pilgrim who finds it ready never needs a furnace.
const ORE_OF := {"red_iron": "red_ore", "ice_iron": "ice_ore"}


## A pilgrim's own hands, with the right tool, take twice as much.
func _w_gathered(id: int, out: Array) -> void:
	_take_gathered(str(nodes[id].kind), out)
	_gather_float(nodes[id], out)
	award("gather")
	quests.on_event("gathered", {})


## What a blow took, into the pack: doubled with the kind's tool in hand, then by skill, rules and wear.
func _take_gathered(kind: String, out: Array) -> void:
	var nk: Dictionary = NODE_KINDS[kind]
	if nk.tool != "" and inv.count(nk.tool) > 0:
		for it in out:
			if it[0] in ["wood", "stone", "salt"]:
				it[1] = int(it[1]) * 2
	var gm: float = skills.gather_mult() * WRules.yield_mult() * float(WArms.worn(arms).gather)
	if gm != 1.0:
		for it in out:
			if it[0] != "coin":
				it[1] = maxi(1, int(ceil(int(it[1]) * gm)))
	_w_give(out)


## What was taken rises off the node for a moment: "+4 Wood".
var gather_floats := 0   ## (for the tests)
func _gather_float(nd: Dictionary, out: Array) -> void:
	if Net.dedicated or out.is_empty() or (not nd.has("at") and (not nd.node is Node3D or not is_instance_valid(nd.node))):
		return
	var parts: Array = []
	for it in out:
		parts.append("+%d %s" % [int(it[1]), Items.iname(str(it[0]))])
	var l := Label3D.new()
	l.text = "  ".join(parts)
	l.font = load("res://assets/fonts/Marcellus-Regular.ttf")
	l.font_size = 30
	l.pixel_size = 0.004
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = Color(1.0, 0.9, 0.7)
	l.outline_size = 6
	l.outline_modulate = Color(0, 0, 0, 0.8)
	add_child(l)
	gather_floats += 1
	var at: Vector3 = nd.at if nd.has("at") else (nd.node as Node3D).global_position + Vector3(0, 1.8 if nd.kind == "tree" else 1.0, 0)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_property(l, "global_position", at + Vector3(0, 0.7, 0), 1.3).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 1.3).set_delay(0.5)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 1.3).set_delay(0.5)
	tw.tween_callback(l.queue_free)


## The last blow brings a node down before it is gone: a tree topples away from you, a rock sinks apart.
var gather_falls := 0   ## (for the tests)
func _node_fall(nd: Dictionary) -> void:
	var n: Node3D = nd.node
	if not n.has_meta("rest"):
		n.set_meta("rest", [n.rotation, n.scale, n.position])
	if Net.dedicated or not n.is_inside_tree() or player.global_position.distance_to(n.global_position) > 80.0:
		n.visible = false
		return
	gather_falls += 1
	var tw := n.create_tween()
	if nd.kind == "tree":
		var away := n.global_position - player.global_position
		away.y = 0
		away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
		var axis := Vector3.UP.cross(away).normalized()
		var r0 := n.global_basis
		tw.tween_method(func(t: float):
			if is_instance_valid(n):
				n.global_basis = Basis(axis, t * t * 1.45) * r0, 0.0, 1.0, 0.9)
		tw.tween_callback(func(): sfx("fall_heavy", -6, n.global_position))
		tw.tween_property(n, "scale", n.scale * 0.01, 0.35).set_delay(0.6)
	else:
		tw.tween_property(n, "scale", n.scale * Vector3(1.15, 0.2, 1.15), 0.4).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(n, "position", n.position - Vector3(0, 0.2, 0), 0.4)
		tw.tween_property(n, "scale", n.scale * 0.01, 0.25)
	tw.tween_callback(func():
		if is_instance_valid(n) and int(nd.charges) <= 0:
			n.visible = false)


func _w_node(id: int, charges: int, back: int) -> void:
	var nd: Dictionary = nodes[id]
	var was := int(nd.charges)
	nd.charges = charges
	nd.back = back
	if charges <= 0 and was > 0 and nd.node.visible:
		_node_fall(nd)
	else:
		if charges > 0 and nd.node.has_meta("rest"):
			var rest: Array = nd.node.get_meta("rest")
			nd.node.rotation = rest[0]
			nd.node.position = rest[2]
			nd.node.remove_meta("rest")
		nd.node.visible = charges > 0
	nd.body.collision_layer = (1 | 16) if charges > 0 and not nd.kind in ["herb", "bone", "ammo"] else (16 if charges > 0 else 0)
	if charges > 0 and charges < int(NODE_KINDS[nd.kind].charges):
		nd.node.scale = Vector3.ONE * (0.6 + 0.4 * charges / float(NODE_KINDS[nd.kind].charges))
	elif charges > 0:
		nd.node.scale = Vector3.ONE
	if nd.get("under", false):
		nd.node.visible = false   # under a pilgrim's building: not there while it stands (see built_over)
		nd.body.collision_layer = 0


## A blow at a standing tree of the woods (see WFell): the host takes it, everyone sees it.
func _rq_chop_tree(by: int, key: String, i: int) -> void:
	if Net.authority():
		woodcut.host_chop(by, key, i)


func _w_tree_cut(key: String, i: int, left: int, back: int) -> void:
	woodcut.set_blows(key, i, left, back)


## What one's own blow at a tree took (only ever from the host, to the one who struck).
func _tree_take(key: String, i: int, out: Array) -> void:
	woodcut.take(key, i, out)


var _tar_pools := 0
var _tar_at: Array = []   ## where each tar pool lies (rares keep off them, and a check reads them)
var _tar_ground := PackedVector3Array()   ## the points of the ground the tar is laid on (for the check)


## Small stones and dry scrub, for the look of the land only.
func _scatter_decor() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = world_seed + 3131
	var specs := [
		[SphereMesh.new(), _m.darkstone, 5000, Vector2(0.15, 0.6)],
		[CylinderMesh.new(), _m.darkwood, 2500, Vector2(0.4, 1.2)],
	]
	specs[0][0].radius = 0.5
	specs[0][0].height = 0.6
	specs[0][0].radial_segments = 6
	specs[0][0].rings = 3
	specs[1][0].top_radius = 0.0
	specs[1][0].bottom_radius = 0.04
	specs[1][0].height = 1.0
	specs[1][0].radial_segments = 3
	var tar: Array = []
	# Tar lies only where the ground is near level, and lies along it: none left floating flat over a slope
	var spots: Array = []
	for i in 6000:
		var x := r.randf_range(-950, 950) * WPlaces.K
		var z := r.randf_range(-950, 950) * WPlaces.K
		var sc := r.randf_range(1.5, 5.0)
		var turn := r.randf() * TAU
		var thin := r.randf_range(0.5, 1.0)
		if terrain.biome_name(x, z) != "marsh" or in_city(Vector2(x, z), sc + 2.0):
			continue
		var lo := INF
		var hi := -INF
		for k in 8:
			var a := TAU * k / 8.0
			var h := terrain.height_at(x + cos(a) * sc, z + sin(a) * sc)
			lo = minf(lo, h)
			hi = maxf(hi, h)
		if hi - lo > 0.25 * sc:
			continue   # too steep for a pool to lie in
		var n: Vector3 = terrain.normal_at(x, z)
		var tilt := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, turn).scaled(Vector3(sc, 1, sc * thin))
		var t := Transform3D(tilt, Vector3(x, terrain.height_at(x, z) + 0.03, z))
		var gap := 0.0
		for k in 8:
			var a := TAU * k / 8.0
			var e: Vector3 = t * Vector3(cos(a), 0, sin(a))
			gap = maxf(gap, absf(e.y - terrain.height_at(e.x, e.z)))
		if gap > 0.3:
			continue   # the ground bends under it: its rim would hang in the air or sink
		spots.append(t)
		tar.append(WLiquid.spot(Vector2(x, z), sc, turn, thin))
		if spots.size() >= 900:
			break
	_tar_pools = spots.size()
	_tar_at = spots
	_tar_ground = WLiquid.lay(self, terrain, tar, WLiquid.tar_mat())
	Stain.of(self)   # the stains' pictures are made ready now, not at the first blow
	for sp in specs:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = sp[0]
		mm.instance_count = sp[2]
		for i in mm.instance_count:
			var x := r.randf_range(-950, 950) * WPlaces.K
			var z := r.randf_range(-950, 950) * WPlaces.K
			var s := r.randf_range(sp[3].x, sp[3].y)
			var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(s, s * r.randf_range(0.5, 1.0), s))
			if sp[1] == _m.darkwood:
				b = Basis.from_euler(Vector3(r.randf_range(-0.6, 0.6), r.randf() * TAU, r.randf_range(-0.6, 0.6))).scaled(Vector3.ONE * s)
			mm.set_instance_transform(i, Transform3D(b, Vector3(x, terrain.height_at(x, z) - (60.0 if in_city(Vector2(x, z)) else 0.0), z)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = sp[1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	# The far reaches, a tile at a time so that only the near ones are drawn
	var fr := RandomNumberGenerator.new()
	fr.seed = world_seed + 3737
	var tile := 512.0
	var tn := int(WPlaces.SIZE / tile)
	for tj in tn:
		for ti in tn:
			var x0 := -WPlaces.HALF + ti * tile
			var z0 := -WPlaces.HALF + tj * tile
			for sp in specs:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = sp[0]
				var pts: Array = []
				for i in int(sp[2] * 0.07):
					var x := x0 + fr.randf() * tile
					var z := z0 + fr.randf() * tile
					if maxf(absf(x), absf(z)) > 955.0 * WPlaces.K and maxf(absf(x), absf(z)) < 1900.0 * WPlaces.K:
						pts.append(Vector2(x, z))
				if pts.is_empty():
					continue
				mm.instance_count = pts.size()
				for i in pts.size():
					var q: Vector2 = pts[i]
					var sc := fr.randf_range(sp[3].x, sp[3].y)
					var b := Basis(Vector3.UP, fr.randf() * TAU).scaled(Vector3(sc, sc * fr.randf_range(0.5, 1.0), sc))
					if sp[1] == _m.darkwood:
						b = Basis.from_euler(Vector3(fr.randf_range(-0.6, 0.6), fr.randf() * TAU, fr.randf_range(-0.6, 0.6))).scaled(Vector3.ONE * sc)
					mm.set_instance_transform(i, Transform3D(b, Vector3(q.x, terrain.height_at(q.x, q.y), q.y)))
				var mi := MultiMeshInstance3D.new()
				mi.multimesh = mm
				mi.material_override = sp[1]
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mi.visibility_range_end = 900.0
				add_child(mi)


# ================================================================== time, and the night

func _physics_process(delta: float) -> void:
	if WPerf.on:
		var t0 := Time.get_ticks_usec()
		_physics_ticks(delta)
		WPerf.took_over("world_physics", t0)
	else:
		_physics_ticks(delta)


func _physics_ticks(delta: float) -> void:
	super._physics_process(delta)
	if player == null or not ready_world:
		return
	clock += delta * 24.0 / DAY_SECONDS * (3.0 if player and player.on_break and not Net.online else 1.0)   # a smoke break, alone: the day goes by
	if clock >= 24.0:
		clock -= 24.0
		if Net.authority():
			day += 1
	_apply_time(false)
	if Net.authority():
		_world_tick(delta)
	_needs_tick(delta)
	_sea_tick(delta)
	_reveal_t -= delta
	if _reveal_t <= 0.0 and not Net.dedicated:
		_reveal_t = 0.5
		_reveal_around(player.global_position, 90.0)
		_visit_check()
		quests.refresh_hud()
		if _my_vote and player.global_position.distance_to(_vote_spot) > 8.0:
			vote_sleep(false)
			hud.notify("You left the fire. Your wish to sleep is withdrawn.")
		_smoke_tick()
		_crop_t -= 0.5
		if _crop_t <= 0.0:
			_crop_t = 5.0
			_rack_rain(5.0 * 24.0 / DAY_SECONDS)
			if flock:
				flock.tick()
				_dusk_scavenger()
			for pid in pieces:
				if pieces[pid].kind in ["planter", "rack", "smokehouse"] and pieces[pid].crop != "":
					_crop_look(pid)
				elif pieces[pid].kind in FIRE_KINDS:
					_fire_look(pid)
				elif pieces[pid].kind == "furnace":
					_furnace_look(pid)
	if downed and Net.online and not failing and not _pfail:
		if not wounds.stanched:   # (a friend can stop the bleeding: WWounds)
			_bleed_t -= delta
		# Holding jump gives up the wait and wakes at camp
		_give_up_t = _give_up_t + delta if Input.is_action_pressed("jump") else 0.0
		hud.set_banner("Unconscious" if wounds.stanched else "Unconscious   %d" % ceili(maxf(_bleed_t, 0.0)),
			("Your bleeding has stopped. " if wounds.stanched else "") + "A companion can raise you.   Hold [Space] to wake at camp" + (" (%d)" % ceili(1.5 - _give_up_t) if _give_up_t > 0.0 else ""))
		if _bleed_t <= 0.0:
			hud.set_banner("", "")
			_perish("You bled out in the dust before anyone could raise you.")
		elif _give_up_t >= 1.5:
			hud.set_banner("", "")
			_perish("You let go, and the dust took you.")
	elif _banner_on and not _pfail:
		hud.set_banner("", "")
	_banner_on = downed or _pfail
	_save_t -= delta
	if _save_soon >= 0.0:
		_save_soon -= delta
	if _save_task >= 0 and WorkerThreadPool.is_task_completed(_save_task):
		_save_wait()
	if _save_t <= 0.0 or (_save_soon >= 0.0 and _save_soon <= 0.0):
		save_all(true)
	if _char_soon >= 0.0:
		_char_soon -= delta
		if _char_soon < 0.0:
			save_char_now()


var _char_soon := -1.0

var _safe_spots: Array = []   ## where this pilgrim last stood on open ground, every few seconds, newest last
var _footing_t := 0.0
var _under_t := 0.0

## Fallen through the ground (or out of the world): set back on top of it. Also keeps a short trail
## of good footing, for "I'm stuck" in the pause menu.
func _stuck_tick(delta: float) -> void:
	if not ready_world or not is_instance_valid(player) or not player.is_inside_tree() or terrain == null:
		return
	var p: Vector3 = player.global_position
	var ground: float = terrain.height_at(p.x, p.z)
	var below: bool = (p.y < ground - 3.0 and not (hall and hall.inside(p))) or p.y < -400.0
	if below and player.vessel == null and player.mount == null:
		_under_t += delta
		if _under_t > 1.5:
			_under_t = 0.0
			unstick(true)
		return
	_under_t = 0.0
	_footing_t -= delta
	if _footing_t <= 0.0 and player.is_on_floor() and absf(p.y - ground) < 2.5 and not terrain.is_water(p.x, p.z, 0.3) and not (hall and hall.inside(p)):
		_footing_t = 3.0
		_safe_spots.append(p)
		if _safe_spots.size() > 6:
			_safe_spots.pop_front()


## Where this pilgrim may honestly be kept: never a spot under the ground.
func safe_keep_pos() -> Vector3:
	var p: Vector3 = player.global_position if player.is_inside_tree() else player.position
	if not p.is_finite():   # a body thrown out of the world by the physics: never keep it there, or every load wakes in nowhere
		return _safe_spots[-1] if not _safe_spots.is_empty() else respawn_point()
	if terrain and p.y < terrain.height_at(p.x, p.z) - 3.0 and not (hall and hall.inside(p)) and not _safe_spots.is_empty():
		return _safe_spots[-1]
	return p


## "I'm stuck" from the pause menu (polish, AUDIT 6): not while a fight is on you or a flame is being kept near
## (it was a free escape from a vigil or a foe), once a minute at most, and off any boat seat or cat first. Returns
## what was said.
const UNSTICK_EVERY := 60.0
const UNSTICK_FIGHT := 30.0
var _unstick_at := -1000.0

func ask_unstick() -> String:
	var now := Time.get_ticks_msec() / 1000.0
	var p: Vector3 = player.global_position
	var why := ""
	if now - _unstick_at < UNSTICK_EVERY:
		why = "You only just found your feet. Try to walk out first (%d s)." % int(ceil(UNSTICK_EVERY - (now - _unstick_at)))
	elif enemies.any(func(e): return is_instance_valid(e) and e.is_alive() and e.mind == "hunt" and e.global_position.distance_to(p) < UNSTICK_FIGHT):
		why = "Not with something hunting you. Deal with it, or run."
	else:
		for i in vigils:
			if int(i) < beacon_nodes.size() and (beacon_nodes[int(i)].pos as Vector3).distance_to(p) < 60.0:
				why = "Not while the flame is being kept. Stay with it."
				break
	if why != "":
		hud.notify(why)
		return why
	_unstick_at = now
	if player.vessel != null:
		_leave_boat(player.vessel)
	if player.mount != null:
		dismount()
	unstick(false)
	return ""


## Sets the pilgrim back on good ground: straight up onto the surface when under it, or else back to
## where they last stood freely (a few seconds ago), or the nearest town if there is no such place.
func unstick(fell_through := false) -> void:
	var p: Vector3 = player.global_position
	var to := Vector3.INF
	if fell_through and p.y > -400.0:
		to = Vector3(p.x, terrain.height_at(p.x, p.z) + 1.5, p.z)
	else:
		for i in range(_safe_spots.size() - 1, -1, -1):
			if (_safe_spots[i] as Vector3).distance_to(p) > 4.0:
				to = _safe_spots[i] + Vector3(0, 1.0, 0)
				break
	if to == Vector3.INF:
		var best := "cinderwick"
		var bd := INF
		for k in WPlaces.SETTLEMENTS:
			var d := Vector2(p.x, p.z).distance_to(WPlaces.spos(k))
			if d < bd:
				bd = d
				best = k
		var c := gpos(WPlaces.spos(best))
		to = c + Vector3(6, 1.5, 6)
	player.place(to, player.yaw)
	hud.notify("You climb back onto firm ground.")

## Things moved between this pilgrim's pack and the world (a chest, a gift): the pack is written at
## once, so a crash on either side cannot lose them or leave a copy behind.
func char_save_soon() -> void:
	if _char_soon < 0.0:
		_char_soon = 0.3


func save_char_now() -> void:
	_char_soon = -1.0
	if world_uid == "" or not is_instance_valid(player) or Net.dedicated or _pfail or _refuse != "":
		return
	_save_wait()
	DirAccess.make_dir_recursive_absolute("user://wasteland")
	Game.write_safe(_char_path(), var_to_str(char_data()))


var _drown_t := 0.0
var _foe_sea_t := 1.0



var _serpent_t := 10.0


## Far out on open water, something may come up after a boat (or a swimmer).
func _serpent_watch() -> void:
	if enemies.any(func(e): return is_instance_valid(e) and e.is_alive() and e.kind == "serpent"):
		return
	for t in targets():
		var p: Vector3 = t.global_position
		if not terrain.is_water(p.x, p.z, 4.0) or sea.open_water(p, 240.0) < 160.0 or (lights and lights.lane_safe(p)):
			continue
		if p.y > WIsles.SEA_Y + 12.0:
			continue   # aloft in the Rag-Bag: the Grey Wyrm cannot reach the air
		if randf() > 0.15:
			continue
		var a := randf() * TAU
		var at := p + Vector3(cos(a), 0, sin(a)) * randf_range(28.0, 40.0)
		at.y = WIsles.SEA_Y + 0.3
		if not terrain.is_water(at.x, at.z, 3.0):
			continue
		var e := spawn_at("serpent", at)
		if e:
			e.set_meta("raid", true)
			shared("_w_note", ["Something moves under the water."])
			sfx("horror_deep", -4, at, 0.7)
		return


## The sea: where its surface lies under you, a swimmer who has spent their breath, and foes
## that follow too far into deep water.
func _sea_tick(delta: float) -> void:
	var p := player.global_position
	player.water_y = sea.surface(p.x, p.z) if terrain.is_water(p.x, p.z, 1.0) else -INF
	if player.swimming and player.stamina <= 0.0 and not downed and not Net.dedicated and power_k("tar") < 1.0:
		_drown_t -= delta
		if _drown_t <= 0.0:
			_drown_t = 1.0
			hud.notify("You are drowning. Get to shore.")
		player.health = maxf(1.0, player.health - 7.0 * delta * (1.0 - 0.5 * power_k("tar")))
		hud.set_health(player.health / player.max_health, true)
		_regen_wait = maxf(_regen_wait, 3.0)
		if player.health <= 1.0:
			player.dodge_t = 0.0
			damage_player(9999.0, p)
	if Net.authority():
		_foe_sea_t -= delta
		if _foe_sea_t <= 0.0:
			_foe_sea_t = 1.0
			for e in enemies:
				if not is_instance_valid(e) or not e.is_alive():
					continue
				if e.walks() and e.global_position.y < WIsles.SEA_Y - 2.0 and terrain.is_water(e.global_position.x, e.global_position.z, 2.0):
					e.die(false)
				elif e.kind in ["serpent", "lampeater"] and not terrain.is_water(e.global_position.x, e.global_position.z, 1.5):
					e.die(false)   # it will not follow onto land; it sinks back
			if deep:
				deep.host_tick(1.0)
			if isle_folk:
				isle_folk.host_tick(1.0)
			if heralds:
				heralds.host_tick(1.0)
			if open_sea:
				open_sea.host_tick(1.0)
			if kraken:
				kraken.host_tick()
			if lights:
				lights.host_tick()
			if events:
				events.host_tick(1.0)
			if wanted:
				wanted.host_tick(1.0)
			if festivals:
				festivals.host_tick(1.0)
			if towns:
				towns.host_caravan(1.0)
			if wardens:
				wardens.host_tick(1.0)   # Varro's Second Patrol and its ambush
			if quiet_choir:
				quiet_choir.host_tick(1.0)   # the Quiet Choir, roused
			if lampless:
				lampless.host_tick(1.0)   # the Lampless, roused
			if ninth_bands:
				ninth_bands.host_tick(1.0)   # the Ninth's men on the Far Shores
			if post:
				post.host_tick(1.0)
				towns.host_wall(1.0)
				towns.host_pit(1.0)
			quests.keep_tick()
			if afterward:
				afterward.host_tick(1.0)
			_ember_tick(1.0)
			_coal_pursuit_tick(1.0)
			_serpent_t -= 1.0
			if _serpent_t <= 0.0:
				_serpent_t = 10.0
				_serpent_watch()


func _world_tick(delta: float) -> void:
	_end_vote_tick(delta)
	scars.guard_tick(delta)
	_sync_t -= delta
	if _sync_t <= 0.0 and Net.online:
		_sync_t = 10.0
		shared("_w_clock", [clock, day, nights])
	var is_night := clock >= weather.dusk() or clock < weather.dawn()
	if sea:
		weather.host_tick(delta)
	if is_night != night:
		if not is_night and festivals:
			festivals.plan_ahead(day)   # named (and told to all) before the dawn's word, which says it
		shared("_w_nightfall" if is_night else "_w_dawn", [day])
	if not vigils.is_empty():
		_vigil_tick(delta)
	if not bowl_vigils.is_empty():
		_bowl_tick(delta)
	if trials and not trials.runs.is_empty():
		trials.host_tick(delta)
	if night:
		_round_tick(delta)
		prowl.host_tick(delta)
	else:
		_day_t -= delta
		if _day_t <= 0.0:
			_day_t = 6.0
			_day_watch()
	_regrow_tick(delta)
	if hall:
		hall.host_tick(delta)
	if vaults:
		vaults.host_tick(delta)
	_band_t -= delta
	if _band_t <= 0.0:
		_band_t = 10.0
		_bands_tick()
		town_roads._pleas_tick()
	_squad_t -= delta
	if _squad_t <= 0.0 and Net.online:
		_squad_t = SQUAD_STEP
		var pos := {}
		if not Net.dedicated and is_instance_valid(player):
			pos[Net.me()] = player.global_position
		for id in avatars:
			if is_instance_valid(avatars[id]) and Net.players.has(id):
				pos[id] = avatars[id].global_position
		if squads_step(pos, SQUAD_STEP):
			shared("_w_squads", [squads])
	_quest_t -= delta
	if _quest_t <= 0.0:
		_quest_t = 5.0
		_quest_foes()
	_safe_t -= delta
	if _safe_t <= 0.0:
		_safe_t = 2.0
		_keep_safe()
	_spikes(delta)
	_lair_tick()
	_beast_tick(delta)


func _w_weather(k: String, secs: float, ang: float) -> void:
	weather.set_kind(k, secs, ang)


func _w_wind(ang: float) -> void:
	if sea:
		sea.wind_ang = ang


## A fire burning close by: a lit campfire, stove, cooking station or torch, or a town's hearths.
func near_fire(at: Vector3, reach := 8.0) -> bool:
	if settlement_at(at, 0.0) != "":
		return true
	var r2 := reach + (WCalendar.COAL_REACH if WCalendar.coal(self) else 0.0)   # (a coal from the Blink: warmer for a year)
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind in FIRE_KINDS and burning(pid) and pc.pos.distance_to(at) < r2:
			return true
	return false


func _w_clock(c: float, d: int, n: int) -> void:
	if Net.authority():
		return
	if absf(wrapf(c - clock, -12.0, 12.0)) > 0.05:   # across midnight, the two clocks are a moment apart, not a day
		clock = c
	day = d
	nights = n


## Some nights have a name and a nature of their own. Hold until dawn without falling, and the
## morning gives something for it. Every pilgrim works out the same night from the world and its count.
const NIGHT_THEMES := {
	"screaming": {"name": "The Screaming Night", "text": "Box cats run in packs tonight. Hold until dawn.", "many": 1.0, "gives": [["fittings_fine", 2], ["meat", 3]]},
	"long": {"name": "The Long Dark", "text": "More enemies come tonight than any night before. Hold until dawn.", "many": 1.4, "gives": [["fittings_rare", 1], ["salt", 40]]},
	"hunt": {"name": "The Hunter's Moon", "text": "Stronger enemies walk among the rest tonight. Hold until dawn.", "many": 1.0, "gives": [["tempered", 2], ["clockwork", 1]]},
	"quiet": {"name": "A Quiet Night", "text": "Few walk tonight. Rest, or build.", "many": 0.5, "gives": []},
	# A Far Shore's own nights: only that land's forms come, and only when the camp is on it ("land")
	"rime": {"name": "Rime Night", "land": "frost", "text": "The fog comes in off the ice, and the rime-walkers walk in it. Hold until dawn.", "many": 1.1,
		"forms": ["rime_walker", "rime_walker", "rime_walker", "geyser_wight", "rime_bones", "raven_mask"], "gives": [["ice_iron", 2], ["fittings_fine", 1]]},
	"red_noon": {"name": "Red Noon Night", "land": "sun", "text": "The dust choir sings all night, and the striders come to the song. Hold until dawn.", "many": 1.1,
		"forms": ["dust_choir", "dust_choir", "canyon_strider", "canyon_strider", "glass_husk"], "gives": [["sunglass", 2], ["fittings_fine", 1]]},
	"riders": {"name": "Riders' Night", "land": "steppe", "text": "The ghost herd runs tonight, and the stalkers run with it. Hold until dawn.", "many": 1.1,
		"forms": ["grass_stalker", "grass_stalker", "herd_ghost", "herd_ghost", "mound_guard"], "gives": [["steppe_horn", 2], ["fittings_fine", 1]]},
	# The home lands' own, from the seventh night to the thirtieth ("home"): out in the waste, not near the start
	"pilgrims_night": {"name": "The Pilgrims' Night", "home": true, "text": "The hollow dead walk the old pilgrim road tonight. Hold until dawn.", "many": 1.0,
		"forms": ["hollow", "hollow", "hollow", "vigil", "mourner"], "gives": [["bone", 8], ["fittings_fine", 1]]},
	"bell": {"name": "The Bell Night", "home": true, "text": "A bell rings in the waste all night. The howlers come to it. Hold until dawn.", "many": 1.0,
		"forms": ["howler", "howler", "dirge_howler", "deacon", "vigil"], "gives": [["coin", 3], ["tempered", 1]]},
}
## The four nights every land may have, in the order they were always drawn (so a world's nights stay as they were).
const BASE_NIGHTS := ["screaming", "long", "hunt", "quiet"]
const LAND_NIGHT := 0.5     ## of the named nights with the camp on a Far Shore: that shore's own
const HOME_NIGHT := 0.3     ## of the named nights with the camp in the home lands, nights 7 to 30: a home one
const HOME_NIGHTS := ["pilgrims_night", "bell"]
const HOME_FROM := 7
const HOME_TO := 30
var night_theme := ""
var _fell_tonight := false
var _falls_tonight := 0   ## host: how many of the fellowship fell this night


func _w_fell(_by: int) -> void:
	if smokeways:
		smokeways.on_fell(_by)
	if night:
		_falls_tonight += 1


## The night director: how hard the waves press, from the beacons lit (each makes the dark angrier)
## and how the fellowship has been faring (falls ease the next nights; nights held build it back up).
func night_press() -> float:
	return (1.0 + 0.05 * lit.size()) * (1.0 - float(flags.get("ease", 0.0)))


func _director_dawn() -> void:
	var e := float(flags.get("ease", 0.0))
	e = e + 0.12 if _falls_tonight > 0 else e - 0.05
	flags["ease"] = clampf(e, 0.0, 0.3)
	_falls_tonight = 0

## land: where the camp is (land_at); "?" asks camp_land(). The plain nights and the four old ones fall as they always
## did; a named night may then be the camp's land's own instead.
func night_theme_for(n: int, land := "?") -> String:
	if n < 3 or great_night(n):
		return ""   # the first nights are plain, and the great raid is its own
	var rr := RandomNumberGenerator.new()
	rr.seed = hash([world_seed, n, "night"])
	if rr.randf() < float(WRules.pace()[2]) and not WRules.sworn("vow_hunted"):
		return ""
	var base: String = BASE_NIGHTS[rr.randi_range(0, BASE_NIGHTS.size() - 1)]
	if land == "?":
		land = camp_land()
	var r2 := rr.randf()
	if land in FAR_SHORE_LANDS:
		for k in NIGHT_THEMES:
			if str(NIGHT_THEMES[k].get("land", "")) == land and r2 < LAND_NIGHT:
				return k
	elif BIOME_FORMS.has(land) and n >= HOME_FROM and n <= HOME_TO and r2 < HOME_NIGHT:
		return HOME_NIGHTS[rr.randi_range(0, HOME_NIGHTS.size() - 1)]
	return base


## The land the camp stands on tonight: the nearest lit campfire to this pilgrim (within 150 m), else where it stands.
func camp_land() -> String:
	if player == null or terrain == null:
		return ""
	var at := player.global_position
	var g := great_spot(at)
	return land_at(g if g != Vector3.INF else at)


## The forms a named night of its own sends at p (empty: the land's usual). A shore's night only on its shore; a
## home night only in the home lands, out of the gentle ground.
func theme_forms_at(p: Vector3) -> Array:
	var nt: Dictionary = NIGHT_THEMES.get(night_theme, {})
	if not nt.has("forms"):
		return []
	var land := land_at(p)
	if nt.has("land"):
		return nt.forms if land == str(nt.land) else []
	if not BIOME_FORMS.has(land) or gentle_at(p) or tier_at(p) < 2:
		return []
	return nt.forms


## A band of a named night's own forms: one heavy at its head when there is one, and two to four more.
func _theme_band(tf: Array) -> Array:
	var leads: Array = tf.filter(func(k): return float(_form_spec(k).get("hp", 0.0)) >= 120.0)
	var out: Array = [leads[randi() % leads.size()]] if not leads.is_empty() else []
	for i in randi_range(2, 4):
		out.append(tf[randi() % tf.size()])
	return out


func _w_nightfall(_d: int) -> void:
	night = true
	_wave_t = 25.0
	_round_n = 0
	_round_live = false
	_round_foes.clear()
	prowl.nightfall()
	night_theme = night_theme_for(nights + 1)
	_fell_tonight = false
	_falls_tonight = 0
	WPlaylog.note("Night %d falls%s" % [nights + 1, (" (" + str(NIGHT_THEMES[night_theme].name) + ")") if night_theme != "" else ""])
	if night_theme != "":
		var nt: Dictionary = NIGHT_THEMES[night_theme]
		get_tree().create_timer(3.0, false).timeout.connect(func():
			if is_instance_valid(self) and night:
				hud.title_card("", nt.name)
				hud.notify(nt.text)
				if night_theme == "bell":
					sfx("bell", -6, null, 0.7))
	if Net.authority():
		if great_night(nights + 1) and not flags.get("ending", "") in ["writer", "unlit"]:
			get_tree().create_timer(20.0, false).timeout.connect(func():
				if is_instance_valid(self) and night:
					_great_raid())
		else:
			get_tree().create_timer(randf_range(40.0, 160.0), false).timeout.connect(func():
				if is_instance_valid(self) and night:
					_maybe_raid())
	sfx("drone", -6)
	hud.say("The sun goes down behind the ridges. Night comes to the waste, and the forms come with it.", 6.0)
	_w_stage("dread")
	scars.on_nightfall()
	if Net.authority():
		scars.dusk_graves()   # (0.42) graves left out lose a share to the scavengers
	if WCrowd.describe(self) != "":
		hud.notify(WCrowd.describe(self))
	quests.on_event("nightfall", {})


func _w_dawn(d: int) -> void:
	night = false
	if Net.authority():
		_roam_great.call_deferred()
		if towns:
			towns.dawn_wall()
	bulwark_spent = false
	quick_camp_spent = false
	day = d
	nights += 1
	smokeways.on_dawn(nights)
	raiding.clear()
	sleep_votes.clear()
	_my_vote = false
	sfx("choir", -10)
	hud.say("Dawn. You have lived through %s." % _nth_night(nights), 5.0)
	if feast_town(d) != "":
		var ft := feast_town(d)
		reveal_place(WPlaces.spos(ft), 80.0)
		get_tree().create_timer(6.0, false).timeout.connect(func():
			if is_instance_valid(hud):
				hud.notify("Today is a feast day in %s. Come by day: food, salt and cheap trade." % WPlaces.SETTLEMENTS[ft].name))
	if night_theme != "" and not Net.dedicated:
		var nt: Dictionary = NIGHT_THEMES[night_theme]
		if not _fell_tonight and not nt.gives.is_empty():
			give(nt.gives)
			if WRules.sworn("vow_hunted"):
				give(nt.gives)   # the Vow of the Hunted: its dawn gives twice
			hud.notify("You held through %s." % nt.name)
		elif _fell_tonight and not nt.gives.is_empty():
			hud.notify("%s is over. You fell in it, so it gives you nothing." % nt.name)
	night_theme = ""
	if Net.authority() and festivals:
		festivals.plan_ahead(d)
	if d > 1 and WWeather.season_of(d) != WWeather.season_of(d - 1):
		var se: Dictionary = WWeather.SEASONS[WWeather.season_of(d)]
		hud.title_card("", se.name)
		hud.notify(se.text)
		if festivals and festivals.today_line() != "":
			hud.notify(festivals.today_line())
	elif season_ahead(d) != "":
		if festivals and festivals.ahead_line(d) != "":
			festivals._told = d + 1
		hud.notify(season_ahead(d))
	if d >= WWeather.SEASON_DAYS:
		_w_stage("seasons")
	if Net.authority():
		_director_dawn()
		_great_dawn()
		for e in enemies:
			if is_instance_valid(e) and e.is_alive():
				e.die(false)
		_dawn_world()
	town_roads._safety_dawn()
	births.dawn()
	_kit_dawn()
	_rivals_dawn()
	_great_warning()
	quests.on_event("dawn", {})
	award("dawn")
	save_all()


## Said at dawn on the last day of a season: what the next one brings, so there is a day to prepare.
func season_ahead(d: int) -> String:
	if WWeather.season_of(d + 1) == WWeather.season_of(d):
		return ""
	var fest: String = festivals.ahead_line(d) if festivals else ""
	return str(WWeather.SEASONS[WWeather.season_of(d + 1)].get("ahead", "")) + (" " + fest if fest != "" else "")


func _nth_night(n: int) -> String:
	var words := ["", "the first night", "the second night", "the third night", "the fourth night", "the fifth night", "the sixth night", "the seventh night"]
	return words[n] if n < words.size() else "%d nights" % n


var _regrow_t := 20.0
const REGROW_CHANCE := 0.04   ## each 20 s, the chance a gathered tree, rock or heap gets one share back


## What is taken from the land slowly comes back, here and there, a share at a time: never under
## someone's nose, so a picked-over place fills again while you are away.
func _regrow_tick(delta: float) -> void:
	_regrow_t -= delta
	if _regrow_t > 0.0 or not Net.authority():
		return
	_regrow_t = 20.0
	var tg := targets()
	for nd in nodes:
		var full := int(NODE_KINDS[nd.kind].charges)
		if int(nd.charges) >= full or randf() >= REGROW_CHANCE:
			continue
		var np: Vector3 = nd.pos if nd.pos is Vector3 else Vector3(nd.pos.x, 0, nd.pos.y)
		var seen := false
		for t in tg:
			if t.global_position.distance_squared_to(np) < 400.0:
				seen = true
				break
		if not seen:
			shared("_w_node", [nd.id, int(nd.charges) + 1, int(nd.back)])


## At dawn what was taken from the land begins to come back, and the people have new work.
func _dawn_world() -> void:
	for nd in nodes:
		if nd.charges <= 0 and day >= int(nd.back):
			shared("_w_node", [nd.id, int(NODE_KINDS[nd.kind].charges), 0])
	woodcut.dawn()
	quests.refresh_offers()
	settlers.host_dawn()
	_age_satchels()


func _w_kraken_down(d: int) -> void:
	kraken.fallen(d)


# The ninth vigil's shared doings (see WMouth)
func _w_mouth_rise(at: Vector3) -> void:
	finale.rise_fx(at)


func _w_mouth_down(at: Vector3) -> void:
	finale.fall(at)


func _w_smother(state: int, from: Vector3, to: Vector3, secs: float) -> void:
	finale.smother_fx(state, from, to, secs)


func _w_gallow_shot(from: Vector3, to: Vector3) -> void:
	finale.shot_fx(from, to)


func _w_boss_last(b: String) -> void:
	if b == "boss_mouth" and not Net.dedicated and hud:
		hud.alert_banner("The Voice Below is failing", "It throws all it has left at the flame. Hold on.")


## Host: a smother of the Voice Below landed on the ninth bowl.
func mouth_smothered() -> void:
	if Net.authority():
		finale.smothered()


## Put out for Ruth: the beacon goes dark, and the pact is made.
func _w_beacon_out(i: int) -> void:
	lit.erase(i)
	_light_beacon(i, false)
	flags["unlit_pact"] = true
	WNews.note(self, "dark")
	if not Net.dedicated and player.global_position.distance_to(beacon_nodes[i].pos) < 200.0:
		hud.say("%s goes dark. Somewhere in the Dead Forest, someone lets out a breath." % WPlaces.BEACONS[i].name, 6.0)
	if ready_world:
		autosave_soon(2.0)


func _w_spirit(peer: int, id: String, on: bool) -> void:
	spirits.show(peer, id, on)


func _w_settler(s: Dictionary) -> void:
	settlers.add(s)
	# Each trade brings its know-how: the fellowship learns a recipe the first time one of its kind settles
	var book: String = WSettlers.TEACHES.get(str(s.job), "")
	var taught := book != "" and not flags.has(book)
	if taught:
		flags[book] = true
	if not Net.dedicated and pieces.has(int(s.fire)) and player and player.global_position.distance_to(pieces[int(s.fire)].pos) < 200.0:
		hud.notify("A wanderer, %s, has come to stay at your fire. A %s." % [s.name, WSettlers.JOBS[s.job].name])
		if taught:
			hud.notify("%s teaches you what is in %s." % [s.name, Items.iname(book)])


## A settler's favour asked, or done (WSettlers.on_favour; WQuests.FAVOURS).
func _w_settler_favour(id: int, what: String) -> void:
	var s: Dictionary = settlers.on_favour(id, what)
	if s.is_empty() or Net.dedicated or not pieces.has(int(s.fire)) or player == null or player.global_position.distance_to(pieces[int(s.fire)].pos) > 200.0:
		return
	if what == "ask":
		hud.notify(settlers.favour_text(s))
	else:
		hud.notify("%s: \"%s\" A fitting and %d coin are in the chest." % [s.name, str(WQuests.FAVOURS[s.job].thanks), int(WSettlers.FAVOUR_PAY[1][1])])
		WPlaylog.note("A settler's favour done: the %s" % WSettlers.JOBS[s.job].name)


## The host's tally of a dawn at the fires: everyone keeps it for their Ledger Board.
func _w_ledger(d: int, lines: Array) -> void:
	ledger = {"day": d, "lines": lines.filter(func(l): return l is String)}
	if is_instance_valid(ui):
		ui.ledger_changed()


## The well: a long drink, and your breath back.
func drink_well() -> void:
	if player == null:
		return
	player.stamina = player.stamina_max
	sfx("drink", -6)
	hud.notify("Cold water from deep down. Your breath comes back.")


## A cat already lying in a Cat Basket is within this of it: there is room for one
const BASKET_ONE := 1.2

## Another tame cat standing at a place (within r of it, on the ground): your other cat, or a friend's left
## waiting there (a cat under its rider and a stray do not count). Null when there is none. A Cat Wheel and a
## Cat Basket hold one cat each.
func cat_in(at: Vector3, r: float, but: WCat = null) -> WCat:
	var cats: Array = [cat, kit]
	for id in avatars:
		var a = avatars[id]
		if is_instance_valid(a):
			cats.append(a.get("_cat"))
			cats.append(a.get("_kit"))
	for c in cats:
		if c == null or not is_instance_valid(c) or c == but or c.wild or c.ridden or not c.is_inside_tree():
			continue
		if Vector2(c.global_position.x - at.x, c.global_position.z - at.z).length() < r:
			return c
	return null


## A cat by its name, or a friend's by theirs.
func _cat_called(c: WCat) -> String:
	if c == cat or c == kit:
		return c.cat_name
	for id in avatars:
		var a = avatars[id]
		if is_instance_valid(a) and (a.get("_cat") == c or a.get("_kit") == c):
			return "%s's cat" % Net.name_of(int(id))
	return "Another cat"


## The cat basket: your cat goes and lies in it, and mends there (WCat._process).
func cat_to_basket(pid: int) -> void:
	if cat == null or not is_instance_valid(cat) or not pieces.has(pid):
		hud.notify("You have no cat to send to it yet.")
		return
	if cat.ridden:
		hud.notify("Get down first.")
		return
	var other := cat_in(pieces[pid].pos, BASKET_ONE, cat)
	if other != null:
		hud.notify("%s is already curled up in that basket. There is room for one cat." % _cat_called(other))
		return
	cat.global_position = pieces[pid].pos + Vector3(0, 0.1, 0)
	cat._call = false   # (it stays where it is put, as a cat does)
	hud.notify("%s curls up in the basket." % cat.cat_name)
	autosave_soon(2.0)


## The cat wheel: your cat steps into the drum and runs in it while it is fed, and its breath grows deeper
## (WCat._wheel). It stays in until you whistle for it or ride it.
func cat_to_wheel(pid: int) -> void:
	if cat == null or not is_instance_valid(cat) or not pieces.has(pid):
		hud.notify("You have no cat to set running in it yet.")
		return
	if cat.ridden:
		hud.notify("Get down first.")
		return
	if cat.young():
		hud.notify("%s is too small for the wheel yet." % cat.cat_name)
		return
	var pc: Dictionary = pieces[pid]
	var other := cat_in(pc.pos, WBuilder.WHEEL_NEAR, cat)
	if other != null:
		hud.notify("%s is already in that wheel. There is room for one cat." % _cat_called(other))
		return
	cat.global_position = pc.pos + Vector3(0, WBuilder.WHEEL_AXLE - WBuilder.WHEEL_R + 0.04, 0)
	cat.rotation.y = float(pc.yaw)
	cat._call = false
	cat.wheel_pid = pid
	cat.wheel_run = false
	cat._wheel_ok_t = 0.0
	if cat.fit >= WCat.FIT_MAX:
		hud.notify("%s runs, but its breath is as deep as running will make it." % cat.cat_name)
	elif cat.fed_left() <= 0.0:
		hud.notify("%s sits in the wheel and looks at you. It is hungry: feed it meat and it will run." % cat.cat_name)
	else:
		hud.notify("%s steps into the wheel. It will run until it is winded, rest, and run again." % cat.cat_name)
	autosave_soon(2.0)


func _w_settler_paid(id: int, pay: String, n: int, next: Array) -> void:
	for s in settlers.list:
		if int(s.id) == id:
			if pay != "" and not Net.dedicated and pieces.has(int(s.fire)) and player and player.global_position.distance_to(pieces[int(s.fire)].pos) < 200.0:
				hud.notify("%s took what they asked for and left %d %s in the chest." % [s.name, n, Items.iname(pay).to_lower()])
			s.want = next
			return


## Children in the towns (see WBirths): the host's count at dawn, a birth, a name, and a pilgrim's answer.
func _w_births_all(d: Dictionary) -> void:
	if not Net.authority():
		births.from_data(d)


func _w_child_born(c: Dictionary, ask: bool) -> void:
	births.on_born(c, ask)


func _w_child_named(id: int, n: String, by: String) -> void:
	births.on_named(id, n, by)


func _rq_child_name(by: int, id: int, n: String) -> void:
	births.ask_name(by, id, n)


func _w_settler_gone(id: int, why: String) -> void:
	settlers.remove(id)
	if not Net.dedicated:
		hud.notify(why)


# ================================================================== growing

## Gives this survivor experience for a deed (see WSkills.XP).
const LOG_GOALS := {"kill_elite": "an elite felled", "kill_boss": "a great one felled", "step": "a quest step done",
	"step_main": "a step of the main road done", "quest": "a quest finished", "beacon": "a beacon lit", "dawn": "a night lived through",
	"settlement": "a settlement found", "ruin": "a ruin found", "biome": "a new land seen", "festival": "a festival kept"}


## A trace on an isle looked at: its line, and the first time, a little learning and a count.
func _trace_seen(id: String, isle: String, line: String) -> void:
	hud.say(line, 6.0)
	if traces_seen.has(id):
		return
	traces_seen[id] = true
	award("ruin", 0.6)
	var key := id.get_slice("_", 0)
	var n := 0
	for k in traces_seen:
		if str(k).begins_with(key + "_"):
			n += 1
	var all: int = WIsleLife.TRACES.get(key, []).size()
	hud.notify("Traces found on %s: %d of %d" % [isle, n, all])
	if n == all:
		give([["coin", 25]])
		hud.notify("You have found every trace on %s." % isle)


func award(kind: String, mult := 1.0) -> void:
	if guide:
		guide.event(kind)
	if LOG_GOALS.has(kind) and not _pfail:
		WPlaylog.goal(kind, LOG_GOALS[kind])
	if Net.dedicated or _pfail or not WSkills.XP.has(kind):
		return
	var amount := int(round(WSkills.XP[kind] * mult * (1.25 if rested > 0.0 else 1.0)))
	var ups := skills.gain(amount, player != null and far_find(player.global_position) != "")   # the far lands also make a name
	Game.gain_pxp(maxi(1, amount / 2))
	if ui:
		ui.xp_gained(amount)
	if ups > 0:
		sfx("choir", -8)
		sfx("jingle_up", -6)
		hud.title_card("Level %d" % skills.level, "You have learned something of the waste")
		hud.notify("A point to spend. Press [%s] to see what you might learn." % Game.key_text("skills"))
		autosave_soon(2.0)


var _lit_seen := -1   ## how many beacons burned when most health was last reckoned


func _apply_skills() -> void:
	if player == null or player.weapon == null:
		return
	var full := player.health >= player.max_health - 0.01
	# Each lit beacon steadies the fellowship a little more: +10 most health, up to +60
	player.max_health = skills.health_max() + _meal_hp + 10.0 * mini(lit.size(), 6)
	if scars:
		player.max_health = maxf(40.0, player.max_health - scars.hp_loss())   # cracked ribs (0.42)
	player.health = player.max_health if full else minf(player.health, player.max_health)
	player.walk_speed = 3.4 * skills.speed_mult()
	player.run_speed = 5.8 * skills.speed_mult()
	player.weapon.reserve_max = skills.reserve_max()
	player.weapon.damage_mult = skills.damage_mult() * (1.0 + 0.2 * power_k("eye")) * (alchemy.damage_mult() if alchemy else 1.0)
	player.weapon.reload_mult = skills.reload_mult() * (wounds.reload_mult() if wounds else 1.0)
	player.weapon._spec_cache.clear()   # Steady Hand's kick is in each gun's worked-out spec: learnt or unlearnt, work it out again
	inv.grow(skills.pack_size())
	if not Net.dedicated:
		hud.set_health(player.health / player.max_health, true)
	if ui:
		ui.skills_changed()


func _apply_time(force: bool) -> void:
	# The sun rises at six and sets at eighteen; the moon has the rest
	# The season sets the length of the day: the sun is up an hour after dawn and down two before dusk
	var rise := weather.dawn() + 1.0
	var down := weather.dusk() - 2.0
	var sun_ang: float
	if clock >= rise and clock < down:
		sun_ang = (clock - rise) / (down - rise) * PI
	else:
		sun_ang = PI + wrapf(clock - down, 0.0, 24.0) / (24.0 - (down - rise)) * PI
	var day_k := clampf(sin(sun_ang) * 3.0 + 0.3, 0.0, 1.0)
	var dusk_k := clampf(1.0 - absf(sin(sun_ang)) * 4.0, 0.0, 1.0) * clampf(day_k * 2.0, 0.0, 1.0)
	# Dawn is not dusk (the art bible's hour table): the morning's low light is its own, and each land has both
	var morning := clock < 12.0
	var hr: Dictionary = lands.hour if lands else WLands.HOURS.ash
	if day_k > 0.01:
		sun.rotation = Vector3(-maxf(sin(sun_ang), 0.08) * PI * 0.45 - 0.05, 0.6, 0)
		# Each land its own sun (WLands): white and hard on the dunes, dim and green under the dead trees
		var sun_c: Color = lands.sun_col if lands else Color(1.0, 0.86, 0.68)
		sun.light_color = sun_c.lerp(hr.dawn_sun if morning else hr.dusk_sun, dusk_k)
		sun.light_energy = 1.45 * day_k * (lerpf(1.0, lands.sun_k, 1.0 - dusk_k) if lands else 1.0)
	else:
		sun.rotation = Vector3(-0.9, 2.2, 0)
		sun.light_color = Color(0.5, 0.56, 0.75)
		sun.light_energy = MOON
	var night_k := 1.0 - day_k
	# A blue sky by day, rose and violet overhead as the sun goes, a fiery horizon at dusk, and a short blue
	# hour between the last light and the dark; once night is full the sky is as black as it ever was
	var blue_k := clampf(night_k * (1.0 - night_k) * 4.0, 0.0, 1.0)
	# The day's sky is the land's own (WLands, from the art bible's palette); dusk, the blue hour and night lie over it
	var day_top: Color = lands.top if lands else DAY_TOP
	var day_hor: Color = lands.hor if lands else DAY_HORIZON
	var low_top: Color = hr.dawn_top if morning else hr.dusk_top
	var low_hor: Color = hr.dawn_hor if morning else hr.dusk_hor
	# (the morning's blue hour is short and pale: the dawn's peach and gold come through it)
	var blue_sky := blue_k * (0.35 if morning else 1.0)
	_sun_mat.sky_top_color = day_top.lerp(low_top, dusk_k * 0.7).lerp(BLUE_HOUR_TOP, blue_sky * 0.8).lerp(Color(0.002, 0.0025, 0.006), night_k * night_k)
	_sun_mat.sky_horizon_color = day_hor.lerp(low_hor, dusk_k * 0.9).lerp(BLUE_HOUR_HORIZON, blue_sky * 0.7).lerp(Color(0.005, 0.006, 0.01), night_k * night_k)
	_sun_mat.ground_horizon_color = _sun_mat.sky_horizon_color
	env.fog_light_color = Color(0.62, 0.55, 0.46).lerp(Color(0.003, 0.004, 0.006), night_k)
	env.fog_density = lerpf(0.0035, 0.016, night_k)   # black haze by night: the far dark swallows shapes
	env.ambient_light_energy = lerpf(0.7 * (lands.amb if lands else 1.0), NIGHT_AMBIENT, night_k)
	env.tonemap_exposure = lands.exposure(day_k) if lands else 1.0
	if air:
		air.apply_env(env, day_k)
	# The dawn mist: from first light to an hour or so past sunrise it lies thick and pale gold, thickest in the
	# low ground about the pilgrim, and burns off as the sun climbs; each land its own (the forest's is thickest)
	var mist_k := smoothstep(weather.dawn() - 0.5, weather.dawn() + 0.4, clock) * (1.0 - smoothstep(rise + 0.4, rise + 2.0, clock))
	mist_k *= 1.0 - weather.k * 0.5 if weather.kind != "clear" else 1.0
	dawn_mist = mist_k
	env.fog_density += float(hr.mist) * mist_k
	env.fog_light_color = env.fog_light_color.lerp(Color(0.86, 0.76, 0.62) * clampf(day_k + 0.25, 0.0, 1.0), mist_k * 0.6)
	env.fog_height = (player.global_position.y if player else 0.0) - 1.5
	env.fog_height_density = float(hr.mist) * 18.0 * mist_k
	# The grade's own hours: the dawn's warmth from first light to an hour past sunrise; the dusk's colour in the
	# last two hours of the sun; the blue hour; then the night once it is truly dark
	var warm_e := smoothstep(rise - 0.4, rise + 0.1, clock) * (1.0 - smoothstep(rise + 0.6, rise + 1.8, clock))
	var dusk_e := smoothstep(down - 2.0, down - 0.6, clock) * (1.0 - smoothstep(down - 0.2, down + 0.2, clock))
	_hour_grade(day_k, warm_e if morning else dusk_e, blue_k, smoothstep(0.6, 0.95, night_k), morning, hr)
	weather.apply_env(env, night_k)
	if lights:
		lights.apply_env(env)
	# The hour, the land and the weather each thicken the haze; together they may not white it out
	env.fog_density = minf(env.fog_density, FOG_CAP)
	if _scrub_fx:
		_scrub_fx.fallback = env.fog_light_color   # a pixel put back reads as a little more haze
	if _stars:
		_stars.material_override.albedo_color.a = clampf(night_k * 1.5 - 0.3, 0.0, 1.0)
		# Once the page is written, Speeb's gaze has left the waste: no stars
		_stars.visible = night_k > 0.2 and flags.get("ending", "") != "writer"
	var under: bool = hall != null and player != null and hall.inside(player.global_position)
	env.fog_aerial_perspective = 0.0 if under else 0.5
	if under:
		# Under the waste no sun, no sky: only what light was carried down
		sun.light_energy = 0.0
		env.ambient_light_energy = 0.05
		env.fog_light_color = Color(0.01, 0.01, 0.015)
		env.fog_density = 0.03
		env.fog_height_density = 0.0
		if _scrub_fx:
			_scrub_fx.tint = Color(1, 1, 1)


var land_marks: WLandMarks   ## the lands' own standing stones (the Rust Dunes' wind-cut pillars)
var land_columns: WLandColumns   ## the Basalt Heights' stands of six-sided columns
var grade_now: Array = [1.0, 1.0, Color(1, 1, 1)]   ## the hour's grade just now: saturation, contrast, tint
var dawn_mist := 0.0   ## how thick the dawn mist lies just now, 0 to 1 (a testing aid too)
var fell_day := -99    ## the day this pilgrim last fell (the folk see it on them a day after, WNews)


## The hour's grade over the picture (the art bible's hour table), on top of the Colour setting's: dawn warm and
## soft, full colour by day in the land's own tint, dusk ten in a hundred more saturated and a little harder, the
## blue hour cold with its shadows lifted, the night desaturated and cold. Fires and lamps stay warm against it.
func _hour_grade(day_k: float, dusk_k: float, blue_k: float, night_k: float, morning: bool, hr: Dictionary) -> void:
	blue_k *= 1.0 - night_k
	var sat := 1.0
	var con := 1.0
	var tint: Color = Color(1, 1, 1).lerp(hr.grade, day_k)
	if morning:
		con -= 0.05 * dusk_k
		tint = tint.lerp(Color(1.05, 1.0, 0.92), dusk_k * 0.8)
	else:
		sat += 0.1 * dusk_k
		con += 0.05 * dusk_k
	var bk := blue_k * (0.25 if morning else 1.0)
	tint = tint.lerp(Color(0.93, 0.97, 1.07), bk * 0.7)
	con -= 0.04 * bk
	var dark := night_k
	sat -= 0.25 * dark
	tint = tint.lerp(Color(0.95, 0.98, 1.05), dark)
	grade_now = [sat, con, tint]
	if _scrub_fx == null:
		return
	_scrub_fx.saturation = SATURATION * Game.colour * sat
	_scrub_fx.contrast = CONTRAST * con
	_scrub_fx.tint = tint


const DAY_TOP := Color(0.27, 0.44, 0.72)
const DAY_HORIZON := Color(0.78, 0.68, 0.56)
const DUSK_TOP := Color(0.36, 0.3, 0.5)
const DUSK_HORIZON := Color(0.98, 0.42, 0.26)
const BLUE_HOUR_TOP := Color(0.07, 0.07, 0.2)
const BLUE_HOUR_HORIZON := Color(0.32, 0.17, 0.36)
const MOON := 0.008          ## moonlight: the ground's shape at your feet, nothing of what waits on it (0.44)
const NIGHT_AMBIENT := 0.006  ## the dark is dark: past your own light nothing shows, not even a shape (0.44)
const FOG_CAP := 0.028   ## the thickest the haze may get above ground (about 35 paces of sight)


## How many forms the night sends, and of what kind, grows with the nights survived.
## The night comes in rounds: each waits until the last is cleared (or has had its time), then a breath,
## then the next, a little larger. The round nearest dawn is the largest, and after it the night is quiet.
const ROUNDS_MAX := 6
const ROUND_TIMEOUT := 90.0      ## a round's stragglers cannot hold the next one off longer than this
const NIGHT_HP := 1.25           ## what walks at night is tougher than what walks by day
const NIGHT_HARM := 1.2          ## and bites harder
var _round_n := 0
var _round_live := false
var _round_age := 0.0
var _round_foes: Array = []


func _round_tick(delta: float) -> void:
	if _round_n >= ROUNDS_MAX:
		return
	if _round_live:
		_round_age += delta
		_round_foes = _round_foes.filter(func(e): return is_instance_valid(e) and e.is_alive())
		if _round_foes.is_empty() or _round_age > ROUND_TIMEOUT:
			_round_live = false
			_wave_t = randf_range(30.0, 45.0) * float(WRules.pace()[1])
		return
	_wave_t -= delta
	if _wave_t > 0.0:
		return
	var to_dawn := fposmod(weather.dawn() - clock, 24.0) * DAY_SECONDS / 24.0
	var last := _round_n + 1 >= ROUNDS_MAX or to_dawn < 200.0
	var made := _night_wave((0.75 + 0.12 * _round_n) * (1.4 if last else 1.0))
	if made.is_empty():
		_wave_t = 12.0   # no one out in the open: it waits for them
		return
	_round_n = ROUNDS_MAX if last else _round_n + 1
	_round_foes = made
	_round_live = true
	_round_age = 0.0


## Toughens one of the night's walkers.
func _night_grit(e) -> void:
	if e and is_instance_valid(e) and e is LesserSpeeb:
		e.hp *= NIGHT_HP
		e.max_hp *= NIGHT_HP


var _wave_turn := 0

## Who the night comes for first, turn and turn about: the cap on the waking is shared, and served in a fixed
## order the host took the whole night and a friend far off met nothing (polish 1.2).
func _wave_order(tg: Array) -> Array:
	if tg.size() <= 1:
		return tg
	var off := _wave_turn % tg.size()
	_wave_turn += 1
	return tg.slice(off) + tg.slice(0, off)


## One round of the night's walkers, k times the usual size. Returns those it brought.
func _night_wave(k := 1.0) -> Array:
	var made: Array = []
	var tg := _wave_order(targets())
	if tg.is_empty():
		return made
	var cap := mini(int(WCrowd.scale(self, 10 + mini(nights, 10)) * (1.25 if night_theme == "long" else 1.0) * float(WRules.pace()[0])), WCrowd.ALIVE_CAP)
	if flags.get("ending", "") == "writer":
		cap = int(cap / 2)   # the Mouth is closed; what walks now is only what was left
	if flags.get("ending", "") == "unlit":
		return made   # it has what it wanted: nothing comes at night
	for t in tg:
		if sheltered_at(t.global_position) or WVigils.keeping(self, t.global_position):
			continue   # (a keeper of a burning vigil meets its waves instead, 0.42)
		if alive_count() >= cap:
			return made
		# The town's reach (0.41): thin and late in a town's watch, heavier the further out
		var rb := reach_band(t.global_position)
		# Fewer come near home, more in the far lands
		var tier := tier_at(t.global_position)
		var n := maxi(1, int(round((2 + int(nights * 0.5) + randi() % 2) * [0.6, 0.85, 1.0, 1.15, 1.25][tier - 1] * WCrowd.share(self, t.global_position) * float(NIGHT_THEMES.get(night_theme, {}).get("many", 1.0)) * float(WRules.pace()[0]) * night_press() * k * float(REACH_WAVE[rb]))))
		var tf: Array = theme_forms_at(t.global_position)
		var roster: Array = forms_at(t.global_position) if tf.is_empty() else tf
		# The night leans on the heavy and on those that strike from afar
		var hard: Array = roster.filter(func(f): var sp: Dictionary = LesserSpeeb.KINDS.get(f, {}); return str(sp.get("role", "")) == "gun" or f == "spitter" or float(sp.get("hp", 0.0)) >= 150.0)
		# Near where the cast-out wake, the box cats run in packs some nights
		# (rare and small on the first nights; a pack is sized for those near, not for the whole group)
		var screaming := night_theme == "screaming"
		if (tier == 1 and nights >= 1 and randf() < (0.8 if screaming else 0.08 + 0.02 * mini(nights, 6))) or (screaming and randf() < 0.3):
			var base := (randi_range(6, 9) + mini(nights, 5)) if screaming else (randi_range(3, 4) + mini(nights, 4))
			var pack := mini(int(base * WCrowd.share(self, t.global_position) * float(WRules.pace()[0])), WCrowd.ALIVE_CAP - alive_count())
			var from: Vector3 = t.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(rise_at("wave").x, rise_at("wave").y)
			for i in pack:
				var bc = _spawn_near("box_cat", from, 2.0, 8.0)
				if bc and bc.has_method("seek"):
					bc.seek(t.global_position, 80.0)
				if bc:
					made.append(bc)
			if pack > 0:
				sfx("shriek_%d" % (randi() % 4), 0, from, 2.1)
			continue
		# The night's walkers come in mixed packs, each from its own side
		var picks: Array = []
		while picks.size() < n:
			var band: Array = pack_at(t.global_position) if tf.is_empty() else _theme_band(tf)
			if not hard.is_empty() and randf() < 0.35:
				band[randi() % band.size()] = hard[randi() % hard.size()]
			picks.append_array(band)
		picks.resize(n)
		var side := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * randf_range(rise_at("wave").x, rise_at("wave").y)
		for i in n:
			var pick: String = picks[i]
			if i > 0 and i % 4 == 0:
				side = side.rotated(Vector3.UP, randf_range(1.2, 2.4))
			var e = _spawn_near(pick, t.global_position + side, 2.0, 10.0)
			# The night's walkers come looking for the living; they need not see you yet
			if e and e.has_method("seek"):
				e.seek(t.global_position, 75.0)
			if e:
				_night_grit(e)
				made.append(e)
		if nights >= 2 and tier >= 2 and randf() < 0.12 + nights * 0.02:
			var sc = _spawn_near("saucer", t.global_position, 30.0, 40.0)
			if sc:
				made.append(sc)
		if (nights >= 4 and tier >= 3 and randf() < 0.06 + nights * 0.01) or (night_theme == "hunt" and randf() < 0.35) or (nights >= 2 and randf() < float(REACH_GREATER[rb])):
			var el = _spawn_near("elite", t.global_position, 35.0, 45.0)
			if el:
				_night_grit(el)
				made.append(el)
			hud.notify("Something greater walks tonight.")
		# Some nights, in the dark country, something follows that is hardly there at all
		var bio: String = terrain.biome_name(t.global_position.x, t.global_position.z)
		var dark := (0.1 if bio in ["forest", "marsh", "basalt"] else 0.04) + 0.05 * maxi(rb - 1, 0)
		if nights >= 1 and tier >= 2 and randf() < dark + nights * 0.01 and _unseen_count() < tg.size():
			_spawn_near("unseen", t.global_position, 34.0, 46.0)
		# Rarely, out in the open waste, a man in a long coat stands watching. Once a night at most; he is
		# no part of the night's round, and goes his way if let be
		if nights >= 1 and _stranger_night != nights and randf() < STRANGER_CHANCE and _kind_count("stranger") == 0:
			if _spawn_one("stranger", t.global_position, 28.0, 36.0) != null:
				_stranger_night = nights
		if randf() < 0.25:
			sfx("horror_deep", -10, t.global_position + Vector3(randf_range(-40, 40), 0, randf_range(-40, 40)), randf_range(0.8, 1.0))
	return made


## How often a round of the night brings the man in the coat (at most once a night).
const STRANGER_CHANCE := 0.07
var _stranger_night := -1


func _kind_count(k: String) -> int:
	var n := 0
	for e in foes.values():
		if is_instance_valid(e) and e.kind == k and e.is_alive():
			n += 1
	return n


## The man in the coat speaks: those near enough hear him, his words written out and murmured.
func _w_stranger_says(id: int, line: String) -> void:
	var e = foes.get(id)
	if not is_instance_valid(e) or player == null or e.global_position.distance_to(player.global_position) > 48.0:
		return
	hud.say("The man in the coat: \"%s\"" % line, clampf(2.5 + line.length() * 0.06, 3.5, 8.0))
	var v := AudioStreamPlayer3D.new()
	v.stream = WBabble.make("The man in the coat", line, clampf(line.length() * 0.05, 1.0, 3.0))
	v.unit_size = 8.0
	v.max_distance = 50.0
	v.volume_db = -4.0
	e.add_child(v)
	v.position.y = 1.5
	v.play()
	v.finished.connect(v.queue_free)


func _unseen_count() -> int:
	var n := 0
	for e in foes.values():
		if is_instance_valid(e) and e.kind == "unseen" and e.is_alive():
			n += 1
	return n


var _quest_t := 5.0


## A place a quest sends you to clear keeps its forms coming while you are there, day or night,
## until the count is made: never a few on the first visit and then nothing.
func _quest_foes() -> void:
	if not Net.authority() or quests == null:
		return
	var tg := targets()
	for q in quests.active():
		var st: Dictionary = quests.step_of(q)
		if st.get("t", "") != "kill" or st.get("ruin", "") == "tenth_hall":
			continue   # the hall sends its own
		var c = quests.target_of(q)
		if not (c is Vector3):
			continue
		var near := false
		for t in tg:
			if t.global_position.distance_to(c) < 65.0:
				near = true
		if not near:
			continue
		var left := int(st.n) - int(q.get("have", 0))
		var here := 0
		for e in enemies:
			if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(c) < 45.0:
				here += 1
		var roster: Array = forms_at(c)
		for k in mini(WCrowd.scale_near(self, c, 2), mini(WCrowd.scale_near(self, c, 3), left) - here):
			_spawn_one(roster[randi() % roster.size()], c, 6.0, 16.0, true)


## After a fight by day the waste lets you breathe: while a foe is near, and for a while after the
## last one falls, no stray comes and no road ahead turns to a fight. One clock for every kind of fight met
## on the way (strays, bands on the road, the Unlit, the Hearthless), so they never come one on another;
## a band met on the road ledger later asks the same (calm_now, fight_near).
const CALM := 150.0         ## the breather after a fight, in seconds
const CALM_NEAR := 200.0    ## longer in the near lands, while one is still learning
const QUIET_MOST := 270.0   ## this long with nothing met on the road, and the road looks again soon
const QUIET_RETRY := 20.0   ## how soon, then
var breather := 0.0
var quiet := 0.0            ## seconds since anything was met on the road, or fought
var _roam_t := 200.0


## Whether a fight is going on near anyone: a living foe within 60 m of one of them. One down and bleeding,
## or broken and running, or bound and leaving, no longer holds the fight open (a friend still fighting does).
func fight_near(reach := 60.0) -> bool:
	var tg := targets()
	for e in enemies:
		if not is_instance_valid(e) or not e.is_alive() or e.boss != "":
			continue
		if (e.has_method("is_down") and e.is_down()) or (e.has_method("gives_up") and e.gives_up()):
			continue
		if tg.any(func(t): return t.global_position.distance_to(e.global_position) < reach):
			return true
	return false


## Whether the waste is letting the fellowship breathe: no new fight is to start now.
func calm_now() -> bool:
	return breather > 0.0


## Something was met on the way (a find, a fight): the road's quiet starts over.
func note_met() -> void:
	quiet = 0.0


## Whether it has been too long with nothing met: the road looks again sooner.
func quiet_long() -> bool:
	return quiet >= QUIET_MOST


## By day the waste is quieter, but the ruins are not empty, and the roads are not always clear.
func _day_watch() -> void:
	var tg := targets()
	var fighting := fight_near()
	if fighting:
		var near := tg.any(func(t): return tier_at(t.global_position) == 1)
		breather = CALM_NEAR if near else CALM
		note_met()
	else:
		breather = maxf(0.0, breather - 6.0)
		quiet += 6.0
	_road_tick(6.0)
	WHearthless.tick(self, 6.0)
	if ruin_events:
		ruin_events.host_tick(6.0)
	_roam_t -= 6.0
	if _roam_t <= 0.0:
		_roam_t = 30.0 if breather > 0.0 else randf_range(180.0, 240.0)
		if breather <= 0.0:
			_roam()
	for t in tg:
		var p: Vector3 = t.global_position
		if safe_at(p) or settlement_at(p, 40.0) != "":
			continue
		for r in ruins:
			if int(r.guard_day) != day and p.distance_to(r.pos) < RUIN_WAKE:
				r.guard_day = day
				var n := WCrowd.scale_near(self, r.pos, 2 + randi() % 3)
				if DELVE_KEEPERS.has(r.kind):
					# A delve's keepers keep to it: they rise in the passage and the room, not about its door
					var dead: Array = DELVE_KEEPERS[r.kind]
					for k in n + 2:
						var local := Vector3(randf_range(-0.6, 0.6), 0, -4.0 if k % 2 == 0 else -11.0)
						_spawn_near(dead[randi() % dead.size()], r.pos + local.rotated(Vector3.UP, float(r.get("yaw", 0.0))), 0.2, 1.2, true)
					continue
				if r.kind == "kurgan":
					# The mound's guard rise inside it, in the passage and the timber room, each pair where it stands
					for k in n + 1:
						var local := Vector3(randf_range(-0.5, 0.5), 0, -1.2 if k % 2 == 0 else -8.6)
						var g = _spawn_near(KURGAN_GUARD, r.pos + local.rotated(Vector3.UP, float(r.get("yaw", 0.0))), 0.2, 1.0, true)
						if g:
							g.set_meta("packed", true)   # its pair is already counted, inside
				if r.kind == "cistern":
					# A dry cistern's keepers rise out of the dust at its bottom, on the floor and in the store
					for k in n + 2:
						var local: Vector3 = CISTERN_RISE[k % 2] + Vector3(randf_range(-0.5, 0.5), 0, randf_range(-0.5, 0.5))
						_spawn_near(CISTERN_FOES[randi() % CISTERN_FOES.size()], r.pos + local.rotated(Vector3.UP, float(r.get("yaw", 0.0))), 0.1, 0.6, true)
					continue
				if r.has("rare") and WRares.of(str(r.id)).has("guard"):
					# A rare place's own guard: its keepers rise about it, and everyone near hears it
					var gd: Array = WRares.of(str(r.id)).guard
					var woke := 0
					for k in n + 2:
						if _spawn_near(gd[k % gd.size()], r.pos, 3.0, 9.0, true):
							woke += 1
					if woke > 0:
						shared("_w_rare_wake", [str(r.id)])
					continue
				if r.kind == "keep":
					# An Order keep is held by the land's own forms, as many as its danger brings, and one more
					var kr: Array = forms_at(r.pos)
					for k in n + 1:
						_rise_unaware(kr[randi() % kr.size()], r.pos, 5.0, 13.0)
					continue
				if r.has("isle") or r.has("far"):
					# An isle's heart is kept more fiercely, by its own kind (and the far ruins by theirs)
					var roster: Array = forms_at(r.pos)
					for k in n + (2 if r.has("isle") else 0):
						_rise_unaware(roster[randi() % roster.size()], r.pos, 8.0, 18.0)
					# The far ruins have their happenings too (WRuinEvents), of their own land
					if ruin_events and not WPlaces.NAMED_RUINS.has(str(r.id)):
						ruin_events.roll(r, tier_at(r.pos), false)
					continue
				if heaps and heaps.guard(r, n):
					continue   # a heap of the plate grind keeps its own guard, the first time
				var tr := tier_at(r.pos)
				var guards: Array = ["rusher", "spitter", "spider", "idol", "brute", "howler", "hollow", "saltbone", "hollow", "warden"].filter(func(k): return int(LesserSpeeb.FORM_TIER.get(k, 1)) <= tr)
				if gentle_at(r.pos):
					guards = GENTLE_FORMS   # the ground about the start is gentle, its ruins too
				for k in n:
					_rise_unaware(guards[randi() % guards.size()], r.pos, 6.0, 14.0)
				# And now and then someone or something is there already (WRuinEvents)
				if ruin_events and not WPlaces.NAMED_RUINS.has(str(r.id)):
					ruin_events.roll(r, tr, gentle_at(r.pos))


## (0.51, stealth) A ruin's guard rises out of sight where it can (behind its walls, over a rise), and keeps about
## the ruin at its own business until it notices someone (LesserSpeeb.unaware): a ruin can be watched from afar,
## and crept into.
func _rise_unaware(kind: String, at: Vector3, rmin: float, rmax: float) -> LesserSpeeb:
	var e := _spawn_near(kind, at, rmin, rmax, true, false, RISE_CLEAR, HIDE_PREFER)
	if e:
		e.unaware()
		e._home = e.keep_out(Vector3(at.x, e.global_position.y, at.z).lerp(e.global_position, 0.5))   # (it keeps about the ruin, outside a base)
	return e


## A ruin's guard rise once a day, when a pilgrim first comes this near: far enough out that they are up and
## waiting before anyone is among them (it was 55 m, and a runner was in the ruin by the next look, 0.50)
const RUIN_WAKE := 85.0

## How far off each fight begins, by day and by night, in metres from the pilgrim (a vigil's from the bowl). Far enough
## to be seen coming, to choose a shot, and for a wound to work before they are on you; nearer in the dark, which is to
## stay frightening. No more rise than before: only further off.
## (0.50.1) Further out again by day, so a rifle and a scope have work before a fight closes: a wave 120-170 m
## off, a stray 160-260, a vigil's 160-230, a raid's 140-190. The night's stay as they were.
const RISE := {"wave": [Vector2(120, 170), Vector2(80, 120)], "roam": [Vector2(90, 230), Vector2(60, 90)],
	"vigil": [Vector2(160, 230), Vector2(90, 130)], "raid": [Vector2(140, 190), Vector2(80, 110)]}

func rise_at(what: String) -> Vector2:
	return RISE[what][1 if night else 0]


## A stray by day, or a pair: what that land breeds, come upon one of the fellowship in the open.
## (0.51, stealth) It rises out of every pilgrim's sight (behind a hill, a ruin's wall, a rock), mostly on the
## way they are going, and keeps to its own business (LesserSpeeb.unaware) until it notices one of them: so it
## can be watched, gone round, crept past or shot first. A pair keeps together.
func _roam() -> void:
	if alive_count() >= 2:
		return
	var tg := targets()
	tg.shuffle()
	for t in tg:
		var p: Vector3 = t.global_position
		if safe_at(p) or settlement_at(p, 40.0) != "":
			continue
		var roster: Array = forms_at(p)
		var v: Vector3 = t.get("velocity") if t.get("velocity") != null else Vector3.ZERO
		_rise_way = Vector3(v.x, 0, v.z).normalized() if Vector2(v.x, v.z).length() > 1.0 else -t.global_transform.basis.z
		var first := _spawn_near(roster[randi() % roster.size()], p, rise_at("roam").x, rise_at("roam").y, false, false, RISE_CLEAR, HIDE_MUST)
		_rise_way = Vector3.ZERO
		if first == null:
			return   # nowhere out of sight this time: the waste looks again soon
		first.unaware()
		if randf() < 0.4:
			var second := _spawn_near(roster[randi() % roster.size()], first.global_position, 2.0, 6.0, false, false, RISE_CLEAR, HIDE_MUST)
			if second:
				second.unaware()
				second._home = first._home
		return


## anywhere: it may rise within a ward's or a lit beacon's ground, but never in a pilgrim's base (in_base): a raid
## on a camp rises past its edge. no_town: never within a town's watch, even so (the night's raids: a town is always safe).
## clear: never closer than this to any pilgrim (RISE_CLEAR; the dev menu asks for 0).
## hide: HIDE_PREFER looks first for a place out of every pilgrim's sight (seen_by_pilgrim), and takes any if it
## finds none; HIDE_MUST rises nowhere else (it does not rise at all, this time).
func _spawn_near(kind: String, c: Vector3, rmin: float, rmax: float, anywhere := false, no_town := false, clear := RISE_CLEAR, hide := 0) -> LesserSpeeb:
	# However many walk, the waste never wakes more than the machine can carry
	if alive_count() >= WCrowd.ALIVE_CAP and not kind in ["elite", "saucer"]:
		return null
	# The world's rule on numbers: fewer skips some, more brings a second now and then
	var m := WRules.spawn_mult()
	if randf() >= m:
		return null
	if m > 1.0 and randf() < m - 1.0 and kind != "saucer" and kind != "elite":
		var more := _spawn_one(kind, c, rmin, rmax, anywhere, no_town, clear, hide)
		if more and hide > 0:
			more.unaware()   # (the rule's second keeps to its business with the first)
	return _spawn_one(kind, c, rmin, rmax, anywhere, no_town, clear, hide)


const HIDE_PREFER := 1
const HIDE_MUST := 2
const HIDE_TRIES := 9          ## of a rise's twelve tries, how many look only for a hidden place
const HIDE_SEEN_MOST := 420.0  ## past this a form is too far to make out in the haze: hidden by distance alone
var _rise_way := Vector3.ZERO  ## a stray's rise leans this way (the way its pilgrim is going), when set

## Whether any pilgrim could see a form standing here, tall metres high: a clear line from their eyes to its feet
## or its top, past the ground (a hill, a dune), a ruin's walls, rocks and wrecks. It does not ask which way they
## face: they may turn.
func seen_by_pilgrim(p: Vector3, tall := 1.6) -> bool:
	for t in targets():
		if seen_from(t.global_position + Vector3(0, 1.6, 0), p, tall, [t.get_rid()] if t is CollisionObject3D else []):
			return true
	return false


func seen_from(eye: Vector3, p: Vector3, tall := 1.6, exclude := []) -> bool:
	if eye.distance_to(p) > HIDE_SEEN_MOST:
		return false
	var space := get_world_3d().direct_space_state
	for h in [0.5, tall]:
		var q := PhysicsRayQueryParameters3D.create(eye, p + Vector3(0, h, 0))
		q.collision_mask = 1
		q.exclude = exclude
		if space.intersect_ray(q).is_empty():
			return true
	return false


const VIGIL_CLEAR := 35.0   ## while a beacon burns, nothing rises this close to its keepers: it comes at them from the dark
const VIGIL_NEAR := 110.0   ## a keeper is a pilgrim this near a burning beacon (short of a second front's camp, 120 m on)

## While a beacon's vigil burns, a form never rises close to a pilgrim keeping it (a wave, the night's own walkers,
## a fear-drawn thing): it is seen coming (0.40). Pilgrims elsewhere (a quest, a ruin, a camp's second front) are
## not keepers, so their foes rise as they always have.
func _too_near_keeper(p: Vector3) -> bool:
	if vigils.is_empty():
		return false
	for t in targets():
		var tp: Vector3 = t.global_position
		if Vector2(tp.x - p.x, tp.z - p.z).length() >= VIGIL_CLEAR:
			continue
		for i in vigils:
			if int(i) < beacon_nodes.size() and (beacon_nodes[int(i)].pos as Vector3).distance_to(tp) < VIGIL_NEAR:
				return true
	return false


const BASE_STEPS := 60   ## how many squares out a rise is moved to get past a base (180 m: past the widest base)
const RISE_CLEAR := 25.0  ## nothing rises nearer a pilgrim than this, whatever calls it up: it is seen coming (0.50)

## Whether this is nearer than r to any pilgrim, on the flat.
func _near_pilgrim(p: Vector3, r: float) -> bool:
	if r <= 0.0:
		return false
	for t in targets():
		var tp: Vector3 = t.global_position
		if Vector2(tp.x - p.x, tp.z - p.z).length() < r:
			return true
	return false


func _spawn_one(kind: String, c: Vector3, rmin: float, rmax: float, anywhere := false, no_town := false, clear := RISE_CLEAR, hide := 0) -> LesserSpeeb:
	var space := get_world_3d().direct_space_state
	for attempt in 12:
		var a := randf() * TAU
		if _rise_way != Vector3.ZERO and attempt < 8:
			a = atan2(_rise_way.z, _rise_way.x) + randf_range(-1.2, 1.2)   # ahead of them, mostly: they come upon it
		var d := randf_range(rmin, rmax)
		var x := c.x + cos(a) * d
		var z := c.z + sin(a) * d
		var gy := terrain.height_at(x, z)
		if terrain.is_water(x, z, 0.3):
			continue   # nothing rises out of the open sea (save what lives in it)
		# Never in a pilgrim's base, nor right by a pilgrim, whatever calls it up: what would rise there rises past
		# the base's edge, or out where it is seen coming (0.50). One set down in a narrow place of its own (a
		# mound's passage, a cistern's floor: asked for within a pace or two) is left where it was asked for.
		var keep_off := clear if rmax >= 2.0 else 0.0
		var out := 0
		while (in_base(Vector3(x, 0, z)) or _near_pilgrim(Vector3(x, 0, z), keep_off)) and out < BASE_STEPS:
			x += cos(a) * WBuilder.GRID
			z += sin(a) * WBuilder.GRID
			out += 1
		if out >= BASE_STEPS:
			continue
		if out > 0:
			gy = terrain.height_at(x, z)
			if terrain.is_water(x, z, 0.3):
				continue
		var p := Vector3(x, gy + (randf_range(7.0, 9.0) if kind == "saucer" else (0.6 if kind == "spider" else randf_range(1.2, 2.2))), z)
		if safe_at(p) and not anywhere:
			continue
		if no_town and settlement_at(p, TOWN_SAFE) != "":
			continue
		if _too_near_keeper(p):
			continue
		if hide > 0 and (attempt < HIDE_TRIES or hide == HIDE_MUST) and seen_by_pilgrim(Vector3(p.x, gy, p.z), 1.0 + float(LesserSpeeb.KINDS.get(kind, {}).get("size", 1.0)) * 1.2):
			continue   # in plain sight: it looks again for somewhere out of it
		var q := PhysicsShapeQueryParameters3D.new()
		var s := SphereShape3D.new()
		s.radius = 0.7
		q.shape = s
		# The room it needs is checked clear of the ground: a crawler sits low, and a check at its own height
		# always touched the ground, so crawlers never came (0.40)
		q.transform = Transform3D(Basis(), Vector3(p.x, maxf(p.y, gy + 1.3), p.z))
		q.collision_mask = 1
		if not space.intersect_shape(q, 1).is_empty():
			continue
		var e := spawn_at(kind, p)
		if e and kind == "saucer":
			hud.notify("A saucer descends out of the dark.")
		return e
	return null


func _clear_near(p: Vector3, r: float) -> void:
	for e in enemies:
		if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(p) < r:
			e.die(false)


func _haunted() -> bool:
	return false


func _combat_tick(delta: float) -> void:
	_regen_wait -= delta
	if _regen_wait <= 0.0 and player.health < player.max_health and not downed and not Net.dedicated:
		var rate := 0.6
		var by_fire: bool = builder.near_kind(player.global_position, "campfire", 6.0) or settlement_at(player.global_position) != ""
		if by_fire:
			rate = 3.0
		elif WVigils.at_bowl(self, player.global_position):
			rate = WVigils.MEND_RATE   # a burning bowl's flame, not yet a fire to rest by
		if in_hot_spring(player.global_position):
			rate = 4.0   # the warm water mends quicker than any fire
			if not _spring_said:
				_spring_said = true
				hud.notify("The hot water takes the cold out of you. You mend quickly here.")
		rate *= skills.regen_mult(by_fire)
		player.health = minf(player.max_health, player.health + rate * Game.difficulty_scale("regen") * delta)
		hud.set_health(player.health / player.max_health, true)
	_steppe_tick(delta)
	enemies = enemies.filter(func(e): return is_instance_valid(e))
	if _music:
		# The waste's music director plays the fight loop in its place
		_music.queue_free()
		_music = null
	if music == null and not Net.dedicated:
		music = WMusic.new(self)
		add_child(music)


## The Pale Steppe's places: its stone rings hum at night, and inside one your breath comes back
## quickly; its bell posts ring now and then in the wind.
func _steppe_tick(delta: float) -> void:
	if Net.dedicated or player == null:
		return
	for sr in sing_rings:
		if is_instance_valid(sr[1]) and (sr[1] as AudioStreamPlayer3D).playing != night:
			(sr[1] as AudioStreamPlayer3D).playing = night
			(sr[2] as OmniLight3D).light_energy = 0.6 if night else 0.0
	if night and in_stone_ring(player.global_position):
		player.stamina = minf(player.stamina_max, player.stamina + 30.0 * delta)
		if not _ring_said:
			_ring_said = true
			hud.notify("The stones hum. Your breath comes easy inside the ring.")
	for bp in bell_posts:
		bp[1] = float(bp[1]) - delta
		if float(bp[1]) <= 0.0:
			bp[1] = randf_range(18.0, 40.0)
			var off: float = player.global_position.distance_to(bp[0])
			if off < 45.0:
				sfx("bell", -14, bp[0], randf_range(0.7, 0.85))
			elif off < BELL_FAR and float(sea.wind if sea else 0.5) > 0.25:
				# Far off over the grass, the wind rings it: the lost can walk to the sound (the bible: bell posts ring in
				# the wind so the lost can find their way)
				sfx("land_bell", -6.0 + float(sea.wind if sea else 0.5) * 4.0, bp[0], randf_range(0.94, 1.04))
				bells_far += 1


## Spikes bite whatever presses against them.
func _spikes(delta: float) -> void:
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		if pc.kind != "spikes":
			continue
		for e in enemies:
			if is_instance_valid(e) and e.is_alive() and e.global_position.distance_to(pc.pos + Vector3(0, 0.8, 0)) < 2.2:
				e.hurt(22.0 * delta, Vector3.ZERO)
				builder.hit_piece(pid, 4.0 * delta)


## A form held back by a wall tears at it instead.
func on_blocked(_e: LesserSpeeb, col: Object, dmg: float) -> bool:
	if col is Node and col.has_meta("piece") and Net.authority():
		builder.hit_piece(int(col.get_meta("piece")), dmg)
		return true
	return false


## Faith in the waste is slow to gather: the prayer is earned before it is first spoken, and again after.
## About ninety common forms fill it, or fewer with the great deeds: a beacon kindled, a great one undone.
const FAITH_KILL := 0.011        ## a common form
const FAITH_SWARM := 0.003       ## one of a swarm
const FAITH_CHAMPION := 0.04     ## an elite or a champion
const FAITH_BEACON := 0.4        ## a beacon kindled (for everyone who keeps it)
const FAITH_GREAT := 0.5         ## a great one undone

func faith_for(e: LesserSpeeb) -> float:
	if e.kind in ["swarm", "mite"]:
		return FAITH_SWARM
	if e.kind == "elite" or e.champion != "":
		return FAITH_CHAMPION
	return FAITH_KILL


func on_enemy_slain(e: LesserSpeeb) -> void:
	if e.has_meta("spared"):
		return   # bound, and then slain: there is nothing in it for anyone
	life_kill()
	kills += 1
	kill_spoken()
	Game.add_kill(e.kind)
	streak += 1
	_streak_t = 3.5
	hud.set_streak(streak)
	if player.relics:
		player.relics.add_faith(faith_for(e))
	shared("_w_slain", [e.global_position, e.kind, Net.me()])
	smokeways.on_kill()
	_bestiary(e)
	if e.boss == "boss_mouth":
		return   # its fall is the host's to tell (WMouth.host_tick), whoever struck last
	if e.boss != "":
		shared("_w_boss_down", [e.boss, e.global_position])
		return
	if e.variant == "bellwound":
		shared("_w_kraken_down", [day])
		return
	award("kill_elite" if e.kind in ["elite", "saucer"] else "kill", TIER_XP[clampi(tier_at(e.global_position), 1, TIER_XP.size()) - 1])
	var near_town := town_roads.town_near(e.global_position, WTownRoads.SAFETY_REACH)
	if near_town != "":
		shared("_w_safety", [near_town, WTownRoads.SAFETY_ELITE if e.kind in ["elite", "saucer"] or e.has_meta("champion") or e.max_hp >= 150.0 else WTownRoads.SAFETY_KILL, Net.my_name()])
	if not squadmates().is_empty():
		shared("_w_squad_kill", [Net.me(), "kill_elite" if e.kind in ["elite", "saucer"] else "kill", e.global_position])
	# What it leaves, all in the one bag, and put in with the fight's other leavings where one lies near (0.50.1):
	# before, a kill could leave three or four bags, and a long fight a field of them
	var drop: Array = _ammo_drop(e) + _weave_drop(e)
	if randf() < (0.5 if e.kind in ["elite", "saucer"] else 0.12) + skills.drop_bonus():
		drop += Items.roll("corpse", 2 if e.kind in ["elite", "saucer"] else 1, _gen)
		if e.kind in ["elite", "saucer"] and _gen.randf() < 0.3:
			drop.append(["fittings_fine" if _gen.randf() < 0.75 else "fittings_rare", 1])
	# A champion's pickings: more, and a fitting more often than not
	if e.has_meta("champion"):
		drop += Items.roll("corpse", 3, _gen) + Items.roll("caravan", 1, _gen)
		if _gen.randf() < 0.6:
			drop.append(["fittings_fine" if _gen.randf() < 0.7 else "fittings_rare", 1])
	if not drop.is_empty():
		shared("_rq_satchel", [Net.me(), e.global_position, drop, false, "", false, true])


## A slain foe now and then leaves a few rounds where it fell: for one of the guns you carry, more often
## than not. Never health: that is found and made, not shaken out of the dead.
const AMMO_DROP := 0.45
const AMMO_DROP_N := {"shells": [2, 5], "rounds": [4, 10], "rifle": [5, 12], "rockets": [1, 1], "fuel": [10, 20]}
var ammo_drops := 0   ## (for the tests)

const WEAVE_DROP_VEST := 0.125
const WEAVE_DROP_HELMET := 0.17
var weave_drops := 0   ## (testing aid) how many weave pieces dead Hearthless have left

## A dead Hearthless's weave, now and then whole enough to wear (bible: "helmets taken from the dead"): a vest
## from one in eight who wore one and still had it whole, a helmet from one in six.
func _weave_drop(e: LesserSpeeb) -> Array:
	if not e.kind in LesserSpeeb.HEARTHLESS:
		return []
	var got: Array = []
	if e.vest > 0.0 and randf() < WEAVE_DROP_VEST:
		got.append(["weave_vest", 1])
	if e.helmet > 0.0 and randf() < WEAVE_DROP_HELMET:
		got.append(["weave_helmet", 1])
	weave_drops += got.size()
	return got


func _ammo_drop(e: LesserSpeeb) -> Array:
	if randf() >= AMMO_DROP * (1.0 + (1.0 if e.has_meta("champion") else 0.0)):
		return []
	var kinds: Array = []
	for g in [arms.primary, arms.get("primary2", ""), arms.secondary]:
		if str(g) != "" and Items.AMMO.has(str(g)):
			kinds.append(Items.AMMO[str(g)])
	if kinds.is_empty() or randf() < 0.25:
		kinds = ["shells", "rounds", "rifle"]
	var id: String = kinds[randi() % kinds.size()]
	var r: Array = AMMO_DROP_N.get(id, [2, 6])
	ammo_drops += 1
	# Foes of the harder lands take more to bring down, and carry more: a drop is the same share of a kill
	var k: float = TIER_HP[clampi(tier_at(e.global_position), 1, TIER_HP.size()) - 1]
	var n := maxi(1, int(round(randi_range(int(r[0]), int(r[1])) * (k if id != "rockets" else 1.0))))
	return [[id, n]]


const HARM_WORDS := {"shot": "shotgun spread", "bullet": "bullets", "blade": "blades", "blast": "blasts", "fire": "fire", "blunt": "heavy blows"}

## The first time a form falls to you, its page: what it is, and what it fears.
func _bestiary(e: LesserSpeeb) -> void:
	var key: String = e.variant if e.variant != "" else e.kind
	if slain_kinds.has(key) or _pfail:
		return
	slain_kinds[key] = true
	# What it fears and shrugs off is the pilgrim's to find out, or to read on the page: the card only tells what it is
	hud.revelation("Bestiary: %s (%d of %d known)" % [str(e.spec.name), slain_kinds.size(), bestiary_total()], str(e.spec.get("text", "")))
	_completion_check()
	WPlaylog.note("First %s slain (%d of %d known) %s" % [str(e.spec.name), slain_kinds.size(), bestiary_total(), _pace_where(e.global_position)])


## Where a thing happened, for the playtest log's pace (tools/playlog_pace.py reads it): the land, its danger, and
## the fires lit, as "[land=salt danger=3 fires=2]".
func _pace_where(p: Vector3) -> String:
	var il := terrain.isle_at(p.x, p.z, 1.3) if terrain else {}
	var where := str(il.key) if not il.is_empty() else land_at(p)
	return "[land=%s danger=%d fires=%d]" % [where, tier_at(p), most_lit()]


## What a form's page says of it: what it is, what it fears and what it shrugs off.
static func bestiary_text(spec: Dictionary) -> String:
	var weak: Array = []
	for h in spec.get("weak", {}):
		if float(spec.weak[h]) > 1.0:
			weak.append(HARM_WORDS.get(h, h))
	var hard: Array = []
	for h in spec.get("tough", {}):
		if float(spec.tough[h]) < 1.0:
			hard.append(HARM_WORDS.get(h, h))
	var text := str(spec.get("text", ""))
	if not weak.is_empty():
		text += " Weak to %s." % ", ".join(weak)
	if not hard.is_empty():
		text += " Hard against %s." % ", ".join(hard)
	return text


## A blow of this pilgrim's met parts of a form's insides (LesserSpeeb._teach): its page keeps what they do. Nothing is
## said in the fight (0.51): the pilgrim learns where to strike by striking, or reads it later in the bestiary.
func _w_learnt(key: String, parts: Array) -> void:
	var f := FoeLore.form_of(key)
	if f.is_empty() or _pfail or Net.dedicated:
		return
	var known: Array = lore.get(key, []).duplicate()
	for p in parts:
		if FoeLore.line(str(f.kind), str(p)) != "" and not p in known:
			known.append(str(p))
	lore[key] = known


static func clean_lore(d) -> Dictionary:
	var out := {}
	if d is Dictionary:
		for k in d:
			var f := FoeLore.form_of(str(k))
			if d[k] is Array and not f.is_empty():
				var parts := FoeLore.parts_of(str(f.kind))
				out[str(k)] = (d[k] as Array).map(func(p): return str(p)).filter(func(p): return p in parts)
	return out


func team_kill(e: LesserSpeeb) -> void:
	team_kills += 1


func _w_slain(p: Vector3, kind: String, by := 0) -> void:
	quests.on_event("kill", {"pos": p, "kind": kind})
	# A fellow's kill close by teaches a little too
	if by != 0 and by != Net.me() and not Net.dedicated and player.global_position.distance_to(p) < 40.0:
		award("assist")


# ================================================================== falling, and rising again

# ================================================================== boats

## Puts a boat from the pack into the water at the shore before you.
func launch_boat(item: String) -> bool:
	if WBoat.KEEL_OF.has(item):
		return WBoat.lay_keel(self, item)   # boat building: a keel is laid on the shore, not launched
	var k := {"raft": "raft", "sloop": "sloop", "longboat": "longboat"}.get(item, "") as String
	if k == "":
		return false
	if player.vessel != null or player.mount != null:
		hud.notify("Get down first.")
		return false
	var at := player.global_position
	var best := Vector3.INF
	for ring in range(1, 8):
		var r := ring * 2.5
		for j in 16:
			var a := TAU * j / 16.0
			var q := at + Vector3(cos(a), 0, sin(a)) * r
			if terrain.is_water(q.x, q.z, 1.2 if k == "raft" else 1.8):
				best = Vector3(q.x, WIsles.SEA_Y, q.z)
				break
		if best != Vector3.INF:
			break
	if best == Vector3.INF:
		hud.notify("Launch it from the shore: stand at the water's edge.")
		return false
	if inv.take(item, 1) < 1:
		return false
	var to := best - at
	shared("_rq_launch", [Net.me(), k, best, atan2(to.x, to.z)])
	hud.notify("You push the %s into the water." % str(WBoat.KINDS[k].name).to_lower())
	sfx("carve", -8, best, 0.7)
	return true


func _rq_launch(_by: int, k: String, p: Vector3, yaw: float) -> void:
	if not Net.authority():
		return
	var bid := boat_next
	boat_next += 1
	shared("_w_boat", [bid, k, p, yaw, float(WBoat.KINDS[k].hp)])


func _w_vault_build(id: String) -> void:
	if vaults:
		vaults.build(id)


func _w_vault_gate(id: String, room: int) -> void:
	if vaults:
		vaults.open_gate(id, room)


func _w_vault_wind(id: String, frac: float, manned: int) -> void:
	if vaults:
		vaults.wind_shown(id, frac, manned)


func _w_vault_done(id: String, d: int, shares: Array) -> void:
	if vaults:
		vaults.done(id, d, shares)


func _w_boat_lamp(bid: int, on: bool) -> void:
	if boats.has(bid) and is_instance_valid(boats[bid]):
		boats[bid].set_lamp(on)


func _w_fleet(at: Vector3, yaw: float, d: int, ship := -1) -> void:
	if deep:
		deep.build_fleet(at, yaw, d, ship)


func _w_fleet_gone() -> void:
	if deep:
		deep.clear_fleet()
		hud.notify("With the dawn the grey ship is gone, as if it had never been.")


func _w_boat(bid: int, k: String, p: Vector3, yaw: float, hp: float, extra := {}) -> void:
	if boats.has(bid) and is_instance_valid(boats[bid]):
		return
	boat_next = maxi(boat_next, bid + 1)
	var b: WBoat = (WAirship.new() if k == WAirship.KIND else WBoat.new()).setup(self, bid, k)
	b.yaw = yaw
	b.hp = hp
	b.extra_set(extra)   # the Rag-Bag's parts and oil; a boat on the stocks, how far it is built
	add_child(b)
	b.global_position = p
	b.net_set(p, yaw, 0.0, 0)
	boats[bid] = b
	if ready_world:
		autosave_soon(5.0)


## Interact on a boat: board it (the helm first), step off it. Holding it mends a hurt one (mend_boat).
func boat_used(b: WBoat) -> void:
	if b.stocks:
		b.stocks_used()
		return
	if b._slide > 0.0:
		return   # still sliding down into the water
	if b.riders.has(Net.me()):
		_leave_boat(b)
		return
	if player.mount:
		hud.notify("Get down from %s first." % mount_name())
		return
	if player.vessel != null:
		return
	if b.free_seat() < 0:
		hud.notify("There is no room aboard.")
		return
	shared("_rq_board", [b.id, Net.me()])


## Hold interact on a hurt boat: 4 wood mends a good part of it.
func mend_boat(b: WBoat) -> void:
	if b.hp >= float(b.spec.hp) - 1.0:
		return
	if inv.count("wood") < 4:
		hud.notify("You need 4 wood to mend it.")
		return
	inv.take("wood", 4)
	shared("_rq_boat_hp", [b.id, float(b.spec.hp) * 0.4])
	hud.notify("You mend the %s." % str(b.spec.name).to_lower())
	sfx("carve", -6, b.global_position)


func _rq_board(bid: int, by: int) -> void:
	if not Net.authority() or not boats.has(bid):
		return
	var b: WBoat = boats[bid]
	if b.riders.has(by) or b.stocks:
		return
	var seat := b.free_seat()
	if seat < 0:
		return
	var r := b.riders.duplicate()
	r[by] = seat
	shared("_w_riders", [bid, r])


func _rq_leave(bid: int, by: int) -> void:
	if not Net.authority() or not boats.has(bid):
		return
	var r: Dictionary = boats[bid].riders.duplicate()
	r.erase(by)
	shared("_w_riders", [bid, r])


func _w_riders(bid: int, r: Dictionary) -> void:
	if not boats.has(bid):
		return
	var b: WBoat = boats[bid]
	var was: bool = b.riders.has(Net.me())
	b.set_riders(r)
	if r.has(Net.me()) and not was:
		player.vessel = b
		player.velocity = Vector3.ZERO
		if int(r[Net.me()]) == 0:
			var how := "Steer with [%s] and [%s]. " % [Game.key_text("move_left"), Game.key_text("move_right")]
			if b is WAirship:
				how += "Hold [%s] to give it heat and climb, [%s] to let it down; [%s] and [%s] crank the propeller. It goes with the wind." % [Game.key_text("jump"), Game.key_text("soft"), Game.key_text("move_forward"), Game.key_text("move_back")]
			elif float(b.spec.sail) > 0.0:
				how += "[%s] raises the sail, [%s] lowers it; it runs best before the wind." % [Game.key_text("move_forward"), Game.key_text("move_back")]
			else:
				how += "[%s] and [%s] paddle." % [Game.key_text("move_forward"), Game.key_text("move_back")]
			hud.notify(how)
		else:
			_station_told(b)
	elif r.has(Net.me()) and was and player.vessel == b:
		_station_told(b)
	elif not r.has(Net.me()) and was and player.vessel == b:
		player.vessel = null


var _station_said := ""

## A rider is told what their station does, when they take it or move to another.
func _station_told(b: WBoat) -> void:
	var st := b.station_of(Net.me())
	if st == _station_said:
		return
	_station_said = st
	var t: String = WBoat.STATION_TEXT.get(st, "You sit aboard. Shoot from here.")
	if st == "sail":
		t = t % [Game.key_text("move_forward"), Game.key_text("move_back")]
	elif st == "stoker":
		t = t % Game.key_text("interact")
	hud.notify(t + " Hold [%s] on the boat to change station, press it to step off." % Game.key_text("interact"))


## A rider moves to a free station aboard.
func _rq_station(bid: int, by: int, to: int) -> void:
	if not Net.authority() or not boats.has(bid):
		return
	var b: WBoat = boats[bid]
	if not b.riders.has(by) or int(b.riders[by]) == 0 or to <= 0 or to >= int(b.spec.seats) or to in b.riders.values():
		return
	var r := b.riders.duplicate()
	r[by] = to
	shared("_w_riders", [bid, r])


func _w_boat_sail(bid: int, to: int) -> void:
	if boats.has(bid) and is_instance_valid(boats[bid]):
		boats[bid].sail_set(to)


## The lookout's call: everyone aboard hears what it is, where it lies and how far.
func _w_lookout(bid: int, at: Vector3, what: String, where: String) -> void:
	if not boats.has(bid) or not is_instance_valid(boats[bid]):
		return
	var b: WBoat = boats[bid]
	if not b.riders.has(Net.me()) or Net.dedicated:
		return
	var d := int(at.distance_to(b.global_position))
	hud.notify("Lookout: %s, %s, %d paces." % [what, where, d])
	sfx("bell", -14, null, 1.4)


## Off the boat: onto dry ground near it if there is any, or into the water beside it.
func _leave_boat(b: WBoat) -> void:
	shared("_rq_leave", [b.id, Net.me()])
	player.vessel = null
	_station_said = ""
	var at := b.global_position
	var spot := at + Vector3(b.global_transform.basis.x) * 2.5
	for ring in range(1, 6):
		var found := false
		for j in 12:
			var a := TAU * j / 12.0
			var q := at + Vector3(cos(a), 0, sin(a)) * ring * 2.5
			if not terrain.is_water(q.x, q.z, -0.2):
				spot = q
				found = true
				break
		if found:
			break
	spot.y = maxf(terrain.height_at(spot.x, spot.z), WIsles.SEA_Y - 1.0) + 0.3
	player.global_position = spot
	player.velocity = Vector3.ZERO


func _w_boat_move(bid: int, p: Vector3, yaw: float, sp: float, sl: int, fuel := -1.0) -> void:
	if not boats.has(bid):
		return
	var b: WBoat = boats[bid]
	if b.riders.has(Net.me()) and int(b.riders[Net.me()]) == 0:
		return   # it is ours to steer
	b.net_set(p, yaw, sp, sl)
	if fuel >= 0.0 and b is WAirship:
		(b as WAirship).fuel = clampf(fuel, 0.0, WAirship.TANK)   # the helm counts the oil it burns


## A change to a boat's hull, by how much: the host adds up several at once (two serpents in one breath) rightly.
func _rq_boat_hp(bid: int, change: float) -> void:
	if Net.authority() and boats.has(bid):
		var b: WBoat = boats[bid]
		shared("_w_boat_hp", [bid, clampf(b.hp + change, 0.0, float(b.spec.hp))])


func _w_boat_hp(bid: int, hp: float) -> void:
	if not boats.has(bid):
		return
	var b: WBoat = boats[bid]
	b.hp = hp
	b._refresh_prompt()
	if hp <= 0.0 and Net.authority() and not b is WAirship:
		shared("_w_boat_gone", [bid, true])   # (the Rag-Bag is not lost: it comes down, and is patched where it lies)


## Harm to a boat (only the host's count of it matters).
func hurt_boat(b: WBoat, amount: float) -> void:
	shared("_rq_boat_hp", [b.id, -amount])
	if b.riders.has(Net.me()):
		player.shake(0.3)
		hud.notify("The %s shudders." % str(b.spec.name).to_lower())


func _w_boat_gone(bid: int, wrecked: bool) -> void:
	if not boats.has(bid):
		return
	var b: WBoat = boats[bid]
	boats.erase(bid)
	if player.vessel == b:
		player.vessel = null
		player.global_position = b.global_position + Vector3(0, -0.5, 0)
		if wrecked:
			hud.notify("The %s breaks up under you. Swim for it." % str(b.spec.name).to_lower())
	if wrecked:
		sfx("crumble", -2, b.global_position)
	b.queue_free()
	if ready_world:
		autosave_soon(5.0)


## Boat building: a keel laid on the shore (WBoat.lay_keel). The host makes the boat, on the stocks.
func _rq_keel(_by: int, k: String, p: Vector3, yaw: float) -> void:
	if not Net.authority() or not WBoat.STAGES.has(k):
		return
	var bid := boat_next
	boat_next += 1
	shared("_w_boat", [bid, k, p, yaw, float(WBoat.KINDS[k].hp), {"stocks": true, "built": 1}])


## A stage added to a boat on the stocks, if it is the one it wants next. One brought for a stage another
## pilgrim has just added goes back into their pack.
func _rq_hull_stage(bid: int, k: String, at: int, by: int) -> void:
	if not Net.authority():
		return
	var b = boats.get(bid)
	if is_instance_valid(b) and b.stocks and b.kind == k and b.built == at:
		shared("_w_hull_built", [bid, at + 1, by])
		return
	var st: Array = WBoat.STAGES.get(k, [])
	if at < 0 or at >= st.size():
		return
	var back: Array = []
	for m in st[at].cost:
		back.append([m, int(st[at].cost[m])])
	Net.call_peer(by, "_w_give", [back])


func _w_hull_built(bid: int, n: int, by: int) -> void:
	if boats.has(bid) and is_instance_valid(boats[bid]):
		boats[bid].built_set(n, by)
		if ready_world:
			autosave_soon(3.0)


## A whole boat launched from the stocks into the water at p.
func _rq_hull_launch(bid: int, p: Vector3) -> void:
	if not Net.authority() or not boats.has(bid) or not is_instance_valid(boats[bid]) or not boats[bid].ready_to_launch():
		return
	if not terrain.is_water(p.x, p.z, 1.0) or p.distance_to(boats[bid].global_position) > WBoat.LAY_REACH + 4.0:
		return
	shared("_w_hull_launch", [bid, Vector3(p.x, WIsles.SEA_Y, p.z)])


func _w_hull_launch(bid: int, p: Vector3) -> void:
	if boats.has(bid) and is_instance_valid(boats[bid]) and boats[bid].stocks:
		boats[bid].launch_to(p)
		if ready_world:
			autosave_soon(5.0)


## The Rag-Bag's hull set down (WAirship.set_down): the host makes it, one to a world.
func _rq_air_new(_by: int, p: Vector3, yaw: float) -> void:
	if not Net.authority():
		return
	for b in boats.values():
		if b is WAirship and is_instance_valid(b):
			return
	var bid := boat_next
	boat_next += 1
	shared("_w_boat", [bid, WAirship.KIND, p, yaw, float(WBoat.KINDS[WAirship.KIND].hp), {"parts": ["hull"], "fuel": 0.0}])


## A part fitted to the Rag-Bag, if it is the one it wants next.
func _rq_air_part(bid: int, part: String) -> void:
	if not Net.authority() or not boats.has(bid) or not boats[bid] is WAirship:
		return
	var a: WAirship = boats[bid]
	if a.missing() != part:
		return
	shared("_w_air_parts", [bid, a.parts + [part]])


func _w_air_parts(bid: int, p: Array) -> void:
	if boats.has(bid) and boats[bid] is WAirship:
		(boats[bid] as WAirship).parts_set(p)
		if ready_world:
			autosave_soon(3.0)


## Oil into the Rag-Bag's burner, a flask poured from a pack: told to all as a change, so the helm (whose count
## of what it burns goes out with where it is) and those without a helm agree.
func _rq_air_fuel(bid: int, change: float) -> void:
	if Net.authority() and boats.has(bid) and boats[bid] is WAirship:
		shared("_w_air_fuel", [bid, clampf(change, 0.0, WAirship.TANK)])


func _w_air_fuel(bid: int, change: float) -> void:
	if boats.has(bid) and boats[bid] is WAirship:
		var a: WAirship = boats[bid]
		a.fuel_set(a.fuel + change)
		if ready_world:
			autosave_soon(5.0)


## Lost books may teach a better rig.
func boat_speed_mult() -> float:
	return (1.2 if flags.has("book_rigging") else 1.0) * (1.1 if flags.has("sea4_vane") else 1.0)   # Ronja's vane (WOpenSea)


# ================================================================== the riding cat

## Places a saved cat once the world is there; now and then sets a stray near a town while you have none.
func _cat_tick(delta: float) -> void:
	if not ready_world:
		return
	if not player.interact_pressed.is_connected(_on_interact_pressed):
		player.interact_pressed.connect(_on_interact_pressed)
	if cat == null and not _cat_saved.is_empty():
		cat = _cat_from(_cat_saved, 4.0)
		_cat_saved = {}
		_apply_skills()   # a Pack-Cat's places count from now on
	if horse == null and not _horse_saved.is_empty():
		_horse_from(_horse_saved)
		_horse_saved = {}
	if kit == null and not _kit_saved.is_empty():
		kit = _cat_from(_kit_saved, 6.0)
		_kit_saved = {}
	if Input.is_action_just_pressed("quick_heal") and not player.input_locked and not get_tree().paused:
		quick_heal()
	if Input.is_action_just_pressed("whistle") and not player.input_locked and skills.has_boon("rally"):
		rally()
	if Input.is_action_just_pressed("ears") and not player.input_locked and not get_tree().paused:
		toggle_ears()
	if Input.is_action_just_pressed("whistle") and not player.input_locked and cat:
		WWhistle.play(self)   # a real whistle, not a bell (0.40)
		cat.call_to(player)
		hud.notify("You whistle for %s." % cat.cat_name)
	_verbs_tick(delta)
	_salts_tick()
	_stray_t -= delta
	if _stray_t > 0.0:
		return
	_stray_t = 4.0
	if cat != null:
		if _stray:
			_stray.queue_free()
			_stray = null
		return
	if _stray and is_instance_valid(_stray):
		if _stray.global_position.distance_to(player.global_position) > 160.0:
			_stray.queue_free()
			_stray = null
		return
	# By day, near a town, a stray cat may be about
	var town := settlement_at(player.global_position, 120.0)
	if town == "" or night or randf() > 0.25 or not has_verb(1):
		return   # strays come near the towns once the first fire burns
	var a := randf() * TAU
	var at := player.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(22.0, 35.0)
	_stray = WCat.new().setup(self, WCat.FACES[randi() % WCat.FACES.size()], true)
	add_child(_stray)
	_stray.global_position = gpos(Vector2(at.x, at.z))


## A saved cat (or kit) set down in the world.
func _cat_from(s: Dictionary, off: float) -> WCat:
	var face := str(s.get("face", "_speeb"))
	if not face in WCat.FACES:
		face = "_speeb"
	var c := WCat.new().setup(self, face, false)
	c.cat_name = str(s.get("name", "Ember")).left(20)
	c.barding = str(s.get("barding", "")) if WCat.BARDING.has(str(s.get("barding", ""))) else ""
	c.hp = clampf(float(s.get("hp", WCat.HP_MAX)), 1.0, WCat.HP_MAX)
	c.fed_to = float(s.get("fed_to", 0.0))   # (older saves: unfed, no dawns at home, grown)
	c.home = clampi(int(s.get("home", 0)), 0, WCat.KIT_DAWNS)
	c.born = float(s.get("born", WCat.NOT_KIT))
	c.fit = clampf(float(s.get("fit", 0.0)), 0.0, WCat.FIT_MAX)   # (older saves: untrained)
	c.fit_ran = clampf(float(s.get("fit_ran", c.fit)), c.fit, WCat.FIT_MAX)
	c.ran_at = float(s.get("ran_at", world_hours()))
	c.breath = c.breath_top()
	c.wheel_pid = WCat.LOOK_WHEEL if bool(s.get("wheel", false)) else -1   # (back in its wheel, once the camp stands)
	add_child(c)
	var pos = s.get("pos", [])
	var at := Vector2(player.global_position.x + off, player.global_position.z) if not (pos is Array and pos.size() == 2) else Vector2(float(pos[0]), float(pos[1]))
	c.global_position = gpos(at)
	c.lift_t = 30.0   # (onto a base's floor, once the camp is set down round it)
	return c


## Where a cat is kept at home: in a town, or within a burning campfire's ground (your place); or "".
func cat_home(c: WCat) -> String:
	if c == null:
		return ""
	var p := c.global_position
	if settlement_at(p, 20.0) != "":
		return "town"
	for pid in pieces:
		if pieces[pid].kind == "campfire" and burning(pid) and Vector2(pieces[pid].pos.x, pieces[pid].pos.z).distance_to(Vector2(p.x, p.z)) < WSettlers.GROUND:
			return "base"
	return ""


## Fed meat by hand, from the cat's screen: a day kept fed for each, three days at most.
func feed_cat(c: WCat) -> bool:
	if c == null or c.fed_left() > WCat.FEED_CAP - WCat.FEED_H:
		return false
	var f := WKitchen.first_held(inv, ["raw_meat", "meat", "roast"])
	if f != "":
		inv.take(f, 1)
		c.feed()
		sfx("carve", -12, c.global_position, 1.4)
		return true
	hud.notify("You have no meat to give %s." % c.cat_name)
	return false


## Each dawn: your cat, kept fed at home, settles; after KIT_DAWNS such dawns it has a kit.
func _kit_dawn() -> void:
	if Net.dedicated or cat == null or cat.wild or kit != null:
		return
	if cat_home(cat) == "" or cat.fed_left() <= 0.0:
		return
	cat.home += 1
	if cat.home < WCat.KIT_DAWNS:
		hud.notify("%s is well fed and settled at home." % cat.cat_name if cat.home == 1 else "%s is round and restless. A kit is coming." % cat.cat_name)
		return
	cat.home = 0
	_kit_born()


func _kit_born() -> void:
	var names := WCat.NAMES.filter(func(n): return n != cat.cat_name)
	kit = WCat.new().setup(self, cat.face if randf() < 0.6 else WCat.FACES[randi() % WCat.FACES.size()], false)
	kit.cat_name = names[randi() % names.size()]
	kit.born = world_hours()
	add_child(kit)
	var at := cat.global_position + Vector3(1.6, 0, 1.2)
	kit.global_position = Vector3(at.x, WSteer.stand_y(self, at, [player.get_rid()]), at.z)
	sfx("choir", -12, null, 1.6)
	hud.title_card("A kit is born", "%s's kit, %s" % [cat.cat_name, kit.cat_name])
	hud.notify("%s has had a kit. It will follow you, and in four days it will be big enough to ride." % cat.cat_name)
	autosave_soon(2.0)


## Interact on the kit: petted while small; grown, it is saddled and carries you, and your other cat waits.
func _kit_used() -> void:
	if kit.young():
		hud.notify(["%s butts its head against your hand." % kit.cat_name, "%s purrs like a kettle." % kit.cat_name, "%s chews your sleeve." % kit.cat_name][randi() % 3])
		return
	var was := cat
	dismount()
	cat = kit
	kit = was
	cat._refresh()
	if kit:
		kit._refresh()
	_apply_skills()
	ride()
	hud.notify("%s is grown, and carries you now.%s" % [cat.cat_name, (" %s waits here." % kit.cat_name) if kit else ""])
	autosave_soon(2.0)


## Interact on a cat: a stray is fed (three meals win it over); your own is mounted.
func cat_used(c: WCat) -> void:
	if c == kit and kit != null:
		_kit_used()
		return
	if c.wild:
		var food := WKitchen.first_held(inv, ["raw_meat", "meat", "roast"])
		if food == "":
			hud.notify("The cat sniffs your hands and finds nothing. It would take meat.")
			return
		inv.take(food, 1)
		c.fed += 1
		c._shy = 0.0
		sfx("carve", -12, c.global_position, 1.4)
		if c.fed < 3:
			hud.notify("The cat eats, and watches you. (%d of 3)" % c.fed)
			c._refresh()
			return
		c.wild = false
		c.cat_name = WCat.NAMES[randi() % WCat.NAMES.size()]
		cat = c
		_stray = null
		c._refresh()
		_apply_skills()   # a Pack-Cat carries from now on
		sfx("choir", -10, null, 1.4)
		hud.say("The cat is yours. Its name is %s, unless you give it another. Hold [%s] on it to name it and fit its barding." % [c.cat_name, Game.key_text("interact")], 6.0)
		return
	if c != cat:
		return
	if not c.can_ride():
		# Meat soothes a hurt cat at once
		var f := WKitchen.first_held(inv, ["roast", "meat", "raw_meat"])
		if f != "":
			inv.take(f, 1)
			c.feed()
			c._rest = 0.0
			c.hp = minf(WCat.HP_MAX, c.hp + 40.0)
			c._refresh()
			hud.notify("%s eats, and lets you up again." % c.cat_name)
			ride()
			return
		hud.notify("%s is hurt and will not carry you for %d seconds. Meat would soothe it." % [c.cat_name, ceili(c._rest)])
		return
	ride()


func cat_menu(c: WCat) -> void:
	if c == cat or (c == kit and kit != null):
		ui.open_cat(c)


func ride() -> void:
	if cat == null or player.mount:
		return
	player.global_position = cat.global_position + Vector3(0, 0.3, 0)
	player.yaw = cat.rotation.y - PI
	player.mount = cat
	cat.out_of_wheel()
	cat.ridden = true
	cat._refresh()
	sfx("carve", -12, null, 0.8)


## Up onto the Lamp-Horse (WHorse), as onto a cat.
func ride_horse() -> void:
	if horse == null or player.mount or player.vessel != null or horse.wrecked():
		return
	player.global_position = horse.global_position + Vector3(0, 0.3, 0)
	player.yaw = horse.rotation.y - PI
	player.mount = horse
	horse.ridden = true
	horse._last = horse.global_position
	horse._refresh()
	sfx("carve", -10, null, 0.6)


## Down from whatever is ridden, the cat or the Lamp-Horse.
func dismount() -> void:
	var m = player.mount
	if m == null:
		return
	player.mount = null
	m.ridden = false
	var side := player.global_transform.basis.x * 1.4
	# Set down where you sat, on the floor you rode onto (by the land alone, it sank through a base's floor)
	var at: Vector3 = player.global_position
	m.global_position = Vector3(at.x, WSteer.stand_y(self, at, [player.get_rid()]), at.z)
	player.global_position += side
	m._refresh()


## (0.52) Whether a great one stands where a blow came from (WHorse.struck: only theirs hurt the Lamp-Horse).
func great_near(from: Vector3, reach := 8.0) -> bool:
	for e in enemies:
		if is_instance_valid(e) and e is LesserSpeeb and e.boss != "" and e.is_alive() and e.global_position.distance_to(from) < reach + float(e.spec.get("radius", 1.0)):
			return true
	return false


## What the pilgrim rides, as a message names it: "your cat" or "the Lamp-Horse".
func mount_name() -> String:
	return "the Lamp-Horse" if player.mount is WHorse else "your cat"


func _horse_from(s: Dictionary) -> void:
	var h: WHorse = WHorse.new().setup(self)
	h.from_data(s)
	if h.parts.is_empty():
		h.free()
		return
	horse = h
	add_child(h)
	var pos = s.get("pos", [])
	var at := Vector2(player.global_position.x + 3.0, player.global_position.z) if not (pos is Array and pos.size() == 2) else Vector2(float(pos[0]), float(pos[1]))
	h.global_position = gpos(at)
	h.lift_t = 30.0   # (onto a base's floor, once the camp is set down round it)
	h._last = h.global_position
	h._refresh()


func _on_interact_pressed() -> void:
	# Riding, with nothing in front to use: get down
	if player.mount and player.target == null and not player.input_locked:
		dismount()


## how: what struck, for the wound it may leave (WWounds.wound_for); "" leaves none.
func damage_player(amount: float, from: Vector3, how := "") -> void:
	if failing or downed or _pfail or Net.dedicated or (dev and dev.god):
		return
	var lethal := amount >= 9000.0   # drowned or fallen: no armour, guard, mount or boat takes any of that
	if not lethal and player.dodge_t > 0.0 and from.distance_to(player.global_position) < 6.0 and round_at == Vector3.INF and not underfoot:
		# Stepped aside in time
		hud.hitmarker(false, true)
		return
	# Bulwark (the eighth fire): the beacons' blessing takes the first blow of each night
	if night and not lethal and not bulwark_spent and has_verb(8) and amount > 0.5:
		bulwark_spent = true
		sfx("bell", -6, null, 1.3)
		hud.hitmarker(false, true)
		hud.notify("The beacons' blessing takes the blow. It will not again until tomorrow night.")
		return
	# Sister Hanne's blessing (the Lamp-Walk): the first blow of the night after the one among them is sent away
	if not lethal and amount > 0.5 and lamp_walk and lamp_walk.bless_takes():
		sfx("bell", -6, null, 1.3)
		hud.hitmarker(false, true)
		return
	# (0.52, the systems review B1, B2) A round knows where it struck: head, trunk, arm or leg by its height on the
	# body, and only the pieces worn over that place guard it. Every other blow lands by the dice, on all one wears.
	var place: String = WArms.place_at(player, round_at) if round_at != Vector3.INF else ""
	var guard: float = WArms.guard_at(arms, place) if place != "" else WArms.worn(arms).guard
	amount *= Game.difficulty_scale("damage") * skills.harm_mult() * (1.0 - guard) * alchemy.harm_mult()
	if WRules.sworn("vow_glass"):
		amount *= 1.5
	amount *= TIER_HARM[tier_at(from) - 1] * vow_mult(from, 1.25) * (ISLE_HARM if isle_armed(from) else 1.0)
	amount *= 1.0 - 0.2 * power_k("gilt")
	if night:
		amount *= 1.0 - 0.15 * power_k("still")   # the Keeper's Lamp (the Voice Below's trophy)
	var wpn = player.weapon
	if wpn and wpn.guarding and wpn.enabled and not lethal:
		# The blade is raised: a blow from the front is turned, and it costs breath
		var to := from - player.global_position
		to.y = 0
		var fwd := -player.global_transform.basis.z
		if to.length() < 0.1 or fwd.dot(to.normalized()) > 0.3:
			if player.spend(minf(40.0, 6.0 + amount * 0.6)):
				amount *= 0.25
				sfx("parry", -4)
				player.shake(0.15)
				hud.hitmarker(false, true)
				if amount < 1.0:
					return
	# Aboard, a heavy blow lands on the boat as well
	if not lethal and player.vessel != null and is_instance_valid(player.vessel) and amount >= 10.0:
		hurt_boat(player.vessel, amount * 0.6)
	# Riding, the cat takes half of the blow; hurt out, it throws its rider and runs off a while
	if player.mount == cat and cat and not lethal:
		if cat.take(amount * 0.5):
			dismount()
			hud.notify("%s throws you and will not carry you for %d seconds. Meat would soothe it." % [cat.cat_name, int(WCat.REST_HURT)])
			hud.say("%s throws you and bolts. It will be back when it has licked its wounds." % cat.cat_name, 4.0)
			cat.call_to(player)
			cat._call = false
		amount *= 0.5
	# (0.52) Riding the Lamp-Horse, a great one's blow lands on the machine as well, and can wreck it
	if player.mount == horse and horse and not lethal and horse.struck(amount, great_near(from)):
		dismount()
		sfx("hit_metal", 0)
		hud.say("The blow buckles the Lamp-Horse under you. Mend it with scrap and hide before it will carry you again.", 4.0)
	# Plate worn on the body (or the helm, now and then) soaks part of the blow and wears down
	var pt := WArms.plate_take(arms, amount, randf() < 0.25 if place == "" else place == "head", how, round_gun, -1.0, place) if not lethal else [amount, false, ""]
	if pt[0] < amount:
		amount = pt[0]
		sfx("gs_hit_armour_s" if str(pt[2]) == "weave" else "hit_metal", -10)
		_armour_hud()
		if pt[1]:
			hud.say("Your armour has broken. Mend it at a workbench.", 4.0)
			sfx("hit_metal", 0)
	player.shake(0.45)
	if skills.rank("last_light") > 0:
		for i in lit:
			if player.global_position.distance_to(beacon_nodes[i].pos) < 150.0:
				amount *= 0.5
				break
	player.health -= amount
	if player.health <= 0.0 and skills.rank("second_wind") > 0 and skills.second_wind_day != day:
		skills.second_wind_day = day
		player.health = player.max_health / 3.0
		sfx("bell", -6)
		hud.say("The blow should have ended you. Something in you refuses.", 4.0)
	_regen_wait = 7.0
	var local := player.global_transform.basis.inverse() * (from - player.global_position)
	hud.damage_from(atan2(local.x, -local.z))
	sfx("hurt", -2)
	hud.set_health(maxf(player.health, 0.0) / player.max_health, true)
	hud.hurt_flash()
	var push := player.global_position - from
	push.y = 0
	player.velocity += push.normalized() * 3.0
	if player.health <= 0.0:
		health_gone("You fell in the dust, and the forms went on without you.")
	elif not lethal:
		wounds.struck(amount, how, place)


## The last of one's health is gone, to a blow or to a deep bleed: down, for a friend to raise, or fallen.
func health_gone(message: String) -> void:
	if player.health <= 0.0:
		if Net.online and targets().size() > 0:
			_bleed_t = scars.on_down()   # a second fall in one night bleeds out sooner (0.42)
			_give_up_t = 0.0
			dismount()
			wounds.stop()
			wounds.stanched = false
			_go_down()
		else:
			_perish(message)


## What struck is worked out here, where the foe that struck stands for certain, and sent with the harm.
func hurt_target(t: Node3D, amount: float, from: Vector3, how := "") -> void:
	super.hurt_target(t, amount, from, how if how != "" else WWounds.how_of(enemies, from))


func _wound_codes() -> Array:
	return wounds.codes()


func _tending() -> String:
	return wounds.at_work()


## Someone has held the treat key over a wounded friend for its whole time. The host allows it only if both are here,
## within reach, and the friend's own pose tells of that wound; then the friend's machine closes it and the helper's
## item is spent.
func _rq_treat(by: int, friend: int, code: String, item: String) -> void:
	if not Net.authority():
		return
	var at := _where(by)
	var to := _where(friend)
	if by == friend or at == Vector3.INF or to == Vector3.INF or at.distance_to(to) > WWounds.REACH + 2.0:
		return
	var known: Array = wounds.codes() if friend == Net.me() else avatars[friend].hurts
	if not code in known or not WWounds.care_of_code(code).any(func(c): return c[0] == item):
		return
	if friend != Net.me():
		avatars[friend].hurts.erase(code)   # two who help at once: the second keeps their bandage
	Net.call_peer(friend, "_w_treated", [by, code, item])
	Net.call_peer(by, "_w_treat_ok", [item])


## A pilgrim has bound a downed Hearthless (LesserSpeeb.treated): the host sees that they are there and he can be helped,
## and says so to everyone. He says his thanks, such as they are, leaves what he carries, and goes. It counts for as much
## as putting him down: with the town whose roads he was on, and for what it teaches.
func _rq_foe_bind(by: int, nid: int) -> void:
	if not Net.authority():
		return
	var e = foe_by_net(nid)
	var at := _where(by)
	if e == null or at == Vector3.INF or at.distance_to(e.global_position) > WWounds.REACH + 2.0 or not e.can_be_bound() or e.has_meta("spared"):
		return
	e.bound()
	FoeCare.of(e).leave(e, "spared")
	var rr := RandomNumberGenerator.new()
	rr.randomize()
	_rq_satchel(by, e.global_position + Vector3(0.7, 0, 0), Items.roll("corpse", 2, rr) + Items.roll("camp", 1, rr), false)
	flags["hl_spared"] = int(flags.get("hl_spared", 0)) + 1
	WSpared.let_go(self, e.wound_voice(), str(e.kind))
	shared("_w_foe_bound", [nid, by, WVoices.wounded_line(e.wound_voice(), "after")])


func _w_foe_bound(nid: int, by: int, line: String) -> void:
	var e = foe_by_net(nid)
	if e == null:
		return
	e.set_meta("spared", by)
	WNews.note(self, "band")   # word of it gets about: the towns talk of the one who let a bandit go
	get_tree().create_timer(1.6, false).timeout.connect(func():
		if is_instance_valid(e) and e.is_alive():
			e.say_wounded("after", line))
	if by != Net.me():
		return
	award("kill", TIER_XP[clampi(tier_at(e.global_position), 1, TIER_XP.size()) - 1])
	var near_town := town_roads.town_near(e.global_position, WTownRoads.SAFETY_REACH)
	if near_town != "":
		shared("_w_safety", [near_town, WTownRoads.SAFETY_KILL, Net.my_name()])
	WPlaylog.note("Bound a %s" % str(e.spec.name))


## One who was let go waits by the road (WSpared.meet).
func _w_spared(at: Vector3, voice: String, kind: String, camp: Vector3, camp_name: String) -> void:
	if is_instance_valid(WSpared.now):
		WSpared.now.queue_free()
	var s := WSpared.new().setup(self, at, voice, kind, camp, camp_name)
	add_child(s)
	if not Net.dedicated and player.global_position.distance_to(at) < 160.0:
		hud.notify("Someone stands by the road to the %s, and waves." % WPlaces.dir_word(Vector2(player.global_position.x, player.global_position.z), Vector2(at.x, at.z)))


## A pilgrim has heard him out. The first to do so is enough for the fellowship.
func _rq_spared_heard(by: int) -> void:
	var s := WSpared.now
	var at := _where(by)
	if not Net.authority() or not is_instance_valid(s) or s.leaving or at == Vector3.INF or at.distance_to(s.global_position) > 12.0:
		return
	flags["hl_back"] = true
	flags.erase("hl_due")
	shared("_w_spared_told", [s.camp, s.camp_name, by])


func _w_spared_told(camp: Vector3, camp_name: String, by: int) -> void:
	flags["hl_back"] = true
	if is_instance_valid(WSpared.now):
		WSpared.now.leave()
	if not map_marks.any(func(m): return Vector2(m[0].x - camp.x, m[0].z - camp.z).length() < 60.0):
		_w_mark(Vector3(camp.x, 0, camp.z), by)
	hud.notify("The Hearthless hold %s. It is marked on your map." % camp_name)
	autosave_soon(3.0)


func _w_spared_gone() -> void:
	if is_instance_valid(WSpared.now):
		WSpared.now.queue_free()


func foe_by_net(nid: int):
	var e = foes.get(nid)
	return e if is_instance_valid(e) and e.is_alive() else null


## Where one of the fellowship stands, as this machine knows it (INF when it does not).
func _where(id: int) -> Vector3:
	if id == Net.me() and not Net.dedicated:
		return player.global_position
	var a = avatars.get(id)
	return a.global_position if a != null and is_instance_valid(a) else Vector3.INF


func _w_treated(by: int, code: String, item: String) -> void:
	wounds.helped(by, code, item)


func _w_treat_ok(item: String) -> void:
	inv.take(item, 1)
	sfx("cloth", -3, null, 0.8)


## How whole the worn plate is, shown as a thin bar over health (hidden when none is worn).
func _armour_hud() -> void:
	var have := 0.0
	var whole := 0.0
	for slot in ["head", "body", "hands", "feet"]:
		var left := WArms.plate_left(arms, slot)
		if left >= 0.0:
			have += left
			whole += float(WArms.WEAR[str(arms.wear[slot])].plate)
	hud.set_armour(have / whole if whole > 0.0 else -1.0)


func fail(message: String, _sound := "deny") -> void:
	_perish(message)


func on_fall() -> void:
	player.place(gpos(Vector2(player.global_position.x, player.global_position.z)) + Vector3(0, 1, 0), player.yaw)


func net_wipe() -> void:
	if downed:
		_perish("Every one of you fell. The night closed over the place where you stood.")


func _check_wipe() -> void:
	pass


## Death in the waste: what was carried is left where you fell, and you wake where you last slept.
func _perish(message: String) -> void:
	if _pfail:
		return
	WEars.of(self).clear()
	dismount()
	if player.vessel != null and is_instance_valid(player.vessel):
		_leave_boat(player.vessel)   # or the boat would carry them on, and they would wake aboard it
	_burn = 0.0
	_slow = 0.0
	_freeze = 0.0
	_blind = 0.0
	meals.clear()
	_meal_stats()
	life_kills = 0
	_lose_streaks()
	_pfail = true
	if night:
		_fell_tonight = true   # a named night gives nothing at dawn to one who fell in it
	shared("_w_fell", [Net.me()])
	WPlaylog.note("Fell: %s %s" % [message.replace("\n", " "), _pace_where(player.global_position)])
	player.input_locked = true
	if ui:
		ui.close_all()
	# What the fall leaves (0.42): a wound, knocked gear, a rusty hand, the dark's memory
	var after: Array = scars.on_perish()
	wounds.clear()
	var drop: Array = []
	var keep := WRules.get_rule("death") == 1
	if not keep:
		for id in inv.kit:
			drop.append([id, int(inv.kit[id])])
		inv.kit = {}
		for q in Inventory.QUICK:   # the quickslots fall with the pack
			if inv.quick[q] != null:
				drop.append([inv.quick[q].id, int(inv.quick[q].n)])
				inv.quick[q] = null
	for i in inv.slots.size():
		var s = inv.slots[i]
		if not keep and s != null and Items.info(s.id).kind != "tool" and Items.info(s.id).kind != "quest":
			drop.append([s.id, int(s.n)])
			inv.slots[i] = null
	inv.changed.emit()
	if not drop.is_empty():
		shared("_rq_satchel", [Net.me(), player.global_position, drop, true])
		# Kept at once, empty-handed, so leaving the game before waking cannot keep both the pack and the satchel
		if not Net.dedicated and world_uid != "" and _refuse == "":
			var cd := char_data().duplicate(true)
			cd["pos"] = respawn_point()
			cd["hp"] = player.max_health * WFalls.WAKE_HP   # as one wakes (below): leaving during the fall must not heal
			cd["food"] = maxf(food, 10.0)
			cd["rest"] = maxf(rest, 10.0)
			_save_wait()
			Game.write_safe(_char_path(), var_to_str(cd))
	await hud.fade_to(1.0, 1.4)
	hud.clear_say()
	hud.raise_text(true)
	hud.say(message + ("" if keep else "\nWhat you carried lies where you fell."), 5.0)
	var where := "your bedroll" if bedroll != null and builder.near_kind(bedroll, "bedroll", 1.0) and bed_mine_or_free(bed_at(bedroll)) else "the nearest town"
	for left in range(5, 0, -1):
		hud.set_banner("", "You will wake at %s in %d" % [where, left])
		await get_tree().create_timer(1.1, false).timeout
	hud.set_banner("", "")
	hud.raise_text(false)
	if downed:
		_rise(1.0)
	player.place(respawn_point(), player.yaw)
	# One wakes hurt (0.42), with the rounds one fell with, as hungry and as tired as before (never so low that
	# hunger or weariness fells one again at once). Only an empty gun finds a few rounds, so one is never unarmed.
	player.health = player.max_health * WFalls.WAKE_HP
	if player.weapon.shells <= 0:
		player.weapon.shells = player.weapon.capacity()
		after.append("You find a few loose rounds in your coat.")
	if twist_cotton():
		after.append("You twist fresh cotton for your ears from your shirt's hem.")
	food = maxf(food, 10.0)
	rest = maxf(rest, 10.0)
	_regen_wait = 7.0
	hud.set_health(WFalls.WAKE_HP, true)
	player.input_locked = false
	_pfail = false
	hud.fade_to(0.0, 1.5)
	for i in after.size():
		get_tree().create_timer(1.5 + 2.5 * i, false).timeout.connect(func():
			if is_instance_valid(self):
				hud.notify(after[i]))
	var seen := _dream_reveal(player.global_position)
	if seen != "":
		hud.notify("In the dark you glimpsed %s. It is now on your map." % seen)


var _radio_t := 240.0
var _radio_warned := -1


var _dusk_warned := -1
var _dusk_bell := -1
var dusk_mark := []   ## [where, label]: the nearest town, on the compass from the dusk warning until dawn or arrival

## The town's reach (0.41): two hours before dusk, word of the nearest town and how far; at dusk its bell,
## faint from far out. The town stays on the compass until one is inside a watch or the dawn comes.
func _dusk_tick() -> void:
	if not ready_world or _pfail or downed or not is_instance_valid(player):
		return
	var p := player.global_position
	if not dusk_mark.is_empty() and (not night and clock < weather.dusk() - 2.5 or settlement_at(p, TOWN_SAFE) != ""):
		dusk_mark = []
	if not night and clock >= weather.dusk() - 2.0 and clock < weather.dusk() and _dusk_warned != day:
		_dusk_warned = day
		var k := nearest_town(p)
		if k != "" and not sheltered_at(p) and reach_band(p) >= 1:
			var tp := gpos(WPlaces.spos(k))
			var d := int(round(reach_of(p) / 10.0)) * 10
			dusk_mark = [tp, WPlaces.SETTLEMENTS[k].name]
			var b := reach_band(p)
			hud.notify("Dusk is coming. %s is the nearest town, about %d paces %s. Out here is %s." % [WPlaces.SETTLEMENTS[k].name, d,
				WPlaces.dir_word(Vector2(p.x, p.z), Vector2(tp.x, tp.z)), REACH_NAMES[b]])
	if night and _dusk_bell != day and clock >= weather.dusk() and clock < weather.dusk() + 0.5:
		_dusk_bell = day
		var k := nearest_town(p)
		if k != "":
			var tp := gpos(WPlaces.spos(k))
			var far := clampf(reach_of(p) / 900.0, 0.0, 1.0)
			sfx("bell", lerpf(-6.0, -24.0, far), null, 0.62)
			if reach_band(p) >= 2:
				hud.notify("Far off, %s rings its bell for the night." % WPlaces.SETTLEMENTS[k].name)


## The nearest town on this side of the sea (its own shore's, out past it), or "".
func nearest_town(p: Vector3) -> String:
	var best := ""
	var bd := INF
	for k in WPlaces.SETTLEMENTS:
		if not WPlaces.settle_at.has(k):
			continue
		var d := Vector2(p.x, p.z).distance_to(WPlaces.spos(k))
		if d < bd:
			bd = d
			best = k
	return best


## The ash-radio, carried: now and then a call for help nearby, and at dusk word of the night to come.
func _radio_tick(delta: float) -> void:
	_dusk_tick()
	if not ready_world or _pfail or inv.count("ash_radio") <= 0:
		return
	_radio_t -= delta
	if _radio_t <= 0.0:
		_radio_t = randf_range(240.0, 360.0)
		shared("_rq_broadcast", [Net.me(), player.global_position])
	# An hour before dusk, what the night will be
	if not night and clock >= weather.dusk() - 1.0 and clock < weather.dusk() and _radio_warned != day:
		_radio_warned = day
		var n := nights + 1
		var theme := night_theme_for(n)
		var word := "The great raid comes tonight. Be near a fire." if great_night(n) \
			else ("Tonight: %s. %s" % [NIGHT_THEMES[theme].name, NIGHT_THEMES[theme].text] if theme != "" else "A plain night, they say. Keep your fire lit anyway.")
		hud.notify("The ash-radio crackles: " + word)
		sfx("bell", -16, null, 0.7)


func _rq_broadcast(by: int, near: Vector3) -> void:
	if not Net.authority() or events == null:
		return
	if not events.broadcast(near):
		Net.call_peer(by, "_w_radio_quiet", [])


func _w_radio_quiet() -> void:
	hud.notify("The ash-radio hisses. Nobody out there is calling just now.")


## Failure still pays: waking from a fall shows the nearest unknown lair or ruin.
func _dream_reveal(from: Vector3) -> String:
	var best := ""
	var bp := Vector3.ZERO
	var bd := 900.0
	for list in [lairs, ruins]:
		for r in list:
			var p: Vector3 = r.pos
			if is_revealed(p):
				continue
			var d := Vector2(p.x - from.x, p.z - from.z).length()
			if d < bd:
				bd = d
				bp = p
				best = str(r.get("name", "a ruin"))
	if best != "":
		_reveal_around(bp, 60.0)
	return best


## The fallen companion within reach, if any.
func _downed_near(reach := 3.0) -> Variant:
	var best = null
	var bd := reach
	for id in avatars:
		var av = avatars[id]
		if is_instance_valid(av) and av.downed:
			var d: float = av.global_position.distance_to(player.global_position)
			if d < bd:
				bd = d
				best = av
	return best


var _salts_hint := -1   ## the companion last told about the salts key, so it is said once


## Smelling salts at a fallen companion: walk up and press the revive key.
func _salts_tick() -> void:
	if Net.dedicated or downed or player.input_locked:
		return
	var av = _downed_near()
	if av == null:
		_salts_hint = -1
		return
	var has := inv.count("salts") > 0
	if _salts_hint != av.peer_id:
		_salts_hint = av.peer_id
		if has:
			hud.notify("%s is down. Press [%s] to use smelling salts." % [Net.name_of(av.peer_id), Game.key_text("revive")])
		else:
			hud.notify("%s is down. Hold [%s] on them to raise them." % [Net.name_of(av.peer_id), Game.key_text("interact")])
	if Input.is_action_just_pressed("revive"):
		if not has:
			hud.notify("You have no smelling salts.")
			return
		Net.revive(av.peer_id, raise_strength(true))
		hud.notify("You raise %s with the salts." % Net.name_of(av.peer_id))
		sfx("carve", -10, null, 1.6)


## Raising a fallen companion: smelling salts make it quick and leave them stronger.
func raise_hold() -> float:
	return 1.5 if inv.count("salts") > 0 else 5.0


func raise_strength(spend: bool) -> float:
	if spend:
		scars.on_raise_other()   # raising a friend takes it out of you (0.42)
	if inv.count("salts") > 0:
		if spend:
			inv.take("salts", 1)
			hud.notify("The salts are spent.")
		return 0.75
	return 0.3


func respawn_point() -> Vector3:
	if bedroll != null and builder.near_kind(bedroll, "bedroll", 1.0) and bed_mine_or_free(bed_at(bedroll)):
		return bedroll + Vector3(0, 0.6, 1.2)
	var best := gpos(WPlaces.spos("cinderwick"))
	var bd := INF
	for k in visited:
		if not WPlaces.settle_at.has(k):
			continue   # not a town (an isle's first landing, a shore looked on from the deck)
		var c := gpos(WPlaces.spos(k))
		var d := c.distance_to(player.global_position)
		if d < bd:
			bd = d
			best = c
	return best + Vector3(4, 0.5, 4)


# ================================================================== the map

func _reveal_around(p: Vector3, radius: float) -> void:
	var cell := REVEAL_HALF * 2.0 / REVEAL_N
	var ci := int((p.x + REVEAL_HALF) / cell)
	var cj := int((p.z + REVEAL_HALF) / cell)
	var rc := int(ceil(radius / cell))
	var changed := false
	for j in range(cj - rc, cj + rc + 1):
		for i in range(ci - rc, ci + rc + 1):
			if i < 0 or j < 0 or i >= REVEAL_N or j >= REVEAL_N:
				continue
			if Vector2(i - ci, j - cj).length() * cell <= radius and revealed[j * REVEAL_N + i] == 0:
				revealed[j * REVEAL_N + i] = 1
				changed = true
	if changed and ui:
		ui.map_dirty = true


func reveal_place(p: Vector2, radius: float) -> void:
	_reveal_around(Vector3(p.x, 0, p.y), radius)


func is_revealed(p: Vector3) -> bool:
	var cell := REVEAL_HALF * 2.0 / REVEAL_N
	var i := clampi(int((p.x + REVEAL_HALF) / cell), 0, REVEAL_N - 1)
	var j := clampi(int((p.z + REVEAL_HALF) / cell), 0, REVEAL_N - 1)
	return revealed[j * REVEAL_N + i] != 0


var _biome := ""


var _region := ""


func _visit_check() -> void:
	if lights:
		lights.local_tick()
	var bn := land_at(player.global_position)
	var region := terrain.region_name(player.global_position.x, player.global_position.z)
	if region != _region:
		hud.name_label.text = region   # top right of the HUD: the land you stand in (a far isle by its name, the open sea as the Grey Sea)
		if WPerf.on:
			WPerf.mark("region:" + region)
		var il := terrain.isle_at(player.global_position.x, player.global_position.z, 1.4)
		if _region != "":
			if region == WTerrain.SEA_NAME:
				hud.notify("The Grey Sea\nOpen water. Keep to a boat: a swimmer tires, and things live under it.")
			elif not il.is_empty() and region == il.name:
				var first_here := not visited.has("isle_" + str(il.key))
				if first_here:
					visited["isle_" + str(il.key)] = true
					sfx("jingle_find", -8)
					hud.title_card("", il.name)
					award("settlement")
					# Sent by Sigrun to see the three shores (WQuests "shores"): the shore has had word of you
					if quests.quests.has("main") and str(quests.step_of(quests.quests.main).get("t", "")) == "shores" and WBowls.of(str(il.key)).has("shore_word"):
						hud.say(str(WBowls.of(str(il.key)).shore_word), 8.0)
				# A Far Shore's way, the first time (WLands.WAY): how its weather and its sounds go
				var shore_way: String = ("\n" + str(WLands.WAY[bn])) if first_here and bn in WLands.SHORES and WLands.WAY.has(bn) else ""
				hud.notify("%s (danger %d of %d)\n%s%s%s" % [il.name, tier_at(player.global_position), tiers_known(), WIsles.THEMES[il.key].text, shore_way, land_warning(bn) if LAND_WARD.has(bn) else ""])
			else:
				# The first time in a land, its way too (WLands.WAY): how it changes the walking, the fighting, the finding
				var way: String = ("\n" + str(WLands.WAY[bn])) if WLands.WAY.has(bn) and not seen_biomes.has(bn) and bn != "ash" else ""
				hud.notify("%s (danger %d of %d)\n%s%s%s" % [WTerrain.BIOME_NAMES.get(bn, region), tier_at(player.global_position), tiers_known(), BIOME_TEXT.get(bn, ""), way, "" if gentle_at(player.global_position) else land_warning(bn)])
		_region = region
	if bn != _biome:
		_biome = bn
		if not seen_biomes.has(bn):
			seen_biomes[bn] = true
			if seen_biomes.size() > 1:
				award("biome")
	# The tar drags at you: you can still hurry, but not run full out
	player.speed_cap = 4.4 if bn == "marsh" and not warded("marsh") and not gentle_at(player.global_position) and settlement_at(player.global_position, 4.0) == "" else -1.0
	var k := settlement_at(player.global_position, 10.0)
	if k != "" and not visited.has(k):
		var first_far: bool = town_roads.far_town(k) and not visited.keys().any(func(v): return town_roads.far_town(str(v)))
		visited[k] = true
		shared("_rq_wanted_reached", [Net.me(), k])   # a far town posts once the fellowship has come to it
		if first_far:
			far_welcome()
		smokeways.on_found(WPlaces.SETTLEMENTS[k].name)
		sfx("jingle_find", -8)
		hud.title_card("", WPlaces.SETTLEMENTS[k].name)
		hud.notify(WPlaces.SETTLEMENTS[k].blurb)
		award("settlement")
		quests.on_event("reach", {})
		reach_stage("trades")
	for r in ruins:
		if not known_ruins.has(r.id) and player.global_position.distance_to(r.pos) < 40.0:
			known_ruins[r.id] = true
			smokeways.on_found(str(r.name))
			var tale := ruin_tale(r)
			if r.has("rare"):
				hud.title_card("A rare place", str(r.name))
				sfx("jingle_find", -8)
			if tale == "":
				hud.notify(r.name)
			elif str(r.id).begins_with("isle_"):
				hud.notify(tale)
			else:
				hud.notify("%s\n%s" % [r.name, tale])
			award("ruin", WRares.HOOK_XP if inv.count("home_hook") > 0 else 1.0)   # the Lamplighter's Hook (WRares)
			_survey_check(r)
	quests.on_event("move", {"pos": player.global_position})


# ================================================================== the fellowship

var _waiting_hello: Array = []
var _snap_sent := {}             ## host: when each newcomer was last sent the world (ticks)
const SNAP_RESEND_MS := 30000


func _rq_hello(by: int) -> void:
	if not Net.authority() or by == Net.me():
		return
	if not ready_world or world_uid == "":
		if not by in _waiting_hello:
			_waiting_hello.append(by)
		return
	# A newcomer on a slow link asks again before the first world has reached them; a second whole world
	# behind the first only doubles the wait (and the first is already on its way, ENet does not lose it)
	var now := Time.get_ticks_msec()
	if now - int(_snap_sent.get(by, -SNAP_RESEND_MS)) < SNAP_RESEND_MS:
		return
	_snap_sent[by] = now
	Net.send_snapshot(by, world_data())
	# Who is aboard what, so the newcomer sees them seated
	for bid in boats:
		if is_instance_valid(boats[bid]) and not boats[bid].riders.is_empty():
			Net.call_peer(by, "_w_riders", [bid, boats[bid].riders])
	# The events now under way, so the newcomer sees their smoke and can share what they give
	if events:
		for id in events.active:
			var ev: Dictionary = events.active[id]
			if not ev.get("done", false):
				Net.call_peer(by, "_w_event_start", [id, ev.kind, ev.pos])
				if float(ev.get("cond", 100.0)) < 100.0:
					Net.call_peer(by, "_w_event_step", [id, "cond", [float(ev.cond)]])   # what is left of a caravan's wagon
	if open_sea and not open_sea.ev.is_empty():
		var se: Dictionary = open_sea.ev
		Net.call_peer(by, "_w_sea4", ["start", [int(se.id), str(se.kind), se.pos, se.dir, str(se.who)]])
	_catch_up_fights(by)


## A newcomer who walks in while the fellowship is fighting sees the fight: the flames being kept at the
## beacons and the shrine-bowls, and the seventh night's raid on the camps (none of them are in the world's
## save, so the snapshot does not carry them). Polish pass, docs/polish/LOG.md.
func _catch_up_fights(by: int) -> void:
	if towns and not towns.hurt.hurt.is_empty():
		Net.call_peer(by, "_w_town", ["hurt_all", [towns.hurt.now()]])   # the townsfolk hurt at a wall tonight
	for i in vigils:
		Net.call_peer(by, "_w_vigil", [int(i), float(vigils[i])])
	for land in bowl_vigils:
		Net.call_peer(by, "_w_bowl_vigil", [str(land), float(bowl_vigils[land])])
	if not great.is_empty() and night:
		var spots: Array = great.get("spots", [])
		for c in spots:
			Net.call_peer(by, "_w_great", [c, str(great.get("host", "pilgrims"))])
		if spots.is_empty():
			Net.call_peer(by, "_w_great", [Vector3.INF, str(great.get("host", "pilgrims"))])


## A newcomer asks again now and then while nothing of the world has come (a first word may be lost).
func _hello_again() -> void:
	var t := 0.0
	while is_inside_tree() and snap_wait and Net.online:
		await get_tree().create_timer(1.0).timeout
		t += 1.0
		if _snap_parts.is_empty() and terrain == null and int(t) % 12 == 0:
			shared("_rq_hello", [Net.me()])


var snap_wait := false        ## a newcomer whose world is still arriving
var snap_queue: Array = []    ## what happened meanwhile, to be played once it has
var _snap_parts: Array = []
var _snap_taken := false      ## a newcomer's world has come whole: any copy after it is not raised again


func _w_snap_part(i: int, n: int, raw: int, part: PackedByteArray) -> void:
	if _snap_taken:
		return   # a second copy (the newcomer asked again while the first was on its way): raising it over the first breaks the land
	if n <= 0 or n > 4096 or raw <= 0 or raw > 512 * 1024 * 1024:
		return   # no world is this big: a damaged or hostile message, not to be unpacked
	if i == 0 or _snap_parts.size() != n:
		_snap_parts = []
		_snap_parts.resize(n)
	if i < 0 or i >= n:
		return
	_snap_parts[i] = part
	if hud and hud.loading.visible:
		# The newcomer's loading screen stays up: first the world comes over, then it is raised here
		hud.set_loading("The world is sent")
		hud.set_loading_progress(0.25 * (i + 1) / n)
	elif hud and n > 4:
		hud.set_banner("", "The waste is taking shape  %d%%" % int(100.0 * (i + 1) / n))
	for p in _snap_parts:
		if p == null:
			return
	var all := PackedByteArray()
	for p in _snap_parts:
		all.append_array(p)
	_snap_parts = []
	if hud and n > 4:
		hud.set_banner("", "")
	var d = bytes_to_var(all.decompress(raw, FileAccess.COMPRESSION_ZSTD))
	if not (d is Dictionary):
		push_warning("Wasteland: the world sent could not be read")
		return
	_snap_taken = true
	await _w_snapshot(d)
	snap_wait = false
	var q := snap_queue
	snap_queue = []
	for c in q:
		if has_method(c[0]):
			callv(c[0], c[1])


## Camps built close by the Crossing before it grew into a city (0.41): the ground there is levelled now, so each
## camp is set down on it again, once, everything in it moved by the same height. The city leaves the camps standing
## (WCity.build). Only what stood by the city's ground is touched.
func _resettle_camps(d: Dictionary) -> void:
	if int(d.get("gen", 1)) >= GEN_WIDE or not d.get("pieces") is Dictionary or not d.get("flags") is Dictionary or d.flags.has("city_ground"):
		return
	d.flags["city_ground"] = true
	var k := town_build.city_key()
	var c := WPlaces.spos(k)
	var reach: float = float(WPlaces.SETTLEMENTS[k].radius) + 60.0
	# What was dropped there, a fallen pilgrim's grave above all, is not left in a wall or under the ground
	if d.get("satchels") is Dictionary:
		for sid in d.satchels:
			if d.satchels[sid] is Array and d.satchels[sid][0] is Vector3:
				d.satchels[sid][0] = _clear_of_city(d.satchels[sid][0])
	var left: Array = []
	for pid in d.pieces:
		var p = d.pieces[pid]
		if p is Array and p.size() > 1 and p[1] is Vector3 and Vector2(p[1].x, p[1].z).distance_to(c) < reach:
			left.append(pid)
	while not left.is_empty():
		# One camp: all that stands within a few paces of something else of it
		var camp: Array = [left.pop_back()]
		var i := 0
		while i < camp.size():
			var a: Vector3 = d.pieces[camp[i]][1]
			for q in left.duplicate():
				if a.distance_to(d.pieces[q][1]) < 9.0:
					camp.append(q)
					left.erase(q)
			i += 1
		var low: Vector3 = d.pieces[camp[0]][1]
		for q in camp:
			if (d.pieces[q][1] as Vector3).y < low.y:
				low = d.pieces[q][1]
		var by := terrain.height_at(low.x, low.z) - low.y
		if absf(by) < 0.15:
			continue
		for q in camp:
			d.pieces[q][1] = (d.pieces[q][1] as Vector3) + Vector3(0, by, 0)


## Where a pilgrim last stood, if the city has not grown over it since (0.41): out of a terrace's walls, to the old
## ward's hearth, and never under its levelled ground.
func _clear_of_city(p: Vector3) -> Vector3:
	if city == null or not in_city(Vector2(p.x, p.z), 60.0):
		return p
	var off := Vector2(p.x, p.z) - WPlaces.spos(town_build.city_key())
	if city.plots.any(func(b): return WCity.dist_to(b, off) < 0.6):
		return gpos(WPlaces.spos(town_build.city_key())) + Vector3(6, 1.0, 6)
	return Vector3(p.x, maxf(p.y, terrain.height_at(p.x, p.z)), p.z)


func _w_snapshot(d: Dictionary) -> void:
	if terrain == null:
		_built_at = _pieces_at(d)
		# Raised a step at a time, as the host's was, so the window never hangs and the bar moves on
		_prog_from = 0.25
		await _make_world(int(d.get("seed", 1771)), int(d.get("gen", 1)), not Net.dedicated)
		_prog_from = 0.0
		player.place(spawn_pos, spawn_yaw)
	apply_world(d)
	ready_world = true
	_world_ready()
	Net.settled()
	player.set_physics_process(true)
	hud.notify("You stand in the same waste as the fellowship. Day %d." % day)


func net_left(id: int) -> void:
	super.net_left(id)
	# One who leaves is off any boat they were on
	if Net.authority():
		for bid in boats:
			if boats[bid].riders.has(id):
				_rq_leave(bid, id)
	autosave_soon(1.0)


# ================================================================== keeping it

func world_data() -> Dictionary:
	var mined := {}
	for nd in nodes:
		if nd.charges < int(NODE_KINDS[nd.kind].charges):
			mined[nd.id] = [nd.charges, nd.back]
	var pcs := {}
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		pcs[pid] = [pc.kind, pc.pos, pc.yaw, pc.hp, pc.get("open", false), {"name": pc.get("name", ""), "crop": pc.get("crop", ""), "sown": pc.get("sown", 0.0), "fuel": pc.get("fuel", -1.0), "tier": pc.get("tier", 0), "max": pc.get("max", -1.0), "style": pc.get("style", "camp"), "owner": pc.get("owner", ""), "hung": pc.get("hung", []), "flock": pc.get("flock", {})}]
	var crate_days := {}
	for id in crates:
		if int(crates[id].day) > -99:
			crate_days[id] = crates[id].day
	var sat := {}
	for sid in satchels:
		sat[sid] = [satchels[sid].pos, satchels[sid].grave, str(satchels[sid].get("owner", "")), int(satchels[sid].get("day", day)), bool(satchels[sid].get("keep", false))]
	return {
		"v": SAVE_FORMAT, "made_by": game_version(), "gen": world_gen, "uid": world_uid, "seed": world_seed, "day": day, "clock": clock, "ledger": ledger, "nights": nights, "night": night, "lit": lit, "flags": flags, "rep": rep, "safety": town_roads.safety, "deeds": town_roads.deeds,
		"pleas": town_roads.pleas, "plea_day": town_roads.plea_day,
		"mined": mined, "fell": woodcut.to_data(), "pieces": pcs, "piece_next": piece_next, "containers": containers, "crates": crate_days, "settlers": settlers.to_data(), "plans": build_plans,
		"satchels": sat, "satchel_next": satchel_next, "quests": quests.to_data(), "tracked": quests.tracked,
		"marks": map_marks, "rules": rules, "boats": _boats_data(), "boat_next": boat_next,
		"weather": [weather.kind, weather.left, sea.wind_ang if sea else 0.0],
		"smokeways": smokeways.to_data(), "births": births.to_data(), "wanted": wanted.to_data(),
		"festivals": festivals.to_data(), "bands": bands.to_data(), "chart": chart.to_data(),
	}


func _boats_data() -> Dictionary:
	var out := {}
	for bid in boats:
		var b: WBoat = boats[bid]
		if is_instance_valid(b):
			var ex: Dictionary = b.extra_data()
			out[bid] = [b.kind, Game.world_pos(b), b.yaw, b.hp] + ([ex] if b is WAirship or not ex.is_empty() else [])
	return out


func apply_world(d: Dictionary) -> void:
	# The uid names this pilgrim's character file (char_<uid>.dat), and a joiner is given it by the host:
	# letters, digits, - and _ only, so no world sent over the wire can point that file anywhere else
	world_uid = Net.clean_world_name(str(d.get("uid", world_uid))) if str(d.get("uid", world_uid)) != "" else ""
	day = int(d.get("day", 1))
	clock = float(d.get("clock", 7.0))
	nights = int(d.get("nights", 0))
	day = maxi(day, nights + 1)   # (worlds to 0.52 lost a day each night slept before midnight: given back)
	night = bool(d.get("night", false))
	lit = d.get("lit", [])
	flags = d.get("flags", {})
	_hearts_kept()
	rep = d.get("rep", {})
	town_roads.safety = d.get("safety", {}) if d.get("safety") is Dictionary else {}
	town_roads.deeds = d.get("deeds", {}) if d.get("deeds") is Dictionary else {}
	town_roads.pleas = d.get("pleas", {}) if d.get("pleas") is Dictionary else {}   # older saves: none sent yet; the next dawn asks
	town_roads.plea_day = d.get("plea_day", {}) if d.get("plea_day") is Dictionary else {}
	# (A joiner takes this from the host: an entry of the wrong shape is passed over, not a crash)
	for id in d.get("mined", {}):
		var m = d.mined[id]
		if not (m is Array and m.size() >= 2):
			continue
		_w_node(int(id), int(m[0]), int(m[1]))
	woodcut.from_data(d.get("fell", {}))
	for pid in d.get("pieces", {}):
		var p = d.pieces[pid]
		if not (p is Array and p.size() >= 5 and p[0] is String and p[1] is Vector3):
			continue
		builder._w_piece(int(pid), p[0], p[1], p[2], p[3], str(p[5].get("style", "camp")) if p.size() > 5 and p[5] is Dictionary else "camp")
		if p[4]:
			builder._w_door(int(pid), true)
		if p.size() > 5 and p[5] is Dictionary:
			if int(p[5].get("tier", 0)) > 0:
				builder._w_tier(int(pid), int(p[5].tier), float(p[3]))
			builder.set_max(int(pid), float(p[5].get("max", -1.0)))   # (older saves keep none: it is reckoned)
			_w_portal_name(int(pid), str(p[5].get("name", "")))
			_w_plant(int(pid), str(p[5].get("crop", "")), float(p[5].get("sown", 0.0)))
			if str(p[5].get("owner", "")) != "":
				_w_bed_owner(int(pid), str(p[5].owner), true)
			if p[5].get("flock") is Dictionary and not p[5].flock.is_empty():
				_w_flock(int(pid), p[5].flock)
			if p[5].get("hung") is Array and not p[5].hung.is_empty():
				_w_hang(int(pid), p[5].hung.filter(func(t): return POWERS.has(str(t))))
		# Fires laid before they burned wood start with a full three days
		if str(p[0]) in FIRE_KINDS:
			var f := float(p[5].get("fuel", -1.0)) if p.size() > 5 and p[5] is Dictionary else -1.0
			_w_fuel(int(pid), f if f >= 0.0 else world_hours() + FUEL_START)
	piece_next = int(d.get("piece_next", 1))
	containers = d.get("containers", {})
	settlers.from_data(d.get("settlers", []))
	_w_plans(d.get("plans", []))   # (older worlds have none)
	if d.get("ledger") is Dictionary and d.ledger.get("lines") is Array:
		ledger = {"day": int(d.ledger.get("day", -1)), "lines": (d.ledger.lines as Array).filter(func(l): return l is String)}
	births.from_data(d.get("births", {}))   # (older worlds have none: no child yet)
	wanted.from_data(d.get("wanted", {}))   # (older worlds have none: the towns post when they may)
	festivals.from_data(d.get("festivals", {}))   # (older worlds have none: the next season's turn names one)
	bands.from_data(d.get("bands", {}))   # (older worlds have none: the bands are laid as if new)
	chart.from_data(d.get("chart"))   # (older worlds have none: a blank chart)
	for id in d.get("crates", {}):
		_w_crate_day(id, int(d.crates[id]))
	for sid in d.get("satchels", {}):
		var sd = d.satchels[sid]
		if not (sd is Array and sd.size() >= 2 and sd[0] is Vector3):
			continue
		_w_satchel(sid, sd[0], sd[1], str(sd[2]) if sd.size() > 2 else "", int(sd[3]) if sd.size() > 3 else int(d.get("day", 1)), bool(sd[4]) if sd.size() > 4 else false)
	satchel_next = int(d.get("satchel_next", 1))
	var wd = d.get("weather", [])
	if wd is Array and wd.size() >= 3:
		weather.set_kind(str(wd[0]), float(wd[1]), float(wd[2]))
		weather.k = 0.0 if str(wd[0]) == "clear" else 1.0
	boat_next = maxi(boat_next, int(d.get("boat_next", 1)))
	var bd = d.get("boats", {})
	if bd is Dictionary:
		for bid in bd:
			var e = bd[bid]
			if e is Array and e.size() >= 4 and WBoat.KINDS.has(str(e[0])) and e[1] is Vector3:
				_w_boat(int(bid), str(e[0]), e[1], float(e[2]), float(e[3]), e[4] if e.size() > 4 and e[4] is Dictionary else {})
	rules = WRules.clean(d.get("rules"))
	Game.wrules = rules
	map_marks = []
	for m in d.get("marks", []):
		if m is Array and m.size() >= 2 and m[0] is Vector3:
			map_marks.append([m[0], int(m[1])])
	quests.from_data(d.get("quests", {}))
	smokeways.from_data(d.get("smokeways", {}))
	smokeways.announce.call_deferred()
	# One coming in late follows what the fellowship follows
	if not Net.authority() and quests.quests.has(str(d.get("tracked", ""))):
		quests.tracked = str(d.tracked)
		quests.refresh_hud()
	for i in lit:
		_light_beacon(i, true)
	_apply_time(true)


func char_data() -> Dictionary:
	return {
		"v": SAVE_FORMAT, "made_by": game_version(), "inv": _pack_kept(), "pouch": inv.pouch_data(), "smokes": smoke_stats, "shells": player.weapon.shells, "reserve": player.weapon.reserve, "arms": player.weapon.ammo_state(), "hp": player.health,
		"pos": safe_keep_pos(), "yaw": player.yaw, "revealed": Marshalls.raw_to_base64(revealed),
		"visited": visited, "known": known_ruins, "skills": skills.to_data(), "biomes": seen_biomes, "bedroll": bedroll, "warms": arms, "food": food, "rest": rest, "kindled": my_kindled() if ready_world else (kindled if kindled != null else []), "traces": traces_seen, "surveys": surveys, "slain": slain_kinds, "lore": lore, "completed": rewards_had, "paid": steps_paid,
		"guide": guide.step if guide else -1, "cat": cat.to_data() if cat else _cat_saved, "kit": kit.to_data() if kit else _kit_saved, "horse": horse.to_data() if horse else _horse_saved, "wendel_got": wendel_got, "post": post.to_data() if post else {}, "city_life": city_life.to_char() if city_life else {},
		"meals": meals, "rested": rested, "faith": player.relics.faith if player.relics else 0.0, "power": power, "power_left": power_left, "brews": alchemy.to_data(), "spirits": spirits.to_data(), "trade": trades.to_data(), "falls": scars.to_data(), "wounds": wounds.to_data(), "aid_kit": inv.kit_data(), "quick": inv.quick_data(), "cotton": true,
	}


func apply_char(d: Dictionary) -> void:
	if guide:
		guide.begin(int(d.get("guide", -1)))
	skills.from_data(d.get("skills", {}))
	_apply_skills()
	seen_biomes = d.get("biomes", {}) if d.get("biomes") is Dictionary else {}
	inv.pouch_from(d.get("pouch", []) if d.get("pouch") is Array else [])
	inv.kit_from(d.get("aid_kit"))   # (older saves: none)
	inv.quick_from(d.get("quick"))   # the quickslots (older saves: none)
	# A Pack-Cat's 8 places count only once the cat is here, and it is placed later than this: without room
	# for them now, whatever was kept in them was cut off on every load. (The pack never shrinks in play either.)
	var kept_inv = d.get("inv", [])
	if kept_inv is Array:
		inv.grow(mini(kept_inv.size(), skills.pack_size() + 8))
	inv.from_data(kept_inv if kept_inv is Array else [])   # (an older save's smokes and lights settle into the pouch)
	smoke_stats = d.get("smokes", {}) if d.get("smokes") is Dictionary else {}
	smokeways._house_item()
	smokeways.announce.call_deferred()
	arms = WArms.clean(d.get("warms"))
	_cat_saved = d.get("cat", {}) if d.get("cat") is Dictionary else {}
	_kit_saved = d.get("kit", {}) if d.get("kit") is Dictionary else {}   # (older saves: none)
	_horse_saved = d.get("horse", {}) if d.get("horse") is Dictionary else {}   # (older saves: none)
	wendel_got = bool(d.get("wendel_got", false))
	if post:
		post.from_data(d.get("post", {}))   # (older saves: none)
	if city_life:
		city_life.from_char(d.get("city_life", {}))   # (older saves: none)
	if horse:
		dismount()
		horse.queue_free()
		horse = null
	if cat:
		dismount()
		cat.queue_free()
		cat = null
	if kit:
		kit.queue_free()
		kit = null
	food = clampf(float(d.get("food", 100.0)), 0.0, 100.0)
	kindled = null
	if d.get("kindled") is Array:
		kindled = []
		for k in d.kindled:
			kindled.append(int(k))
	traces_seen = d.get("traces", {}) if d.get("traces") is Dictionary else {}
	surveys = d.get("surveys", {}) if d.get("surveys") is Dictionary else {}
	slain_kinds = d.get("slain", {}) if d.get("slain") is Dictionary else {}
	lore = clean_lore(d.get("lore"))   # (older saves: none)
	rewards_had = d.get("completed", {}) if d.get("completed") is Dictionary else {}
	_paid_known = d.get("paid") is Dictionary
	steps_paid = d.get("paid", {}) if _paid_known else {}
	_settle_owed()
	rest = clampf(float(d.get("rest", 100.0)), 0.0, 100.0)
	if player and player.relics:
		player.relics.faith = clampf(float(d.get("faith", 0.0)), 0.0, 1.0)   # a new pilgrim starts with none
	meals = {}
	if d.get("meals") is Dictionary:
		for k in d.meals:
			var m = d.meals[k]
			if Items.info(k).has("meal") and m is Array and m.size() == 2:
				meals[k] = [float(m[0]), float(m[1])]
	rested = float(d.get("rested", 0.0))
	alchemy.from_data(d.get("brews", {}))
	spirits.from_data(d.get("spirits", {}))
	trades.from_data(d.get("trade", ""))
	scars.from_data(d.get("falls", {}))   # (older saves: no wounds)
	wounds.from_data(d.get("wounds"))   # (older saves: none open)
	power = str(d.get("power", ""))
	power_left = float(d.get("power_left", 0.0))
	_apply_skills()   # again, now the power held is known too (the Eye's damage was left out until the next change)
	_meal_stats()
	Game.warms = arms
	player.weapon.equip_loadout()
	player.weapon.shells = int(d.get("shells", player.weapon.capacity()))
	if int(d.get("v", 1)) < 2:
		inv.add("shells", int(d.get("reserve", 18)))
	player.weapon.set_ammo_state(d.get("arms"))
	if not d.has("cotton"):
		twist_cotton()   # a pilgrim from before 0.50, who may never have been given any
	player.health = clampf(float(d.get("hp", 100.0)), 20.0, player.max_health)
	hud.set_health(player.health / player.max_health, true)
	_armour_hud()
	var p = d.get("pos")
	if p is Vector3 and p.is_finite():
		player.place(_clear_of_city(p) + Vector3(0, 0.3, 0), float(d.get("yaw", 0.0)))
	var rv = d.get("revealed", "")
	if rv is String and rv != "":
		var raw := Marshalls.base64_to_raw(rv)
		if raw.size() == revealed.size():
			revealed = raw
		elif raw.size() == 320 * 320:
			_reveal_from(raw, 320, 3200.0)   # drawn before the far sea was added
		elif raw.size() == 256 * 256:
			_reveal_from(raw, 256, WPlaces.HALF)   # drawn before the fog lay over the sea too
		elif raw.size() == 128 * 128:
			_reveal_from(raw, 128, WPlaces.HALF * 0.5)   # drawn before the waste grew
	visited = d.get("visited", {})
	known_ruins = d.get("known", {})
	bedroll = d.get("bedroll", null)
	if bedroll is Vector3 and in_city(Vector2(bedroll.x, bedroll.z), 60.0):
		for pid in pieces:   # (a camp by the Crossing was set down on new ground: see _resettle_camps)
			var bp: Vector3 = pieces[pid].pos
			if WBuilder.acts(pieces[pid].kind) == "bedroll" and Vector2(bp.x - bedroll.x, bp.z - bedroll.z).length() < 0.5:
				bedroll = bp
	player.weapon._ui()


## An older map's known ground, laid onto the fog as it is now.
func _reveal_from(raw: PackedByteArray, n: int, half: float) -> void:
	var cell := REVEAL_HALF * 2.0 / REVEAL_N
	for j in REVEAL_N:
		for i in REVEAL_N:
			var x := -REVEAL_HALF + (i + 0.5) * cell
			var z := -REVEAL_HALF + (j + 0.5) * cell
			var oi := int((x + half) / (half * 2.0) * n)
			var oj := int((z + half) / (half * 2.0) * n)
			if oi >= 0 and oj >= 0 and oi < n and oj < n and raw[oj * n + oi] != 0:
				revealed[j * REVEAL_N + i] = 1


## Every lit beacon shows the land about it.
func reveal_lit() -> void:
	for i in lit:
		if i < beacon_nodes.size():
			_reveal_around(beacon_nodes[i].pos, BEACON_SIGHT)


static func world_path(s: String) -> String:
	return "user://wasteland/world_%s.dat" % s


const NAMES_PATH := "user://wasteland/names.json"

## A world's name: the one its keeper gave it, or World I, II or III.
static func world_name(s: String) -> String:
	var n := str(_names().get(s, "")).strip_edges()
	return n if n != "" else "World %s" % ["I", "II", "III"][clampi(int(s) - 1, 0, 2)]


## Names a world; an empty name gives it back its number.
static func set_world_name(s: String, n: String) -> void:
	var all := _names()
	n = n.strip_edges().left(32)
	if n == "":
		all.erase(s)
	else:
		all[s] = n
	DirAccess.make_dir_recursive_absolute("user://wasteland")
	Game.write_safe(NAMES_PATH, JSON.stringify(all))   # crash-safe like the saves: a write cut off part way would lose every world's name


static func _names() -> Dictionary:
	for t in Game.save_texts(NAMES_PATH):
		var d = JSON.parse_string(t)
		if d is Dictionary:
			return d
	return {}


func _char_path() -> String:
	return "user://wasteland/char_%s.dat" % world_uid


func _load_world() -> void:
	if not _pending.is_empty():
		_resettle_camps(_pending)
		apply_world(_pending)
		_pending = {}
	if world_uid == "":
		world_uid = "%d%d" % [Time.get_unix_time_from_system(), randi() % 100000]
		rules = WRules.clean(Game.new_world_rules)
		Game.wrules = rules
		flags["hearts2"] = true   # a new world: the eighth bowl wants a Far Shore heart
		quests.start_new()
		quests.refresh_offers()


## Once the world's tales are known: a pilgrim back from away is paid what the fellowship's steps gave while
## they were gone; one new to this world (or from a save before this was kept) is reckoned from now.
func _settle_owed() -> void:
	while not ready_world and is_inside_tree():
		await get_tree().create_timer(0.5, false).timeout
	if not is_inside_tree():
		return
	if not _paid_known:
		steps_paid = quests.paid_now()
		_paid_known = true
		return
	var owed: Array = quests.pay_owed()
	if not owed.is_empty():
		give(owed)
		hud.notify("While you were away, the fellowship's road went on.\nWhat it gave you is in your pack.")
		char_save_soon()


func _load_character() -> void:
	if world_uid == "":
		while world_uid == "" and is_inside_tree():
			await get_tree().process_frame
	var d = Game.read_var_safe(_char_path())
	if d is Dictionary and save_newer(d):
		_refuse = save_unfit(d)
		_refuse_open()
		return
	if d is Dictionary and save_unfit(d) != "":
		_unfit = save_unfit(d)
		Game.set_aside_damaged(_char_path(), "v%d" % int(d.get("v", 1)))
		d = null
	elif not d is Dictionary and Game.set_aside_damaged(_char_path()):
		_damaged = true
	if _unfit != "":
		hud.say(_unfit + " It was kept aside, and a new one begun.", 12.0)
	elif _damaged:
		hud.say("Your save could not be read. It was kept aside, and a new one begun.", 10.0)
	# New to a fellowship already on the road: come in beside the others. A returning pilgrim
	# takes up where they left off.
	if Net.online and not Net.authority() and not d is Dictionary:
		shared("_rq_near", [Net.me()])
	if d is Dictionary:
		apply_char(d)
		return
	# Cast out with almost nothing, and shown the first steps
	_paid_known = false
	steps_paid = {}
	_settle_owed()
	if guide:
		guide.begin(0)
	kindled = []   # a new pilgrim has lit nothing yet, whatever the fellowship has
	inv.pouch_from([])
	inv.from_data([])
	smoke_stats = {}
	inv.add("bandage", 2)
	inv.add("matches", 10)
	inv.add("cloth", 2)   # enough for the first bandage the first steps ask for, wherever the cast-out wake
	inv.add("meat", 2)
	inv.add("salt", 12)
	inv.add("shells", 18)
	inv.add("rounds", 24)
	inv.add("frag", 2)   # (0.43) the two a pilgrim always had, now carried: none come back on their own
	inv.add("milk", 1)
	inv.add("cotton_plugs", 1)   # (0.45) twisted from the shirt's hem: in the pouch's earpro place, put in with the ears key
	drop_in_kit()
	player.weapon.equip_loadout()
	player.weapon.shells = player.weapon.capacity()
	player.weapon._ui()


## A pilgrim new to a fellowship that is already far along the road should be of use within minutes,
## not hours: they come with what the fellowship can spare, more for each beacon it has lit.
## Returns how many beacons the kit was made for (0: the plain start).
func drop_in_kit() -> int:
	var n := mini(lit.size(), 6)
	if n <= 0:
		return 0
	var t := clampi((n + 1) / 2, 1, 2)
	for g in ["shotgun", "pistol", "hatchet"]:
		arms.tier[g] = maxi(int(arms.tier.get(g, 0)), t)
	if not "revolver" in arms.owned:
		arms.owned.append("revolver")
	if n >= 2 and not "machete" in arms.blades:
		arms.blades.append("machete")
	if n >= 3 and not "machine_gun" in arms.owned:
		arms.owned.append("machine_gun")
		arms.primary2 = "machine_gun"
	inv.add("shells", 12 * n)
	inv.add("rounds", 20 * n)
	inv.add("frag", n)
	inv.add("bandage", 2 + n)
	inv.add("meat", 2 + n)
	inv.add("scrap", 10 * n)
	if n >= 2:
		inv.add("fittings_fine", 1)
	Game.warms = arms
	if hud:
		hud.notify("The fellowship has lit %d %s. You come with what it can spare." % [n, "beacon" if n == 1 else "beacons"])
	return n


## Keeps the world (if this is the host) and this survivor's own character.
## Both are written crash-safe, with the previous save kept as a backup.
## Keeps the world and this pilgrim. In the background (an autosave), what is kept is gathered
## now, and turned to text and written on a worker thread, so play does not stop for it. Leaving
## and closing save at once, after any save still being written has finished.
func save_all(background := false) -> void:
	# This also runs from _exit_tree, after the player has already left the tree; its data is still good
	if world_uid == "" or not is_instance_valid(player) or _refuse != "":
		return
	if WPerf.on:
		WPerf.mark("save")
	_save_wait()
	DirAccess.make_dir_recursive_absolute("user://wasteland")
	var jobs: Array = []
	if _owns_world:
		jobs.append([world_path(slot), world_data().duplicate(true)])
	if not Net.dedicated and not _pfail:
		jobs.append([_char_path(), char_data().duplicate(true)])
	_save_t = _save_every()
	_save_soon = -1.0
	_last_save = Time.get_ticks_msec()
	if background:
		_save_task = WorkerThreadPool.add_task(_write_jobs.bind(jobs, true), false, "Brelm autosave")
	else:
		_write_jobs(jobs, false)


var _save_task := -1


## Waits for a save being written in the background, if there is one.
func _save_wait() -> void:
	if _save_task >= 0:
		WorkerThreadPool.wait_for_task_completion(_save_task)
		_save_task = -1


func _write_jobs(jobs: Array, threaded: bool) -> void:
	var ok := true
	for j in jobs:
		ok = Game.write_safe(j[0], var_to_str(j[1])) and ok
	if threaded:
		_saved.call_deferred(ok)
	else:
		_saved(ok)


func _saved(ok: bool) -> void:
	if not is_instance_valid(self):
		return
	if Net.dedicated and _owns_world:
		Net.world_saved(ok)
	if is_instance_valid(ui) and ui.is_inside_tree() and not Net.dedicated:
		ui.saved_mark(ok)
	if not ok:
		push_warning("Wasteland: a save could not be written")


## How often the world is kept: the player's choice, or on a dedicated server its autosave= minutes.
func _save_every() -> float:
	var m: int = Net.autosave_min if Net.dedicated else Game.autosave_min
	return 60.0 * m if m > 0 else 1e9


## Asks for a save a few seconds from now: something worth keeping just happened. Several such
## moments close together make one save.
func autosave_soon(delay := 3.0) -> void:
	if _save_soon < 0.0 or delay < _save_soon:
		_save_soon = delay


func _notification(what: int) -> void:
	match what:
		# (Not on NOTIFICATION_CRASH, Stefan 26 December 2026: a world caught mid-change in a crash is not one to
		# keep, and waiting there for a save on its thread could hang the dying game. The last autosave stands.)
		NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_APPLICATION_PAUSED:
			if ready_world and not Net.server_stopping:
				save_all()
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			# Alt-tabbing away: keep things, but not more than once every 20 seconds
			if ready_world and Time.get_ticks_msec() - _last_save > 20000:
				save_all(true)


## A short line for the title screen's list of worlds.
static func describe(s: String) -> String:
	var d = Game.read_var_safe(world_path(s))
	if not d is Dictionary:
		return ""
	if save_unfit(d) != "":
		return save_unfit(d)
	return "Day %d, %d of 9 beacons burning, seed %d" % [int(d.get("day", 1)), d.get("lit", []).size(), int(d.get("seed", 1771))]


# ================================================================== calls the fellowship shares, passed on to their keepers

func _rq_build(by: int, k: String, p: Vector3, yaw: float, hm := 1.0, paid = null, sty := "camp") -> void:
	builder._rq_build(by, k, p, yaw, hm, paid, sty)


func _rq_unbuild(by: int, pid: int) -> void:
	builder._rq_unbuild(by, pid)


## (host) A pilgrim copied a building into a plan: kept with the world for the whole fellowship (0.53).
func _rq_plan_keep(_by: int, plan) -> void:
	if not Net.authority():
		return
	var c := WBuildTools.clean_plan(plan)
	if c.is_empty() or str(c.id) == "":
		return
	var kept: Array = build_plans.filter(func(p): return str(p.id) != str(c.id))
	kept.append(c)
	while kept.size() > WBuildTools.PLANS_KEPT:
		kept.pop_front()
	shared("_w_plans", [kept])


func _rq_plan_forget(_by: int, id) -> void:
	if not Net.authority():
		return
	shared("_w_plans", [build_plans.filter(func(p): return str(p.id) != str(id))])


func _w_plans(list) -> void:
	build_plans = []
	if list is Array:
		for p in list:
			var c := WBuildTools.clean_plan(p)
			if not c.is_empty():
				build_plans.append(c)
	if ready_world:
		autosave_soon(5.0)


func _w_piece(pid: int, k: String, p: Vector3, yaw: float, hp: float, sty := "camp") -> void:
	builder._w_piece(pid, k, p, yaw, hp, sty)
	if ready_world:
		autosave_soon(5.0)
		if weather and is_instance_valid(player) and p.distance_to(player.global_position) < 40.0:
			weather.roofs_changed()


func _w_piece_hp(pid: int, hp: float) -> void:
	builder._w_piece_hp(pid, hp)


func _w_piece_gone(pid: int) -> void:
	builder._w_piece_gone(pid)
	if ready_world:
		autosave_soon(5.0)
		if weather:
			weather.roofs_changed()


func _rq_door(pid: int) -> void:
	builder._rq_door(pid)


## A town's or the city's door (WTownDoors), opened or shut by a pilgrim's hand: asked of the host, then shared.
func _rq_tdoor(id: String) -> void:
	doors.rq(id)


func _w_tdoor(id: String, open: bool) -> void:
	doors.set_open(id, open)


func _rq_tier(by: int, pid: int, t: int, paid = null, hm := 1.0) -> void:
	builder._rq_tier(by, pid, t, paid, hm)


func _w_tier(pid: int, t: int, hp: float) -> void:
	builder._w_tier(pid, t, hp)
	if ready_world:
		autosave_soon(5.0)


func _rq_style(by: int, pid: int, s: String, paid = null) -> void:
	builder._rq_style(by, pid, s, paid)


func _rq_mend(by: int, pid: int, paid = null) -> void:
	builder._rq_mend(by, pid, paid)


func _rq_trench(pid: int, what: String) -> void:
	builder._rq_trench(pid, what)


func _w_trench_lit(pid: int, till: float) -> void:
	builder._w_trench_lit(pid, till)


func _w_sentry_shot(pid: int, to: Vector3) -> void:
	builder._w_sentry_shot(pid, to)


func _rq_move(by: int, pid: int, p: Vector3, yaw: float) -> void:
	builder._rq_move(by, pid, p, yaw)


func _w_move(pid: int, p: Vector3, yaw: float) -> void:
	builder._w_move(pid, p, yaw)
	if ready_world:
		autosave_soon(5.0)


func _w_move_denied(pid: int) -> void:
	builder._w_move_denied(pid)


func _w_style(pid: int, s: String) -> void:
	builder._w_style(pid, s)
	if ready_world:
		autosave_soon(5.0)


func _w_door(pid: int, open: bool) -> void:
	builder._w_door(pid, open)


## A task of the people's daily work let go (WQuests.rq_drop).
func _rq_qdrop(by: int, qid: String) -> void:
	quests.rq_drop(by, qid)


func _w_qdrop(qid: String, who: String, title: String) -> void:
	quests.on_drop(qid, who, title)
	if ui:
		ui.journal_dirty = true
	if ready_world:
		autosave_soon(5.0)


func _rq_qadvance(qid: String, stage: int) -> void:
	# Asked by whoever saw the step done (a place reached, a thing held, a word said). A step the host counts
	# itself (kills, nests, fires, trials, choices, day-books) moves on only by the host's own count, so no
	# joiner can skip it by asking
	if quests.quests.has(qid) and str(quests.step_of(quests.quests[qid]).get("t", "")) in ["kill", "nest", "kindle", "trial", "choose", "books", "count"]:
		return
	quests.advance(qid, stage)


## A thing handed in for a step (WQuests._turn_in): the host moves it on, or gives a near miss back.
func _rq_qturn(by: int, qid: String, stage: int) -> void:
	quests.rq_turn(by, qid, stage)


## A deed done at home (a crop cooked, a waystone walked through): the host counts it for the home tales' steps.
func _rq_qdid(by: int, what: String, n: int, item: String) -> void:
	quests.home_did(what, n, item)


## A choice made in a tale (who was given the thing): the host keeps it and moves the tale on.
func _rq_qchoose(qid: String, stage: int, k: int) -> void:
	quests.rq_choose(qid, stage, k)


## Everyone: a tale's beast (or the Lamp-Mother's captain) rises, or is beaten (WIsleFolk).
func _w_tale_rise(b: String) -> void:
	if heralds and WHeralds.HERALDS.has(b):
		heralds.on_rise(b)
	elif isle_folk:
		isle_folk.on_rise(b)


func _w_tale_felled(b: String) -> void:
	if isle_folk:
		isle_folk.on_felled(b)
	if heralds and WHeralds.HERALDS.has(b):
		heralds.on_felled(b)


## A letter come over the water (WQuests.letters): everyone reads it and is given what came with it.
func _w_letter(who: String) -> void:
	quests.letter_came(who)


## A day-book handed to Ione on the beacon road: the host counts it.
func _rq_qbook(by: int, qid: String, stage: int, item: String) -> void:
	quests.rq_book(qid, stage, item)


func _rq_qriddle(by: int, qid: String, stage: int, land: String) -> void:
	quests.rq_riddle(qid, stage, land)


func _w_quest(qid: String, q: Dictionary) -> void:
	quests.quests[qid] = q
	if qid == "main":
		q.steps = WQuests.MAIN
	quests._place_things(qid)
	quests.refresh_hud()
	if ui:
		ui.journal_dirty = true
	autosave_soon(2.0)


func _w_qstep(qid: String, stage: int) -> void:
	quests.step_done(qid, stage)
	if ui:
		ui.journal_dirty = true
	award("step_main" if qid == "main" else "step")
	autosave_soon(2.0)


func _w_offers(o: Dictionary) -> void:
	quests.offers = o


func _rq_accept(by: int, k: String, key: String) -> void:
	quests.rq_accept(by, k, key)


## The host answers a pilgrim who has just come in: where the rest of the fellowship stands.
func _rq_near(by: int) -> void:
	if not Net.authority() or by == Net.me():
		return
	var at = null
	if not Net.dedicated and player.is_inside_tree():
		at = player.global_position
	else:
		for id in avatars:
			var a = avatars[id]
			if id != by and is_instance_valid(a) and a.visible:
				at = a.global_position
				break
	if at == null:
		return
	var off := Vector3(2.5, 0, 0).rotated(Vector3.UP, randf() * TAU)
	Net.call_peer(by, "_w_near", [at + off, randf() * TAU])


func _w_near(at: Vector3, yaw: float) -> void:
	# Wait until this pilgrim's own things are loaded, so nothing moves them back afterwards
	for i in 30:
		if ready_world:
			break
		await get_tree().create_timer(0.2, false).timeout
	await get_tree().create_timer(0.3, false).timeout
	player.place(ground_below(at) + Vector3(0, 0.3, 0), yaw)
	hud.notify("You join the others.")


## A quest taken up by anyone in the fellowship. The one who took it follows it on the compass; the others
## hear of it, and follow it only if they follow nothing else (it moved everyone's compass before, so a friend
## mid-way through their own tale lost it each time another took one up; polish 1.3).
func _w_taken(by: int, qid: String) -> void:
	if not quests.quests.has(qid):
		return
	if by == Net.me() or not Net.online:
		_w_track(qid)
		return
	if follows_taken():
		quests.tracked = qid
	quests.refresh_hud()
	sfx("bell", -8, null, 1.3)
	hud.notify("%s took up: %s\n%s" % [Net.name_of(by), quests.quests[qid].title, quests.step_text(quests.quests[qid])])
	if ui:
		ui.journal_dirty = true


## Whether a tale a friend takes up should take over this pilgrim's compass: only if it follows nothing live.
func follows_taken() -> bool:
	var t: String = quests.tracked
	return t == "" or not quests.quests.has(t) or str(quests.quests[t].get("state", "")) != "active"


func _w_track(qid: String) -> void:
	quests.tracked = qid
	quests.refresh_hud()
	if quests.quests.has(qid):
		hud.notify("Taken up: %s\n%s" % [quests.quests[qid].title, quests.step_text(quests.quests[qid])])


func _w_note(text: String) -> void:
	hud.notify(text)


## A road band hails a pilgrim (WBands): all near hear it, and the one hailed is asked to answer.
func _w_band_hail(id: String, by: int, at: Vector3, line: String, band_name: String, leader: String, toll: int, town: String) -> void:
	bands.on_hail(id, by, at, line, band_name, leader, toll, town)


## A road band's leader says something (after an answer, or as one they let by comes near again).
func _w_band_says(_id: String, at: Vector3, line: String) -> void:
	if Net.dedicated or player == null or player.global_position.distance_to(at) > 60.0:
		return
	bands.speak(at, line)
	hud.notify("\"%s\"" % line)


## A road band's people, in its colour (WBands.dress), by their net ids.
func _w_band_dress(ids: Array, colour: Color, wear: String) -> void:
	bands.on_dress(ids, colour, wear)


## One of a road band says a word as they fall: quietly, from where they lie.
func _w_band_dying(at: Vector3, line: String) -> void:
	if Net.dedicated or player == null or player.global_position.distance_to(at) > 40.0:
		return
	var best: Node3D = null
	var bd := 3.0
	for e in enemies:
		if is_instance_valid(e) and e.has_method("_say_line") and (e.global_position as Vector3).distance_to(at) < bd:
			bd = (e.global_position as Vector3).distance_to(at)
			best = e
	if best:
		best._say_line(best.wound_voice(), line)
	hud.notify("\"%s\"" % line)


## A note on one of a road band who fell (Road lines, 5): a folded paper on the ground, read by whoever picks it up.
## A written band's letter is marked found (flag), for what it opens later.
func _w_band_note(at: Vector3, text: String, flag: String) -> void:
	if Net.dedicated:
		return
	var y := terrain.height_at(at.x, at.z) if terrain else at.y
	var paper := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(0.18, 0.01, 0.13)
	paper.mesh = pm
	paper.material_override = mat(Color(0.86, 0.8, 0.66), 1.0, 0.0)
	paper.position = Vector3(at.x, y + 0.03, at.z)
	paper.rotation.y = randf() * TAU
	add_child(paper)
	var a := interact_area(Vector3(at.x, y + 0.5, at.z), 1.1, "Read the note", func(): pass, 0.0, false)
	personal_interactable(a, "Read the note", func():
		sfx("carve", -10)
		hud.say(text, 9.0)
		if flag != "" and not flags.has(flag):
			shared("_w_flag", [flag])
		paper.queue_free()
		a.queue_free())


## A pilgrim tells a town of a road band (WBands.ENDS); the host sees the band's end done.
func _rq_band_end(id: String, by: int, end: String) -> void:
	if Net.authority() and bands:
		bands.end_band(id, end)


## The host's road bands switch, told to the fellowship (WBands.on).
func _w_band_rule(on: bool) -> void:
	WBands.host_on = on


## A pilgrim claims the price on a road band put down (WBands.claim); the host marks it paid.
func _rq_band_claim(id: String, by: int) -> void:
	if Net.authority() and bands:
		bands.on_claim(id)


## The price on a road band paid: the town thinks better of the fellowship.
func _w_band_paid(id: String, town: String) -> void:
	rep[town] = int(rep.get(town, 0)) + WBands.PRICE_REP
	if not Net.dedicated:
		hud.notify("%s writes %s's name off its notice." % [WPlaces.place_name(town), str(bands.rows[id].leader) if bands.rows.has(id) else "the band"])


## A road band's end, heard by all (WBands.on_end).
func _w_band_end(id: String, end: String) -> void:
	bands.on_end(id, end)


## A pilgrim answers a road band's hail (what they gave has already left their pack); the host settles it.
func _rq_band_answer(id: String, by: int, key: String) -> void:
	if Net.authority() and bands:
		bands.answer(id, by, key)


# ------------------------------------------------------------------ nests, and the lost

class Nest extends StaticBody3D:
	var w
	var qid := ""
	var hp := 260.0
	var _alive := true
	var _t := 0.0
	var _guard_t := 3.0
	var _mesh: MeshInstance3D

	func is_alive() -> bool:
		return _alive

	func hurt(amount: float, _dir: Vector3) -> bool:
		if not _alive:
			return false
		_mesh.scale = Vector3.ONE * 1.15
		w.shared("_rq_nest_hit", [qid, amount])
		return true

	func _process(delta: float) -> void:
		_t += delta
		_mesh.scale = _mesh.scale.lerp(Vector3.ONE * (1.0 + sin(_t * 2.4) * 0.06), minf(1.0, delta * 6.0))
		if not Net.authority() or not _alive:
			return
		_guard_t -= delta
		if _guard_t <= 0.0:
			_guard_t = 14.0
			for t in w.targets():
				if t.global_position.distance_to(global_position) < 45.0 and w.alive_count() < 10:
					for k in 3:
						w._spawn_near(["swarm", "rusher", "spider"][randi() % 3], global_position, 4.0, 9.0, true)
					w.sfx("screech", -2, global_position, 0.8)
					break


func make_nest(qid: String, p: Vector3) -> Node3D:
	var n := Nest.new()
	n.w = self
	n.qid = qid
	n.collision_layer = 2
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.6
	cs.shape = sh
	cs.position.y = 1.2
	n.add_child(cs)
	# A grown mound of husk, veined with red light (WNestLook), where a red ball once stood
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(qid)
	var mi := WNestLook.build(n, rr)
	n._mesh = mi
	n.add_child(mi)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.15, 0.08)
	l.light_energy = 1.5
	l.omni_range = 9.0
	l.position.y = 2.0
	n.add_child(l)
	WDress.kp(n, "grave", "debris", Vector3(1.6, 0, 0.8), 0.3, 3.0)
	WDress.kp(n, "grave", "character-skeleton", Vector3(-1.8, 0.05, 1.2), 2.0, 2.0)
	WDress.kp(n, "grave", "debris-wood", Vector3(0.4, 0, -2.0), 1.1, 3.0)
	add_child(n)
	p.y = terrain.height_at(p.x, p.z)
	n.global_position = p
	return n


func _rq_nest_hit(qid: String, amount: float) -> void:
	if not Net.authority() or not quests.nests.has(qid):
		return
	var n = quests.nests[qid]
	if not is_instance_valid(n) or not n._alive:
		return
	n.hp -= amount
	if n.hp <= 0.0:
		n._alive = false
		shared("_w_nest_burst", [qid])
		quests.advance(qid, int(quests.quests[qid].stage))


func _w_nest_burst(qid: String) -> void:
	if quests.nests.has(qid) and is_instance_valid(quests.nests[qid]):
		var n: Node3D = quests.nests[qid]
		burst(n.global_position + Vector3(0, 1.2, 0), Color(0.5, 0.05, 0.05))
		sfx("dissolve", 0, n.global_position, 0.6)
		n._alive = false
		n.visible = false


## Someone a town's "Finding <name>" work sends the pilgrim after: alive, and they walk home (WLost).
func make_lost(qid: String, p: Vector3, nm: String) -> Node3D:
	p.y = terrain.height_at(p.x, p.z)
	var f := WLost.new().setup(self, qid, p, nm)
	add_child(f)
	return f


func _cont_count(cid: String, item: String) -> int:
	var n := 0
	for x in containers.get(cid, []):
		if x != null and x[0] == item:
			n += int(x[1])
	return n



func _world_ready() -> void:
	if WPerf.on:
		WPerf.stage("world ready")
	WEars.of(self)   # what is worn over the ears dulls the world from the start, not from the first shot
	if land_marks:
		land_marks.clear_for_pieces(pieces)   # no wind-cut stone stands in an old camp
	if land_columns:
		land_columns.clear_for_pieces(pieces)   # nor a basalt column
	_clear_crates_soon()
	if not Net.dedicated:
		fade_far_lamps(self)
	if not Net.dedicated:
		# Wandering foes' and beasts' models read in the background now, not on the frame the first one appears
		FoeBody.prefetch_all()
		WBeast.prefetch_all()
		Level.prefetch_sounds()
	_warm_up()
	if not Net.dedicated:
		warm_foes(forms_at(player.global_position))   # the land's own, a frame each, under the opening fade
	reveal_lit()
	for i in lit:
		flags["clean_%d" % i] = true
	flags["most_lit"] = maxi(int(flags.get("most_lit", 0)), lit.size())
	_stages_catch_up()
	if lit.size() >= TURN_AT and not turned():
		flags["turned"] = true   # a world from before the turn was kept, already five fires along
	_turn_marks()
	if lights:
		lights.refresh()
	if open_sea:
		open_sea.refresh()
	for sb in shrine_bowls:
		_shrine_bowl_show(sb)
	_rares_show()
	if not Net.dedicated:
		WPlaylog.begin("world %s, %d in company, day %d" % [slot, maxi(1, avatars.size() + 1), day])
	if ui:
		ui.map_dirty = true
		ui.prepare_map()
	var vows := WRules.vows_text()
	if vows != "" and hud and not Net.dedicated:
		get_tree().create_timer(6.0, false).timeout.connect(func():
			if is_instance_valid(hud):
				hud.notify("This world was begun under oath: %s." % vows))


func _soak_count() -> Dictionary:
	return {"nodes": int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), "orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"mem_mb": int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0), "foes": enemies.size(), "avatars": avatars.size(),
		"satchels": satchels.size(), "pieces": pieces.size(), "day": day}


## What a kept world and pilgrim hold, in a form that can be set beside another version's.
## (tools/save_fixtures.sh adds the same to an old version, to make the saves in tools/fixtures/saves.)
func fixture_summary() -> Dictionary:
	var pk := {}
	for pid in pieces:
		var k := str(pieces[pid].kind)
		pk[k] = int(pk.get(k, 0)) + 1
	var items := {}
	for s in inv.to_data():
		if s != null:
			items[str(s[0])] = int(items.get(str(s[0]), 0)) + int(s[1])
	var ls: Array = lit.duplicate()
	ls.sort()
	var own: Array = arms.owned.duplicate()
	own.sort()
	var bl: Array = arms.blades.duplicate()
	bl.sort()
	return {"uid": world_uid, "seed": world_seed, "day": day, "lit": ls, "pieces": pk, "items": items, "owned": own, "blades": bl,
		"tier": arms.tier.duplicate(), "level": skills.level, "xp": skills.xp, "pos": player.global_position}


# ================================================================== lairs of the great ones

## In each land, somewhere level and far from any village, a great one sleeps in a ring of black stones.
func _plan_lairs() -> void:
	lairs.clear()
	var bosses := {}
	for b in LesserSpeeb.BOSSES:
		bosses[LesserSpeeb.BOSSES[b].land] = b
	var r := RandomNumberGenerator.new()
	r.seed = world_seed + 7707
	for land in WTerrain.BIOMES:
		if not bosses.has(land):
			continue
		for attempt in 4000:
			var p := Vector2(r.randf_range(-860, 860), r.randf_range(-860, 860)) * WPlaces.K
			if terrain.biome_name(p.x, p.y) != land or terrain_probe(p) > 0.2:
				continue
			if not _clear_of_places(p, 170.0, 90.0) or lairs.any(func(o): return Vector2(o.pos.x, o.pos.z).distance_to(p) < 250.0):
				continue
			var b: String = bosses[land]
			lairs.append({"id": land, "land": land, "boss": b, "name": "Lair of " + LesserSpeeb.BOSSES[b].name.trim_prefix("The "), "pos": Vector3(p.x, 0, p.y)})
			terrain.add_flat(p, 24.0)
			break


## The great ones of the far sea and the Far Shores, each on its own isle (their ids after the rest).
func _plan_far_lairs() -> void:
	for b in LesserSpeeb.BOSSES:
		var land: String = LesserSpeeb.BOSSES[b].land
		if WTerrain.BIOMES.has(land):
			continue
		for il in terrain.isles:
			if il.key != land:
				continue
			var q := WIsles.lair_spot(il)
			lairs.append({"id": land, "land": land, "boss": b, "name": "Lair of " + LesserSpeeb.BOSSES[b].name.trim_prefix("The "), "pos": Vector3(q.x, terrain.height_at(q.x, q.y), q.y)})


func lair_ready(l: Dictionary) -> bool:
	return day >= int(flags.get("lair_" + str(l.id), -99)) + LAIR_RETURN_DAYS


func _build_lair(l: Dictionary) -> void:
	var rr := RandomNumberGenerator.new()
	rr.seed = hash(str(l.id)) + world_seed
	var n := Node3D.new()
	n.position = l.pos
	add_child(n)
	# The ring: tall black stones, leaning inward
	for k in 11:
		var a := TAU * k / 11 + rr.randf_range(-0.1, 0.1)
		var hgt := rr.randf_range(4.0, 8.0)
		var st := _add(n, box(Vector3.ZERO, Vector3(1.5, hgt, 0.9), _m.darkstone, true), Vector3(cos(a) * 17, hgt * 0.5 - 0.4, sin(a) * 17))
		st.rotation = Vector3(0, -a, rr.randf_range(-0.18, -0.05))
	# The bed of the great one: a sunken black slab ringed with bone
	_add(n, cyl(Vector3.ZERO, 5.5, 0.5, _m.darkstone, false, -1.0, 18), Vector3(0, 0.05, 0))
	for k in 6:
		var a := TAU * k / 6 + 0.3
		_bones(n, Vector3(cos(a) * 9, 0, sin(a) * 9), rr)
	for k in 4:
		var a := TAU * k / 4 + 0.8
		_add(n, sphere(Vector3.ZERO, 0.28, _m.bone), Vector3(cos(a) * 6.2, 0.25, sin(a) * 6.2))
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.9, 0.2, 0.08)
	glow.light_energy = 1.6
	glow.omni_range = 16.0
	glow.position = Vector3(0, 1.0, 0)
	n.add_child(glow)
	l["glow"] = glow
	# The stone at the heart: hold to call the great one out
	var lid = l.id
	var call_stone := cyl(l.pos + Vector3(0, 0.6, 0), 0.5, 1.2, _m.stone, false, 0.35, 6)
	call_stone.material_override = _m.stone
	interact_area(l.pos + Vector3(0, 0.8, 0), 2.2, "Call out the great one", func():
		if not lair_ready(l):
			hud.notify("Nothing answers. It has not come back yet.")
			return
		hud.notify("You strike the stone. The ground shakes. Get back.")
		shared("_rq_lair_call", [lid]), 1.0, false)
	# Its smoke rises over the land while the great one waits: dark, with a bruise of purple
	var smoke := landmark_column(Color(0.25, 0.12, 0.3, 0.2), 180.0, 1.6)
	smoke.position = Vector3(0, 90, 0)
	n.add_child(smoke)
	l["smoke"] = smoke


## A great one sleeps until someone calls it out at the heart of its ring: walking near does not wake it.
var _lair_called := {}
var _lair_told := {}


## Coming near a sleeping great one for the first time, you are told how to wake it (on every pilgrim's own machine).
func _lair_hint() -> void:
	for l in lairs:
		if lair_ready(l) and not _lair_told.has(l.id) and player.global_position.distance_to(l.pos) < 40.0 and (not Net.authority() or _lair_boss.get(l.id) == null):
			_lair_told[l.id] = true
			hud.notify("%s sleeps here. Hold %s at the stone in the middle to call it out, when you are ready." % [LesserSpeeb.BOSSES[l.boss].name, Game.key_text("interact")])


## The host wakes a great one once a pilgrim has called it out and is still near.
func _lair_tick() -> void:
	for l in lairs:
		var e = _lair_boss.get(l.id)
		if e != null and (not is_instance_valid(e) or not e.is_alive()):
			_lair_boss.erase(l.id)
			e = null
		if e != null or not lair_ready(l) or not _lair_called.has(l.id):
			continue
		if Time.get_ticks_msec() < int(_lair_called[l.id]):
			continue   # the ground shakes a while first
		_lair_called.erase(l.id)
		for t in targets():
			if t.global_position.distance_to(l.pos) < 45.0:
				# It comes up out of the ground across the ring from whoever called it, not on top of them
				var away: Vector3 = l.pos - t.global_position
				away.y = 0.0
				away = away.normalized() if away.length() > 0.5 else Vector3(1, 0, 0).rotated(Vector3.UP, randf() * TAU)
				var at: Vector3 = l.pos + away * LAIR_RISE_R
				at.y = terrain.height_at(at.x, at.z) + 3.0
				var b := spawn_at(l.boss, at)
				if b:
					_lair_boss[l.id] = b
					shared("_w_lair_wake", [l.boss])
				break


func _rq_lair_call(id) -> void:
	if not Net.authority():
		return
	for l in lairs:
		if str(l.id) == str(id) and lair_ready(l) and _lair_boss.get(l.id) == null and not _lair_called.has(l.id):
			_lair_called[l.id] = Time.get_ticks_msec() + int(LAIR_STIR * 1000.0)
			shared("_w_lair_stir", [l.pos])


const LAIR_STIR := 4.5      ## seconds the ground rumbles before a called great one comes up
const LAIR_RISE_R := 12.0   ## and how far across the ring from its caller


## Everyone near: the ground rumbles and shakes harder and harder, dust and grit fall, and then it comes.
func _w_lair_stir(at: Vector3) -> void:
	if not is_instance_valid(player):
		return
	var d := player.global_position.distance_to(at)
	if d > 90.0:
		return
	var near := clampf(1.0 - d / 90.0, 0.2, 1.0)
	sfx("horror_deep", -4.0, at, 0.6)
	sfx("crumble", 0.0, at, 0.5)
	for i in 6:
		get_tree().create_timer(LAIR_STIR * i / 6.0, false).timeout.connect(func():
			if is_instance_valid(player):
				player.shake(0.12 + 0.08 * i * near)
				sfx("crumble", -6.0 + i, at + Vector3(randf_range(-8, 8), 0, randf_range(-8, 8)), randf_range(0.4, 0.6))
				if i % 2 == 0:
					sfx("fall_heavy", -8.0 + i, at, 0.5))
	get_tree().create_timer(LAIR_STIR - 0.6, false).timeout.connect(func():
		sfx("great_roar", 2.0, at, 0.8))


func _w_lair_wake(b: String) -> void:
	hud.notify("%s wakes." % LesserSpeeb.BOSSES[b].name)
	hud.say("The stones remember what sleeps among them.", 4.0)


func _w_boss_down(b: String, at: Vector3) -> void:
	var land: String = LesserSpeeb.BOSSES[b].land
	if is_instance_valid(player) and player.relics:
		player.relics.add_faith(FAITH_GREAT)
	flags["lair_" + land] = day
	for l in lairs:
		if l.id == land and l.has("glow") and is_instance_valid(l.glow):
			l.glow.light_energy = 0.2
	if Net.authority():
		# A great one always leaves fittings: rare ones, and now and then storied
		# ...and its own named fittings each time, and the first time it falls in a world, a book
		var book := great_book(land)
		if book != "":
			shared("_w_flag", ["felled_" + land])
		var first := [book]
		drop_for_each(at, func():
			var fit := "fittings_storied" if _gen.randf() < 0.35 else "fittings_rare"
			var heart: Array = [["heart_" + land, 1]] if Items.DB.has("heart_" + land) else []   # the key to the eighth fire
			var bk: Array = [[first[0], 1]] if first[0] != "" else []
			first[0] = ""
			return Items.roll("corpse", 6, _gen) + [["t_" + land, 1], [fit, 1], ["fit_" + land, 1]] + heart + bk)
		autosave_soon(2.0)
	if not Net.dedicated and player.global_position.distance_to(at) < 120.0:
		award("kill_boss")
		skills.points += 1
		Game.gain_pxp(300)
		ui.skills_changed()
		hud.notify("%s is slain.\nA point of skill is yours to spend [%s]." % [LesserSpeeb.BOSSES[b].name, Game.key_text("skills")])
		player.health = player.max_health
		hud.set_health(1.0, true)
		autosave_soon(4.0)


## The book a great one leaves the first time it falls in a world: a far one's own, or a lost book of the
## waste not yet found. Never again after (a lair that returns every three days is not a library).
func great_book(land: String) -> String:
	if flags.has("felled_" + land):
		return ""
	var own := str(Items.GREAT_BOOKS.get(land, ""))
	if own != "":
		return own
	for bk in Items.LAND_BOOKS:
		if not flags.has("found_" + bk) and not flags.has(bk):
			return bk
	return ""


# ================================================================== the road between: landmarks and what is met on the way

## Great shapes on the skyline, seen from far off: the bones of something huge, spires of rock,
## the stumps of old towers. They give the eye somewhere to walk toward. Their own dice; nothing saved.
var _landmark_spots: Array = []   ## where the great landmarks stand (flat), so the keeps keep clear of them

func _scatter_landmarks() -> void:
	_landmark_spots.clear()
	var r := RandomNumberGenerator.new()
	r.seed = world_seed + 6161
	var placed: Array = []
	var tries := 0
	while placed.size() < int(70 * WPlaces.K * WPlaces.K) and tries < 3000:
		tries += 1
		var p := Vector2(r.randf_range(-1850, 1850), r.randf_range(-1850, 1850)) * WPlaces.K
		if not _clear_of_places(p, 160.0, 60.0) or placed.any(func(q): return q.distance_to(p) < 260.0):
			continue
		if lairs.any(func(l): return Vector2(l.pos.x, l.pos.z).distance_to(p) < 120.0):
			continue
		placed.append(p)
		_landmark_spots.append(p)
		var n := Node3D.new()
		n.position = gpos(p) + Vector3(0, -0.4, 0)
		n.rotation.y = r.randf() * TAU
		add_child(n)
		match ["bones", "spire", "tower", "arch", "bones", "spire"][r.randi() % 6]:
			"bones":
				# A ribcage half sunk in the ground, and the long spine running from it
				var len := r.randf_range(18.0, 30.0)
				_add(n, box(Vector3.ZERO, Vector3(1.4, 1.4, len), _m.bone, true, Vector3(0.05, 0, 0)), Vector3(0, 1.2, 0))
				for k in int(len / 3.0):
					var z := -len * 0.5 + 1.5 + k * 3.0
					var hgt := 7.0 * sin(PI * (k + 0.5) / (len / 3.0)) + 3.0
					for side in [-1.0, 1.0]:
						var rib := box(Vector3.ZERO, Vector3(0.7, hgt, 0.7), _m.bone, true, Vector3(0, 0, side * 0.35))
						_add(n, rib, Vector3(side * (hgt * 0.17 + 0.6), hgt * 0.5, z))
				_add(n, box(Vector3.ZERO, Vector3(4.0, 3.0, 5.0), _m.bone, true, Vector3(0.3, 0.2, 0)), Vector3(0, 1.2, len * 0.5 + 2.0))
			"spire":
				var hgt := r.randf_range(28.0, 52.0)
				for k in 4:
					var w := (1.0 - k * 0.22) * r.randf_range(5.0, 8.0)
					_add(n, box(Vector3.ZERO, Vector3(w, hgt * 0.27, w * 0.8), _m.darkstone, true, Vector3(r.randf_range(-0.06, 0.06), r.randf() * TAU, r.randf_range(-0.06, 0.06))), Vector3(r.randf_range(-0.6, 0.6), hgt * 0.27 * (k + 0.5), r.randf_range(-0.6, 0.6)))
			"tower":
				var hgt := r.randf_range(14.0, 26.0)
				_add(n, cyl(Vector3.ZERO, 4.0, hgt, _m.stone, true, 3.4, 10), Vector3(0, hgt * 0.5, 0))
				_add(n, box(Vector3.ZERO, Vector3(2.0, 2.6, 0.6), _m.cold, false), Vector3(0, hgt * 0.6, 3.6))
				for k in 5:
					var a := k * TAU / 5.0 + r.randf()
					_add(n, box(Vector3.ZERO, Vector3(1.6, 1.0, 1.2), _m.stone, true, Vector3(r.randf(), r.randf(), r.randf())), Vector3(cos(a) * 7.0, 0.4, sin(a) * 7.0))
			"arch":
				var hgt := r.randf_range(10.0, 16.0)
				for side in [-1.0, 1.0]:
					_add(n, box(Vector3.ZERO, Vector3(2.4, hgt, 2.4), _m.stone, true), Vector3(side * 5.0, hgt * 0.5, 0))
				_add(n, box(Vector3.ZERO, Vector3(13.0, 2.2, 2.6), _m.stone, true), Vector3(0, hgt + 1.0, 0))


var _road_t := 50.0


## Out on the open road, now and then, something is met: smoke from a camp left cold, a traveler who
## did not make it, a pack of forms crossing, a cairn over something buried. The host decides; all see it.
func _road_tick(step: float) -> void:
	_road_t -= step
	if _road_t > 0.0:
		return
	# Nothing met for long, and the road looks again soon if nothing is placed this time
	_road_t = QUIET_RETRY if quiet_long() else randf_range(70.0, 130.0)
	var tg := targets()
	tg.shuffle()
	for t in tg:
		var p: Vector3 = t.global_position
		if safe_at(p) or settlement_at(p, 150.0) != "" or base_at(p, 80.0) >= 0:
			continue
		if ruins.any(func(ru): return p.distance_to(ru.pos) < 60.0):
			continue
		var fwd: Vector3 = -t.global_transform.basis.z
		fwd.y = 0
		fwd = fwd.normalized() if fwd.length() > 0.1 else Vector3.FORWARD
		var at := p + fwd.rotated(Vector3.UP, randf_range(-0.7, 0.7)) * randf_range(55.0, 95.0)
		at = ground_below(Vector3(at.x, terrain.height_at(at.x, at.z) + 2.0, at.z))
		if terrain.normal_at(at.x, at.z).y < 0.75 or safe_at(at):
			continue
		if not WSpared.meet(self, at):
			_road_event(at, p)
		note_met()
		_road_t = randf_range(70.0, 130.0)
		return


func _road_event(at: Vector3, seen_from: Vector3) -> void:
	var rr := RandomNumberGenerator.new()
	rr.randomize()
	# About a third of what lies ahead on the road is a fight, and none while the fellowship catches its breath
	var roll := rr.randf() * (0.66 if calm_now() else 1.0)
	# Near a town whose roads are kept safe, fewer of them are fights; near a dangerous one, more
	var tn := town_roads.town_near(at, WTownRoads.SAFETY_REACH + 200.0)
	if tn != "" and roll >= 0.66:
		var sf := town_roads.safety_of(tn)
		if sf >= 60 and rr.randf() < 0.5:
			roll = rr.randf() * 0.66
		elif sf < 25 and rr.randf() < 0.3:
			roll = 0.88 + rr.randf() * 0.12
	var kind := "camp"
	if roll < 0.26:
		kind = "camp"
	elif roll < 0.46:
		kind = "fallen"
	elif roll < 0.66:
		kind = "cairn"
	elif roll < 0.78:
		kind = "pack"
	elif roll < 0.88:
		kind = "attack"
	else:
		kind = "unlit"
	# Some of the forms crossing and the caravans set upon are the Hearthless instead (WHearthless)
	if kind in ["pack", "attack"] and rr.randf() < WHearthless.ROAD_SHARE:
		# ...and of those, some are a band of the road ledger, which hails before it fires (WBands.road_meet)
		if bands and rr.randf() < WBands.ROAD_SHARE and bands.road_meet(at):
			shared("_w_road_sign", [at, "hl_band", Vector2(seen_from.x, seen_from.z)])
			return
		kind = WHearthless.meet(self, at, seen_from, rr)
		shared("_w_road_sign", [at, kind, Vector2(seen_from.x, seen_from.z)])
		return
	# A band makes its stand behind the old world's leavings when any are near (WLeavings.fight_spot)
	if leavings and kind in ["pack", "attack", "unlit"]:
		at = leavings.fight_spot(at, seen_from)
	match kind:
		"camp":
			drop_for_each(at + Vector3(1.5, 0, 0), func(): return Items.roll("camp", 3, rr))
		"fallen":
			drop_for_each(at, func(): return Items.roll("corpse", 3, rr) + Items.roll("caravan", 1, rr))
		"pack":
			var band := pack_at(at, WCrowd.scale_near(self, seen_from, 2 + rr.randi() % 3))
			var made := []
			for k in band:
				made.append(_spawn_near(k, at, 2.0, 8.0, true))
			_track_band(at, made)
		"attack":
			drop_for_each(at, func(): return Items.roll("caravan", 3, rr))
			var band := pack_at(at, WCrowd.scale_near(self, seen_from, 1 + rr.randi() % 3))
			var made := []
			for k in band:
				made.append(_spawn_near(k, at, 4.0, 10.0, true))
			_track_band(at, made)
		"cairn":
			drop_for_each(at, func(): return Items.roll("vault", 3, rr))
		"unlit":
			# A band of the Unlit at their fire: gunmen and blades, and now and then a breaker
			drop_for_each(at + Vector3(1.5, 0, 0), func(): return Items.roll("camp", 2, rr) + Items.roll("caravan", 2, rr))
			var band := ["unlit_gun", "unlit_gun", "unlit_blade"]
			if rr.randf() < 0.5:
				band.append("unlit_blade")
			if rr.randf() < 0.45:
				band.append("unlit_mark")
			if rr.randf() < 0.4:
				band.append("unlit_flame")
			if rr.randf() < 0.3 or maxf(absf(at.x), absf(at.z)) > 900.0:
				band.append("unlit_brute")
			var made := []
			for k in band:
				made.append(_spawn_near(k, at, 2.0, 6.0, true))
			_track_band(at, made)
	shared("_w_road_sign", [at, kind, Vector2(seen_from.x, seen_from.z)])


## What marks the spot, seen from afar, and a word to those near enough to notice.
func _w_road_sign(at: Vector3, kind: String, from: Vector2) -> void:
	var n := Node3D.new()
	add_child(n)
	n.global_position = at
	var smoke := CPUParticles3D.new()
	smoke.amount = 40
	smoke.lifetime = 7.0
	smoke.direction = Vector3.UP
	smoke.spread = 8.0
	smoke.initial_velocity_min = 2.0
	smoke.initial_velocity_max = 3.5
	smoke.gravity = Vector3(0.4, 0.3, 0)
	smoke.scale_amount_min = 2.0
	smoke.scale_amount_max = 5.0
	var q := QuadMesh.new()
	var sm := StandardMaterial3D.new()
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.albedo_texture = LesserSpeeb.smoke_tex()
	sm.albedo_color = Color(0.25, 0.23, 0.22, 0.55) if kind != "cairn" else Color(0.75, 0.7, 0.6, 0.4)
	q.material = LesserSpeeb.soften(sm, 1.0, 6.0)
	smoke.mesh = q
	smoke.position.y = 1.0
	n.add_child(smoke)
	match kind:
		"camp", "attack", "unlit":
			_add(n, cyl(Vector3.ZERO, 0.9, 0.25, _m.cold, false), Vector3(0, 0.12, 0))
			var e := cyl(Vector3.ZERO, 0.45, 0.2, _m.ember, false)
			_add(n, e, Vector3(0, 0.25, 0))
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.55, 0.25)
			l.light_energy = 2.0
			l.omni_range = 12.0
			l.position.y = 1.0
			n.add_child(l)
		"cairn":
			for k in 5:
				_add(n, box(Vector3.ZERO, Vector3(1.0 - k * 0.15, 0.5, 0.9 - k * 0.12), _m.stone, k == 0, Vector3(0, k * 0.7, 0)), Vector3(1.6, 0.25 + k * 0.45, 0))
		"pack", "hl_lone", "hl_wait", "hl_band":
			smoke.emitting = false
	if kind != "pack" and not kind.begins_with("hl_"):
		var tw := n.create_tween()
		tw.tween_interval(240.0)
		tw.tween_callback(n.queue_free)
	else:
		n.queue_free()
	if player.global_position.distance_to(at) < 160.0 and not Net.dedicated:
		var dir := WPlaces.dir_word(Vector2(player.global_position.x, player.global_position.z), Vector2(at.x, at.z))
		hud.notify({
			"camp": "Smoke to the %s. Someone made camp there.",
			"fallen": "Smoke to the %s. A traveler lies still beside it.",
			"pack": "Forms crossing to the %s.",
			"attack": "Shouting to the %s, then silence. Smoke rises.",
			"cairn": "A cairn of stones to the %s. Something is buried there.",
			"unlit": "Masks by a fire to the %s. The Unlit are camped there.",
			"hl_lone": "Someone stands by the road to the %s, and does not wave.",
			"hl_wait": "Fresh tracks leave the road to the %s, and do not come back.",
			"hl_band": "Grey figures cross the land to the %s, guns on their backs.",
		}[kind] % dir)


## Testing aid: which drawn thing makes the screen bright at px? Each candidate is hidden in turn.
func _debug_find_bright(px: Vector2i) -> void:
	var cam := get_viewport().get_camera_3d()
	var lum := func() -> float:
		await get_tree().process_frame
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		return get_viewport().get_texture().get_image().get_pixelv(px).get_luminance()
	var base: float = await lum.call()
	var s: Array = []
	for n in get_tree().root.find_children("*", "Node", true, false):
		if (n is VisualInstance3D or n is CanvasItem) and n.is_visible_in_tree():
			s.append(n)
	print("BRIGHT at %s base=%.2f candidates=%d" % [px, base, s.size()])
	while s.size() > 1:
		var half: Array = s.slice(0, s.size() / 2)
		for n in half:
			n.visible = false
		var now: float = await lum.call()
		for n in half:
			n.visible = true
		print("BRIGHT step %d -> %.2f" % [half.size(), now])
		s = half if absf(now - base) > 0.06 else s.slice(s.size() / 2)
	var g: Node = s[0]
	g.visible = false
	var fin: float = await lum.call()
	print("BRIGHT FOUND %s %s lum %.2f->%.2f path=%s" % [g.name, g.get_class(), base, fin, str(g.get_path()).right(160)])
	g.visible = true
	# Go down through its children to the one that draws it
	while true:
		var best: Node = null
		for c in g.get_children():
			if not (c is CanvasItem or c is VisualInstance3D) or not c.visible:
				continue
			c.visible = false
			var v: float = await lum.call()
			c.visible = true
			if absf(v - base) > 0.06:
				print("BRIGHT child %s %s lum->%.2f rect=%s mod=%s script=%s" % [c.name, c.get_class(), v, (c as Control).get_global_rect() if c is Control else "", c.modulate if c is CanvasItem else "", c.get_script().resource_path if c.get_script() else ""])
				best = c
		if best == null:
			break
		g = best
	print("BRIGHT LEAF %s %s path=%s" % [g.name, g.get_class(), str(g.get_path())])
	if g is Control:
		for c in g.get_children():
			print("   kid %s %s vis=%s rect=%s" % [c.name, c.get_class(), c.visible if c is CanvasItem else "", (c as Control).get_global_rect() if c is Control else ""])
	if g is Node3D:
		print("   d=%.2f pos=%s parent=%s script=%s" % [cam.global_position.distance_to((g as Node3D).global_position), (g as Node3D).global_position, g.get_parent().name, g.get_script()])
	if g is MeshInstance3D:
		print("   mesh=%s mat=%s" % [(g as MeshInstance3D).mesh, (g as MeshInstance3D).material_override])
		var mm = (g as MeshInstance3D).material_override
		if mm == null and (g as MeshInstance3D).mesh:
			mm = (g as MeshInstance3D).mesh.surface_get_material(0)
		if (g as MeshInstance3D).mesh is BoxMesh:
			print("   box=%s scale=%s" % [((g as MeshInstance3D).mesh as BoxMesh).size, (g as Node3D).global_transform.basis.get_scale()])
		if mm is StandardMaterial3D:
			var sm := mm as StandardMaterial3D
			print("   albedo=%s emit=%s %s x%.1f shade=%d nodepth=%s bill=%d fixed=%s tr=%d" % [sm.albedo_color, sm.emission_enabled, sm.emission, sm.emission_energy_multiplier, sm.shading_mode, sm.no_depth_test, sm.billboard_mode, sm.fixed_size, sm.transparency])
		var par := g.get_parent()
		print("   parent kids=%d pos=%s gp=%s gpscript=%s" % [par.get_child_count(), (par as Node3D).global_position, par.get_parent().name, par.get_parent().get_script()])
		for k in par.get_children():
			print("     sib %s %s" % [k.get_class(), (k as MeshInstance3D).mesh if k is MeshInstance3D else ""])
	if g is CPUParticles3D:
		print("   amount=%d mesh=%s" % [(g as CPUParticles3D).amount, (g as CPUParticles3D).mesh])


## Testing aid: what is drawn near the eye, and what lands where on the screen (to find stray squares)
func _debug_whats_drawn() -> void:
	var cam := get_viewport().get_camera_3d()
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var p := g.global_position
		var d := cam.global_position.distance_to(p)
		if cam.is_position_behind(p):
			continue
		var sp := cam.unproject_position(p)
		if d < 3.0 or (d < 60.0 and sp.x > 560 and sp.x < 760 and sp.y > 150 and sp.y < 560):
			var mesh := ""
			if g is MeshInstance3D and (g as MeshInstance3D).mesh:
				mesh = (g as MeshInstance3D).mesh.get_class()
			print("DRAWN %s %s mesh=%s d=%.2f screen=%s path=%s" % [g.name, g.get_class(), mesh, d, Vector2i(sp), str(g.get_path()).right(90)])
	for n in get_tree().root.find_children("*", "Control", true, false):
		var c := n as Control
		if c.is_visible_in_tree() and (c is ColorRect or c is TextureRect or c is Panel) and c.get_global_rect().size.x < 40 and c.get_global_rect().size.y < 40 and c.get_global_rect().size.x > 4:
			print("UI %s %s rect=%s path=%s" % [c.name, c.get_class(), c.get_global_rect(), str(c.get_path()).right(90)])


var _tops := {}
var qbot_seen := {}
var qbot_friend_ready := false

func _w_qbot_probe(qid: String) -> void:
	if Net.authority():
		return
	var q: Dictionary = quests.quests.get(qid, {})
	shared("_rq_qbot_seen", [Net.me(), qid, int(q.get("stage", -1)), str(q.get("state", "none"))])


func _rq_qbot_seen(by: int, qid: String, stage: int, state: String) -> void:
	if Net.authority():
		qbot_seen[qid] = [stage, state]
		qbot_friend_ready = true


const QBOT_BUDGET := {
	"stuck": [0, "no tale may get stuck"],
	"desync": [0, "a friend sees every tale at the stage and state the host has"],
	"p90_min": [35.0, "nine tales in ten take about half an hour or less (estimate; worlds differ by up to 5 min)"],
	"gap_p90": [30.0, "nine tales in ten pay something at least every half hour (worlds differ by up to 6 min)"],
	"walk_p50": [0.65, "the typical tale is not mostly walking"],
	"same_shape": [43, "no more tales may play exactly like another (cut this as clusters get their twists)"],
}


## Testing aid: a ward is worn in its slot and wards its land; taken off it no longer does; an old
## save's gas mask moves from the head to the face.
## Testing aid: earlier checks share the world and may leave the pilgrim riding, aboard, at sea or out on
## an isle, with roaming events about: back to the start, on foot, with none.
func _debug_home() -> void:
	if player.mount:
		dismount()
	if player.vessel != null and is_instance_valid(player.vessel):
		_leave_boat(player.vessel)
	player.place(spawn_pos, spawn_yaw)
	for id in events.active.keys():
		events.active.erase(id)
	await get_tree().create_timer(0.3).timeout


## Testing aid: earlier checks share the world, so make room in the pack before a check gives things.
## Testing aid: stand on open ground, out of any town, camp or beacon's keeping, where forms may come.
func _debug_open() -> void:
	var c := player.global_position
	for ring in range(0, 12):
		for j in 8:
			var q := c + Vector3(cos(TAU * j / 8.0), 0, sin(TAU * j / 8.0)) * ring * 60.0
			q = Vector3(q.x, terrain.height_at(q.x, q.z), q.z)
			if terrain.is_water(q.x, q.z, -0.2) or safe_at(q) or settlement_at(q, 120.0) != "" or base_at(q, 80.0) >= 0:
				continue
			player.place(q + Vector3(0, 0.5, 0), 0.0)
			return


func _debug_room(n := 4) -> void:
	for i in range(inv.slots.size() - 1, maxi(-1, inv.slots.size() - 1 - n), -1):
		inv.take_slot(i)


## A small house ahead of the player, for pictures and the house check: two floors' worth of cells, timber,
## stone and iron walls, a doorway with a door, a window, and furniture inside. Returns the piece ids by role.
func _debug_house(inside := false) -> Dictionary:
	var G := WBuilder.GRID
	var f := -player.global_transform.basis.z
	f.y = 0.0
	f = f.normalized()
	var c0 := player.global_position + f * 11.0
	var ci := floori(c0.x / G)
	var cj := floori(c0.z / G)
	var out := {}
	for d in [[0, 0], [1, 0]]:
		var b := builder._cell_base(ci + d[0], cj + d[1])
		builder._rq_build(1, "floor", Vector3((ci + d[0] + 0.5) * G, b, (cj + 0.5) * G), 0.0)
	var base: float = builder._floor_top(ci, cj)
	# Edges: the far side (z = cj), the near side (z = cj + 1), and the two ends
	var walls := [
		["wall", Vector3((ci + 0.5) * G, base, cj * G), 0.0, 0], ["window", Vector3((ci + 1.5) * G, base, cj * G), 0.0, 1],
		["doorway", Vector3((ci + 0.5) * G, base, (cj + 1) * G), 0.0, 0], ["window", Vector3((ci + 1.5) * G, base, (cj + 1) * G), 0.0, 0],
		["wall", Vector3(ci * G, base, (cj + 0.5) * G), PI * 0.5, 1], ["wall", Vector3((ci + 2) * G, base, (cj + 0.5) * G), PI * 0.5, 2],
	]
	for wl in walls:
		builder._rq_build(1, wl[0], wl[1], wl[2])
	for pid in pieces:
		var pc: Dictionary = pieces[pid]
		for wl in walls:
			if pc.kind == wl[0] and pc.pos.distance_to(wl[1]) < 0.1 and wl[3] > 0:
				builder._w_tier(pid, wl[3], 500.0)
		if pc.kind == "doorway":
			out.doorway = pid
		if pc.kind == "wall" and pc.pos.distance_to(walls[0][1]) < 0.1:
			out.wall = pid
	builder._rq_build(1, "door", pieces[out.doorway].pos, 0.0)
	var mid := Vector3((ci + 1) * G, base, (cj + 0.5) * G)
	builder._rq_build(1, "bed", mid + Vector3(1.6, 0, -0.6), 0.0)
	builder._rq_build(1, "table", mid + Vector3(-1.0, 0, -0.5), 0.0)
	builder._rq_build(1, "chair", mid + Vector3(-1.0, 0, 0.4), PI)
	builder._rq_build(1, "shelf", mid + Vector3(-2.4, 0, -0.9), 0.0)
	builder._rq_build(1, "stove", mid + Vector3(0.4, 0, -1.0), 0.0)
	builder._rq_build(1, "rug", mid + Vector3(0.0, 0.02, 0.4), 0.0)
	builder._rq_build(1, "floorlamp", mid + Vector3(2.5, 0, 1.0), 0.0)
	var eye := mid + Vector3(-2.2, 0.4, 1.0) if inside else mid + Vector3(1.5, 0, G * 3.0)
	if not inside:
		eye.y = maxf(terrain.height_at(eye.x, eye.z), base) + 0.4
	var to := mid + (Vector3(1.6, 0, -0.6) if inside else Vector3.ZERO) - eye
	player.place(eye, atan2(-to.x, -to.z))
	return out


const WARMS_SLOT := {"frost": "cloak", "sun": "neck", "steppe": "hands"}


func _recipe_shown(id: String) -> bool:
	for r in Items.RECIPES:
		if r.id == id and (not r.has("needs") or flags.has(r.needs)) and (not r.has("fires") or has_verb(int(r.fires))):
			return true
	return false


func _pack_total() -> int:
	var n := 0
	for sl in inv.slots:
		if sl != null:
			n += int(sl.n)
	return n

# ================================================================== what now

## Three goals, always: the next step on the beacon road, the nearest thing worth doing, and
## something to grow toward. Each is {kind, title, text, at (Vector3 or null)}.
## The trades of the others in the fellowship, by name, so What now can say whom to ask.
var trades_of := {}
var _gate_t := 1.0
var _trade_tell_t := 2.0


## Every so often each pilgrim tells the others their trade, so one who joins late learns them too.
func _trade_tell_tick(delta: float) -> void:
	if not Net.online:
		return
	_trade_tell_t -= delta
	if _trade_tell_t <= 0.0:
		_trade_tell_t = 20.0
		shared("_w_trade_of", [Net.me(), Net.my_name(), trades.trade])


func _w_trade_of(by: int, who: String, trade: String) -> void:
	if by == Net.me():
		return
	var nm := Net.name_of(by) if Net.players.has(by) else who
	if WTrades.TRADES.has(trade):
		trades_of[nm] = trade
	else:
		trades_of.erase(nm)


## What a friend's trade could give this pilgrim, as a What now goal, or {} if no one has it to give.
## Those who are no longer in the fellowship are not asked.
func trade_ask() -> Dictionary:
	var here := []
	for id in Net.players:
		here.append(str(Net.players[id].name))
	var asks := [
		["smith", "tempered", "The best blades and plate need it."],
		["tinker", "clockwork", "The great guns and the finer fittings need it."],
		["cook", "feast", "The best meal there is."],
		["alchemist", "elixir", "It heals, and ends burning and tar."],
	]
	for a in asks:
		if trades.is_(a[0]) or inv.count(a[1]) > 0:
			continue
		for nm in trades_of:
			if trades_of[nm] == a[0] and nm in here:
				var item := str(Items.info(a[1]).get("name", a[1]))
				return {"kind": "grow", "title": "Ask %s for %s" % [nm, item.to_lower()],
					"text": "%s is your %s. %s" % [nm, WTrades.TRADES[a[0]].name.to_lower(), a[2]], "at": null}
	return {}


# ------------------------------------------------------------------ squads

## A fellowship of many walks as squads of two to four. Pilgrims who keep together for half a minute
## fall into a squad; one who strays far from the rest of theirs for three minutes leaves it. Squadmates
## learn from each other's kills, and are shown first in the fellowship's list. The host decides.
const SQUAD_MAX := 4
const SQUAD_NEAR := 40.0      ## paces: walking together
const SQUAD_FORM := 30.0      ## seconds together before two fall in
const SQUAD_FAR := 150.0      ## paces: apart
const SQUAD_LEAVE := 180.0    ## seconds apart before one leaves
const SQUAD_STEP := 2.0
const SQUAD_SHARE := 0.5      ## of a kill's learning that reaches each squadmate near it
var squads := {}              ## peer -> squad number
var _squad_t := SQUAD_STEP
var _together := {}           ## host: "a:b" -> seconds near each other
var _apart := {}              ## host: peer -> seconds far from every squadmate
var _squad_next := 1


## One step of the host's reckoning, from where each pilgrim stands. Returns true if any squad changed.
func squads_step(pos: Dictionary, dt: float) -> bool:
	var changed := false
	for p in squads.keys():
		if not pos.has(p):
			squads.erase(p)
			changed = true
	var ids := pos.keys()
	ids.sort()
	for i in ids.size():
		for j in range(i + 1, ids.size()):
			var a = ids[i]
			var b = ids[j]
			var k := "%s:%s" % [a, b]
			if (pos[a] as Vector3).distance_to(pos[b]) < SQUAD_NEAR:
				_together[k] = float(_together.get(k, 0.0)) + dt
			else:
				_together.erase(k)
				continue
			if float(_together[k]) < SQUAD_FORM:
				continue
			var sa := int(squads.get(a, 0))
			var sb := int(squads.get(b, 0))
			if sa != 0 and sa == sb:
				continue
			if sa == 0 and sb == 0:
				squads[a] = _squad_next
				squads[b] = _squad_next
				_squad_next += 1
				changed = true
			elif sa == 0 and _squad_size(sb) < SQUAD_MAX:
				squads[a] = sb
				changed = true
			elif sb == 0 and _squad_size(sa) < SQUAD_MAX:
				squads[b] = sa
				changed = true
	# Strays leave
	for p in squads.keys():
		var near_any := false
		for q in squads:
			if q != p and squads[q] == squads[p] and (pos[p] as Vector3).distance_to(pos[q]) < SQUAD_FAR:
				near_any = true
				break
		if near_any:
			_apart.erase(p)
			continue
		_apart[p] = float(_apart.get(p, 0.0)) + dt
		if float(_apart[p]) >= SQUAD_LEAVE:
			squads.erase(p)
			_apart.erase(p)
			changed = true
	# A squad of one is no squad
	for p in squads.keys():
		if _squad_size(int(squads[p])) < 2:
			squads.erase(p)
			changed = true
	return changed


func _squad_size(sq: int) -> int:
	var n := 0
	for p in squads:
		if int(squads[p]) == sq:
			n += 1
	return n


## The others in this pilgrim's squad.
func squadmates(peer := -1) -> Array:
	if peer < 0:
		peer = Net.me()
	var sq := int(squads.get(peer, 0))
	if sq == 0:
		return []
	var out := []
	for p in squads:
		if p != peer and int(squads[p]) == sq:
			out.append(p)
	return out


func _w_squads(s: Dictionary) -> void:
	var before := squadmates()
	squads = s
	var now := squadmates()
	if Net.dedicated or now == before:
		return
	var names := now.map(func(p): return Net.name_of(p))
	if now.is_empty():
		hud.notify("You walk alone now.")
	elif before.is_empty():
		hud.notify("You walk with %s now. What one of you slays, the others learn from." % " and ".join(names))
	else:
		hud.notify("Your squad: %s." % ", ".join(names))


## A squadmate's kill: those of the squad within reach learn from it too.
func _w_squad_kill(by: int, kind: String, at: Vector3) -> void:
	if by == Net.me() or Net.dedicated or not by in squadmates():
		return
	if is_instance_valid(player) and player.global_position.distance_to(at) < SQUAD_FAR:
		award(kind, SQUAD_SHARE)


## Shown after a name in the fellowship's list.
func squad_tag(id: int) -> String:
	return "squad" if id in squadmates() else ""


## What a settler at the base this pilgrim stands in asks for, or "".
func settler_ask() -> String:
	var b := base_at(player.global_position, 20.0, true) if is_instance_valid(player) else -1
	if b < 0:
		return ""
	for s in settlers.list:
		if int(s.fire) == b and settlers.favour_text(s) != "":
			return settlers.favour_text(s)
	for s in settlers.list:
		if int(s.fire) == b:
			var t := WSettlers.want_text(s)
			if t != "":
				return t
	return ""


# ---- the roads about each town (WTownRoads): the fellowship's shared calls arrive here by name

func _w_safety(town: String, amount: int, who: String) -> void:
	town_roads._w_safety(town, amount, who)


func _w_safety_all(d: Dictionary) -> void:
	town_roads._w_safety_all(d)


func _w_plea(town: String, d: Dictionary, pd: Dictionary) -> void:
	town_roads._w_plea(town, d, pd)


func _w_plea_kept(town: String, who: String) -> void:
	town_roads._w_plea_kept(town, who)


# ------------------------------------------------------------------ feast days

## Every fifth day one town keeps a feast: by day its traders sell cheaper, and each pilgrim who comes is
## fed and given a little salt. Feasts go on after any ending (gameplay bible: the world after stays alive).
const FEAST_EVERY := 5
const FEAST_PRICE := 0.8
var _feasted_day := -1

func feast_town(d: int) -> String:
	if d < 2 or d % FEAST_EVERY != 2:
		return ""
	var towns: Array = WPlaces.SETTLEMENTS.keys().filter(func(k): return not WPlaces.SETTLEMENTS[k].get("isle", false))
	if towns.is_empty():
		return ""
	towns.sort()
	return str(towns[absi(hash(world_seed + d * 31)) % towns.size()])


func _feast_tick() -> void:
	var t := feast_town(day)
	if t == "" or night or _feasted_day == day or Net.dedicated:
		return
	if settlement_at(player.global_position) == t:
		_feasted_day = day
		give([["feast", 1], ["salt", 30]])
		sfx("choir", -10, null, 1.2)
		hud.notify("A feast day in %s. You are fed, and given salt; the traders sell cheaper today." % WPlaces.SETTLEMENTS[t].name)


## Everyone, every couple of seconds: gates barred at night where the roads are dangerous.
func _gates_tick(delta: float) -> void:
	for key in town_roads._gate_open_t.keys():
		town_roads._gate_open_t[key] = float(town_roads._gate_open_t[key]) - delta
		if float(town_roads._gate_open_t[key]) <= 0.0:
			town_roads._gate_open_t.erase(key)
	for k in town_roads.gates:
		var shut: bool = night and town_roads.safety_of(k) < 25
		town_roads.gates_shut[k] = shut
		for i in (town_roads.gates[k] as Array).size():
			var g: Dictionary = town_roads.gates[k][i]
			# A city's great gates shut at the dusk bell, whatever the roads (0.41)
			var closed: bool = (night if g.get("outer", false) else shut) and not town_roads._gate_open_t.has("%s:%d" % [k, i])
			if is_instance_valid(g.leaf):
				g.leaf.visible = closed
			if g.body is CollisionObject3D and is_instance_valid(g.body):
				g.body.collision_layer = 1 if closed else 0
			if is_instance_valid(g.knock):
				g.knock.set_meta("prompt", "Knock at the gate" if closed else "")
				g.knock.collision_layer = 1 if closed else 0
			var open = g.get("open")
			if open is Node3D and is_instance_valid(open):
				open.visible = not closed


## Whether this pilgrim knocks from inside a wall of this radius: a gate shut for the night still lets one out.
func _within_gate(k: String, r: float) -> bool:
	return Vector2(player.global_position.x, player.global_position.z).distance_to(WPlaces.spos(k)) < r - 0.2


## The city's night gate (0.41): opened without a word to one the city knows, for a toll to one the little towns
## speak for, and not at all to the cast-out.
func _knock_city(k: String, i: int) -> void:
	if not night:
		return
	sfx("thud", -2, null, 0.7)
	var key := "%s:%d" % [k, i]
	if _within_gate(k, float(WPlaces.SETTLEMENTS[k].radius)):
		town_roads._gate_open_t[key] = 8.0   # shut against the night, not against those who would go out into it
		hud.notify("\"Out? Now? It's your skin.\" The wicket opens.")
	elif int(rep.get(k, 0)) >= WTownBuild.CITY_KNOWN:
		town_roads._gate_open_t[key] = 8.0
		hud.notify("A face at the grille. \"%s. In, quickly.\" The wicket opens." % (town_roads.honour_title(k) if town_roads.honour_title(k) != "" else "It's you"))
	elif town_build.city_earned() and WCalendar.holy_today(self, "hesk"):
		town_roads._gate_open_t[key] = 8.0   # the Hesk, the day the toll began: no toll (bible: the Calendar, section 5)
		hud.notify("\"It's the Hesk. No toll tonight, not from anyone.\" The wicket opens.")
	elif town_build.city_earned() and inv.count("salt") >= WTownBuild.CITY_TOLL:
		inv.take("salt", WTownBuild.CITY_TOLL)
		town_roads._gate_open_t[key] = 8.0
		hud.notify("\"The night toll is %d salt.\" You pay it through the grille, and the wicket opens." % WTownBuild.CITY_TOLL)
	elif town_build.city_earned():
		hud.notify("\"The night toll is %d salt. No salt, no gate.\"" % WTownBuild.CITY_TOLL)
	else:
		hud.notify("\"We do not open to the cast-out after the bell. Not for salt, not for anything.\" The grille shuts.")


## Knocking at a barred gate: the watch opens to one they know (standing 2 or more), not to strangers.
func _knock(k: String, i: int) -> void:
	var g: Dictionary = town_roads.gates[k][i] if town_roads.gates.has(k) and i < (town_roads.gates[k] as Array).size() else {}
	if g.get("outer", false):
		_knock_city(k, i)
		return
	if not town_roads.gates_shut.get(k, false):
		return
	sfx("thud", -4, null, 0.8)
	if _within_gate(k, ward_r(k)):
		town_roads._gate_open_t["%s:%d" % [k, i]] = 8.0
		hud.notify("\"Out? Now? It's your skin.\" The bar is lifted.")
	elif int(rep.get(k, 0)) >= 2:
		town_roads._gate_open_t["%s:%d" % [k, i]] = 8.0
		hud.notify("\"It's you. Quick, in.\" The bar is lifted.")
	else:
		hud.notify("\"Not at night, not with the roads as they are.\" The gate stays shut. Clear the roads, or come back at dawn.")


## Rival towns: a town whose roads rot beside a neighbour's safe ones grumbles at those who keep the
## neighbour and not it, now and then.
func _rivals_dawn() -> void:
	for k in WPlaces.SETTLEMENTS:
		if town_roads.safety_of(k) > 25:
			continue
		var nb := ""
		var nd := INF
		for o in WPlaces.SETTLEMENTS:
			if o != k and WPlaces.spos(o).distance_to(WPlaces.spos(k)) < nd:
				nd = WPlaces.spos(o).distance_to(WPlaces.spos(k))
				nb = o
		if nb == "" or town_roads.safety_of(nb) < 60 or day - int(flags.get("grumble_" + k, -99)) < 3:
			continue
		if int(rep.get(k, 0)) <= 0:
			continue
		flags["grumble_" + k] = day
		rep[k] = int(rep.get(k, 0)) - 1
		if not Net.dedicated and int(rep.get(nb, 0)) > 0:
			hud.notify("The folk of %s grumble that you keep the roads of %s and not theirs." % [WPlaces.SETTLEMENTS[k].name, WPlaces.SETTLEMENTS[nb].name])


## Two towns with safe roads near this place, between which a trade caravan may run: [a, b] (2D), or [].
func convoy_route(from: Vector3) -> Array:
	var safe := []
	for k in WPlaces.SETTLEMENTS:
		if town_roads.safety_of(k) >= 60 and not WPlaces.on_shore(k):   # a caravan does not walk over the sea
			safe.append(k)
	var best := []
	var bd := 700.0
	for i in safe.size():
		for j in range(i + 1, safe.size()):
			var a: Vector2 = WPlaces.spos(safe[i])
			var b: Vector2 = WPlaces.spos(safe[j])
			if a.distance_to(b) > 2200.0:
				continue
			var q := Geometry2D.get_closest_point_to_segment(Vector2(from.x, from.z), a, b)
			var d := q.distance_to(Vector2(from.x, from.z))
			if d < bd:
				bd = d
				best = [a, b]
	return best


## The two towns a caravan at this place runs between: the two nearest.
func convoy_towns(p: Vector3) -> Array:
	var ks := WPlaces.SETTLEMENTS.keys()
	ks.sort_custom(func(a, b): return WPlaces.spos(a).distance_to(Vector2(p.x, p.z)) < WPlaces.spos(b).distance_to(Vector2(p.x, p.z)))
	return ks.slice(0, 2)


## Robbing a trade caravan: its goods, twice over, to the robber; both its towns hear of it.
func _rq_rob(by: int, id: int) -> void:
	if not Net.authority() or not events or not events.active.has(id) or events.active[id].kind != "convoy":
		return
	var at: Vector3 = events.active[id].pos
	for f in events.active[id].get("foes", []):
		if is_instance_valid(f) and f.is_alive():
			f.die(false)
	shared("_w_robbed", [by, at])
	shared("_w_event_end", [id, false, -2])


func _w_robbed(by: int, at: Vector3) -> void:
	for tn in convoy_towns(at):
		town_roads.safety[tn] = maxi(0, town_roads.safety_of(tn) - 10)
		rep[tn] = maxi(0, int(rep.get(tn, 0)) - 3)
	if by == Net.me() and not Net.dedicated:
		var r := RandomNumberGenerator.new()
		r.randomize()
		give(Items.roll("caravan", 6, r) + [["coin", r.randi_range(6, 12)]])
		hud.notify("You take what the caravan carried. %s and %s will hear of it." % [WPlaces.SETTLEMENTS[convoy_towns(at)[0]].name, WPlaces.SETTLEMENTS[convoy_towns(at)[1]].name])


## The plea of a town whose roads have gone dangerous, for What now, or {}.
func town_plea(me: Vector3) -> Dictionary:
	var best := {}
	var bd := 1500.0
	for k in town_roads.pleas:
		if not WPlaces.SETTLEMENTS.has(k) or town_roads.safety_of(k) >= WTownRoads.SAFETY_PLEA:
			continue
		var p := gpos(WPlaces.spos(k))
		if p.distance_to(me) < bd:
			bd = p.distance_to(me)
			best = {"kind": "near", "title": "A plea from %s" % WPlaces.SETTLEMENTS[k].name, "text": "%s Its roads are dangerous (%d): go out to the trouble on them, marked, or slay what prowls near the town and break the camps about it." % [town_roads.plea_ask(k), town_roads.safety_of(k)], "at": town_roads.plea_at(k)}
	return best


## A raid camp broken near a town pays its bounty: coin to those who broke it, and standing.
func _bounty(tn: String, at: Vector3, by: int) -> void:
	var before := int(rep.get(tn, 0))
	rep[tn] = before + WTownRoads.BOUNTY_REP
	if Net.dedicated:
		return
	if player.global_position.distance_to(at) < 120.0 or by == Net.me():
		give([["coin", WTownRoads.BOUNTY_COIN]])
		hud.notify("%s's bounty on the raid camp is paid: %d coin, and its folk's thanks." % [WPlaces.SETTLEMENTS[tn].name, WTownRoads.BOUNTY_COIN])
	town_roads._honour_check(tn, before)


## Wanted notices (see WWanted): the host's record told to all, news of a named one, and a pilgrim's asking.
func _w_wanted_all(d: Dictionary) -> void:
	if not Net.authority():
		wanted.from_data(d)


func _w_wanted_news(text: String) -> void:
	if not Net.dedicated and text != "":
		hud.notify(text)


func _w_wanted_paid(k: String, nm: String, by: int, coin: int, fit: String) -> void:
	if WPlaces.SETTLEMENTS.has(k):
		wanted.on_paid(k, nm, by, coin, fit)


func _rq_wanted_take(by: int, k: String, n: int) -> void:
	if Net.authority() and WPlaces.SETTLEMENTS.has(k):
		wanted.take(by, k, n)


func _rq_wanted_claim(by: int, k: String, n: int) -> void:
	if Net.authority() and WPlaces.SETTLEMENTS.has(k):
		wanted.claim(by, k, n)


func _rq_wanted_reached(by: int, k: String) -> void:
	if Net.authority() and WPlaces.SETTLEMENTS.has(k) and not wanted.rec(k).reached:
		wanted.rec(k).reached = true
		wanted.sync()


## Festivals (see WFestivals): the host's record told to all, a festival kept, the games' prize, and a pilgrim's doing.
func _w_fest_all(d: Dictionary) -> void:
	festivals.on_sync(d)


func _w_fest_kept(by: int, k: String, kind: int, extra: Dictionary) -> void:
	if WPlaces.SETTLEMENTS.has(k) and kind >= 0 and kind < WFestivals.FESTS.size():
		festivals.on_kept(by, k, kind, extra)


func _w_fest_won(best: String, secs: float, fit: String) -> void:
	festivals.on_won(best, secs, fit)


func _rq_fest_start(by: int, d: int) -> void:
	if Net.authority():
		festivals.start_run(by, d)


func _rq_fest_do(by: int, d: int, kind: int, brought: Array, secs := 0.0) -> void:
	if Net.authority():
		festivals.do(by, d, kind, brought, secs)


## The bounty a town has posted: the raid camp standing nearest it, or {}.
func bounty_of(k: String) -> Dictionary:
	if not events:
		return {}
	var best := {}
	var bd := WTownRoads.SAFETY_REACH + 300.0
	for id in events.active:
		var e: Dictionary = events.active[id]
		var d := Vector2(e.pos.x, e.pos.z).distance_to(WPlaces.spos(k))
		if e.kind == "camp" and d < bd:
			bd = d
			best = e
	return best


## The host keeps the bands met on the roads: one put down makes the nearest town's roads safer; one
## left alone for eight minutes, with no one near, digs in as a raid camp.
const BAND_DIG := 480.0
var road_bands: Array = []    ## host: {pos, foes, age}
var _band_t := 10.0

func _track_band(at: Vector3, made: Array) -> void:
	if not Net.authority():
		return
	var foes := made.filter(func(f): return f != null and is_instance_valid(f))
	if foes.is_empty():
		return
	var b := {"pos": at, "foes": foes, "age": 0.0, "slain": 0}
	road_bands.append(b)
	# Whether each one leaves the world put down (no health left) or only faded away far from everyone
	for f in foes:
		f.tree_exiting.connect(func():
			if f.hp <= 0.0 or f.has_meta("beaten"):
				b.slain = int(b.slain) + 1)


func _bands_tick(step := 10.0) -> void:
	for b in road_bands.duplicate():
		b.age = float(b.age) + step
		var alive := (b.foes as Array).filter(func(f): return is_instance_valid(f) and f.is_alive())
		var watched := false
		for t in targets():
			if t.global_position.distance_to(b.pos) < 150.0:
				watched = true
		# All gone: put down if any of them was slain; otherwise they only faded, far from everyone
		if alive.is_empty() and int(b.slain) > 0:
			road_bands.erase(b)
			var tn := town_roads.town_near(b.pos, WTownRoads.SAFETY_REACH)
			if tn != "":
				# Credited to whoever is nearest: they put it down
				var who := ""
				var wd := 400.0
				for id in Net.players if Net.online else [Net.me()]:
					var at = player.global_position if id == Net.me() and not Net.dedicated else (avatars[id].global_position if avatars.has(id) and is_instance_valid(avatars[id]) else null)
					if at != null and (at as Vector3).distance_to(b.pos) < wd:
						wd = (at as Vector3).distance_to(b.pos)
						who = Net.name_of(id) if Net.online else Net.my_name()
				shared("_w_safety", [tn, WTownRoads.SAFETY_BAND, who])
			continue
		if watched or (float(b.age) < BAND_DIG and not alive.is_empty()):
			continue
		road_bands.erase(b)
		for f in alive:
			f.die(false)
		# Left alone (or run from), the band digs in, and the town's roads are the worse for it
		var tn2 := town_roads.town_near(b.pos, WTownRoads.SAFETY_REACH + 200.0)
		if tn2 != "":
			shared("_w_safety", [tn2, -WTownRoads.SAFETY_FLED, ""])
		if events:
			events._dig_in(b.pos)


func what_now() -> Array:
	var out: Array = []
	var me := player.global_position
	# 1. The beacon road
	var main_q: Dictionary = {}
	for q in quests.active():
		if q.get("main", false):
			main_q = q
	if not main_q.is_empty():
		var s: Dictionary = quests.step_of(main_q)
		var t = quests.target_of(main_q)
		var txt: String = quests.step_text(main_q)
		if str(s.get("t", "")) in ["count", "kindle"]:
			var oil := inv.count("beacon_oil")
			txt += " You carry %d beacon oil." % oil
			if oil == 0:
				txt += " Render more at a workbench: 2 lamp oil, 10 salt, 4 ash-bloom." if flags.has("oilcraft") else ""
			var hint := quests.next_hint(main_q)
			if hint.begins_with(WQuests.KEY_HINT) and turned():
				txt += " The bowl is fouled: " + hint.trim_prefix(WQuests.KEY_HINT)
		out.append({"kind": "road", "title": "The beacon road", "text": txt, "at": t})
	elif lit.size() < 9:
		var nb := next_dark_beacon(me)
		if nb >= 0:
			out.append({"kind": "road", "title": "The beacon road", "text": "Kindle %s." % WPlaces.BEACONS[nb].name, "at": beacon_nodes[nb].pos})
	# 2. The nearest thing worth doing: a task taken up, a great one waiting, a town not yet seen
	var near: Dictionary = {}
	var nd := INF
	for q in quests.active():
		if q.get("main", false):
			continue
		var t = quests.target_of(q)
		if t is Vector3 and t.distance_to(me) < nd:
			nd = t.distance_to(me)
			near = {"kind": "near", "title": str(q.get("title", "A task")), "text": quests.step_text(q), "at": t}
	var tale_near := not near.is_empty()
	if near.is_empty():
		for k in WPlaces.SETTLEMENTS:
			if visited.has(k):
				continue
			var p := gpos(WPlaces.spos(k))
			if p.distance_to(me) < nd:
				nd = p.distance_to(me)
				near = {"kind": "near", "title": WPlaces.SETTLEMENTS[k].name, "text": "A settlement you have not seen. Its people will have work, and things to trade.", "at": p}
	if events:
		var ev: Dictionary = events.nearest(me)
		if not ev.is_empty() and ev.pos.distance_to(me) < 500.0:   # it will not wait: it comes first
			nd = ev.pos.distance_to(me)
			near = {"kind": "near", "title": events.title_of(ev), "text": events.goal_text(ev), "at": ev.pos}
	var plea := town_plea(me)
	if not plea.is_empty() and (plea.at as Vector3).distance_to(me) < nd:
		nd = (plea.at as Vector3).distance_to(me)
		near = plea
	# A notice never stands in front of a tale's step: it shows only when no task taken up has a place to go to
	var wg: Dictionary = wanted.goal(me) if wanted and not tale_near else {}
	if not wg.is_empty() and (wg.at as Vector3).distance_to(me) < nd:
		nd = (wg.at as Vector3).distance_to(me)
		near = wg
	var hg: Dictionary = heaps.goal(me) if heaps and not tale_near else {}
	if not hg.is_empty() and (hg.at as Vector3).distance_to(me) < nd:
		nd = (hg.at as Vector3).distance_to(me)
		near = hg
	var ag: Dictionary = afterward.goal(me) if afterward else {}
	if not ag.is_empty() and (str(ag.title) == "The Night of the Fires" or (ag.at as Vector3).distance_to(me) < nd):
		nd = (ag.at as Vector3).distance_to(me)
		near = ag
	# A festival today will not wait: it comes first; tomorrow's, if it is the nearest thing
	var fg: Dictionary = festivals.goal(me) if festivals else {}
	if not fg.is_empty() and (festivals.active() or (fg.at as Vector3).distance_to(me) < nd):
		nd = (fg.at as Vector3).distance_to(me)
		near = fg
	for l in lairs:
		if lair_ready(l) and l.pos.distance_to(me) < minf(nd, 700.0):
			nd = l.pos.distance_to(me)
			near = {"kind": "near", "title": l.name, "text": "%s waits here, under the dark smoke. Bring friends." % LesserSpeeb.BOSSES[l.boss].name, "at": l.pos}
	if near.is_empty():
		near = {"kind": "near", "title": "Work", "text": "Ask in the settlements: there is always work.", "at": null}
	out.append(near)
	# 3. Something to grow toward
	var grow: Dictionary
	if not skills.boon_offer.is_empty():
		grow = {"kind": "grow", "title": "A beacon boon waits", "text": "Touch any lit beacon to choose it.", "at": null}
	elif not trade_ask().is_empty():
		grow = trade_ask()
	elif settler_ask() != "":
		grow = {"kind": "grow", "title": "A settler asks", "text": settler_ask(), "at": null}
	elif skills.points > 0:
		grow = {"kind": "grow", "title": "%d skill point%s to spend" % [skills.points, "" if skills.points == 1 else "s"], "text": "Press %s to learn something." % Game.key_text("skills"), "at": null}
	else:
		var best := ""
		var lv := 999
		for g in ArmsDB.GUNS:
			if ArmsDB.far(g):
				continue   # the far arms come of the far lands' stuff, not of a level
			var u := int(ArmsDB.GUNS[g].get("unlock", 1))
			if u > skills.level and u < lv:
				lv = u
				best = g
		if best != "":
			grow = {"kind": "grow", "title": "Level %d: the %s" % [lv, ArmsDB.GUNS[best].name], "text": "%d experience to the next level. Kindle beacons, finish tasks and kill enemies." % maxi(0, WSkills.need(skills.level) - skills.xp), "at": null}
		else:
			grow = {"kind": "grow", "title": "Grow strong", "text": "Rework your arms with better fittings at a workbench.", "at": null}
	out.append(grow)
	return out


## The open sea (WOpenSea): what the host says to all, and what is asked of the host.
func _w_sea4(what: String, args: Array) -> void:
	if open_sea:
		open_sea.on_shared(what, args)


func _rq_sea4(by: int, what: String, args: Array) -> void:
	if open_sea:
		open_sea.host_rq(by, what, args)


func _w_event_start(id: int, kind: String, p: Vector3) -> void:
	if events:
		events.start(id, kind, p)


func _w_event_end(id: int, won: bool, by: int) -> void:
	if events:
		events.end(id, won, by)


## A step in a roaming event, from the host (WEvents.step): the crew get up, the striders come, the thieves turn.
func _w_event_step(id: int, what: String, a: Array) -> void:
	if events:
		events.step(id, what, a)


## Testing aid: one Escape closes exactly one layer, whatever is open (the pack, the map, building,
## the settings over the menu, the menu).
func _esc_once() -> void:
	var esc := InputEventKey.new()
	esc.keycode = KEY_ESCAPE
	esc.physical_keycode = KEY_ESCAPE
	esc.pressed = true
	Input.parse_input_event(esc)
	await get_tree().process_frame
	var up := InputEventKey.new()
	up.keycode = KEY_ESCAPE
	up.physical_keycode = KEY_ESCAPE
	Input.parse_input_event(up)
	await get_tree().process_frame
	await get_tree().process_frame


var _feet_lead := Vector3.ZERO   ## (testing aid) the one they follow walks on, so they walk after him


func _feet_measure(batch: Array, secs: float) -> Array:
	var data := {}
	for b in batch:
		data[b[0]] = {"h": [], "hi": [], "slide": [], "hist": [], "lb": -1, "lq": Vector3.ZERO, "v": [], "span": 0.0}
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		if dt <= 0.0:
			continue
		t += dt
		if _feet_lead != Vector3.ZERO:
			var pp := player.global_position + _feet_lead * dt
			pp.y = terrain.height_at(pp.x, pp.z) + 0.05
			player.global_position = pp
		for b in batch:
			var e: Node3D = b[1]
			var d: Dictionary = data[b[0]]
			if not is_instance_valid(e) or e.is_queued_for_deletion():
				continue
			var sk := _feet_skel(e)
			if sk == null:
				continue
			d["seen"] = true
			if not d.has("feet"):
				d["feet"] = _feet_bones(sk)
			var lo := 1e9
			var lb := -1
			var lp := Vector3.ZERO
			# a Stepper's legs are in the bones only while the skin is drawn: it keeps that pose for us
			if not d.has("stp"):
				var sts := sk.get_children().filter(func(c): return c is Stepper or c is LegStepper)
				d["stp"] = sts[0] if not sts.is_empty() else null
				if is_instance_valid(d.stp):
					d.stp.keep = true
			var posed: Dictionary = d.stp.posed if is_instance_valid(d.stp) else {}
			if is_instance_valid(d.stp) and (posed.is_empty() or d.stp.posed_n == d.get("pn", -1)):
				continue   # (not drawn yet, or not drawn again since: its bones go with its clip's ticks)
			if is_instance_valid(d.stp):
				d["pn"] = d.stp.posed_n
			var dts: float = t - float(d.get("lt", t - dt))
			d["lt"] = t
			# Each foot on its own: while it stays down (within a few cm of its lowest), how far it drifts over
			# the ground in that time, against how far the body went
			if not d.has("runs"):
				d["runs"] = {}
				d["drift"] = 0.0
				d["went"] = 0.0
			for bi in d.feet:
				var wp: Vector3 = sk.global_transform * ((posed[bi] as Transform3D).origin if posed.has(bi) else sk.get_bone_global_pose(bi).origin)
				var fh := wp.y - terrain.height_at(wp.x, wp.z)
				var r: Dictionary = d.runs.get(bi, {"min": 1e9})
				r.min = minf(float(r.min), fh)
				if fh < float(r.min) + 0.03:
					if not r.has("from"):
						r["from"] = wp
						r["body"] = e.global_position
						r["t"] = t
				elif r.has("from"):
					var span := t - float(r.t)
					var bw := Vector2(e.global_position.x - (r.body as Vector3).x, e.global_position.z - (r.body as Vector3).z).length()
					if span > 0.12 and bw > 0.1:
						d.drift += Vector2(wp.x - (r.from as Vector3).x, wp.z - (r.from as Vector3).z).length()
						d.went += bw
					r.erase("from")
				d.runs[bi] = r
				if wp.y < lo:
					lo = wp.y
					lb = bi
					lp = wp
			if lb < 0:
				continue
			var here := e.global_position
			d.hist.append([t, here])
			while d.hist.size() > 2 and t - float(d.hist[0][0]) > 0.25:
				d.hist.pop_front()
			var vb := Vector3.ZERO
			if t - float(d.hist[0][0]) > 0.15:
				vb = (here - (d.hist[0][1] as Vector3)) / (t - float(d.hist[0][0]))
			vb.y = 0.0
			var h := lp.y - terrain.height_at(lp.x, lp.z)
			var q := e.global_transform.affine_inverse() * lp
			if lb == d.lb:
				d.span = maxf(d.span, (q - d.lq).length() / dts)
			var mv := vb.length()
			if is_instance_valid(d.stp):
				d["step"] = true
			if e is LesserSpeeb and (e as LesserSpeeb)._fb and (e as LesserSpeeb)._fb.anim and mv > 0.6:
				var fb2: FoeBody = (e as LesserSpeeb)._fb
				var key2 := "%s@%.1f/%.2f" % [fb2.anim.current_animation.get_slice("/", 1) if "/" in fb2.anim.current_animation else fb2.anim.current_animation, fb2.anim.speed_scale, Stride.of(fb2.skel, fb2.anim, fb2.anim.current_animation)]
				var hist: Dictionary = d.get("clips", {})
				hist[key2] = int(hist.get(key2, 0)) + 1
				d["clips"] = hist
			if mv > 0.6:
				var apx: AnimationPlayer = null
				for c in e.find_children("*", "AnimationPlayer", true, false):
					apx = c
					break
				if apx and apx.current_animation != "":
					var ah := Stride.ahead(sk, apx, apx.current_animation)
					if ah != Vector3.ZERO:
						var fwd2 := ah * signf(apx.speed_scale)
						d["ang"] = d.get("ang", []) + [rad_to_deg(Vector2(fwd2.x, fwd2.z).angle_to(Vector2(vb.x, vb.z)))]
			if false and mv > 0.6 and e is WBeast:
				# which way its body points against the way it goes (head bone from its spine's base)
				var hb := -1
				var tb := -1
				for bi2 in sk.get_bone_count():
					var bn2 := sk.get_bone_name(bi2).to_lower()
					if hb < 0 and bn2.begins_with("head"):
						hb = bi2
					if tb < 0 and ("spine_base" in bn2 or "pelvis" in bn2):
						tb = bi2
				if hb >= 0 and tb >= 0:
					var ax: Vector3 = sk.global_transform * sk.get_bone_global_pose(hb).origin - sk.global_transform * sk.get_bone_global_pose(tb).origin
					d["ang"] = d.get("ang", []) + [rad_to_deg(Vector2(ax.x, ax.z).angle_to(Vector2(vb.x, vb.z)))]
			if _feet_sole and t >= float(d.get("st", 0.0)):
				# The skin itself, now and then: where its lowest point is over the ground below it
				d["st"] = t + 0.1
				var sl0 := _sole_low(e)
				var own := here.y - (float((e as LesserSpeeb).spec.radius) if e is LesserSpeeb else 0.0)
				var aloft := e is CharacterBody3D and not (e as CharacterBody3D).is_on_floor()
				if sl0.x < 1e8 and (mv > 0.6 or mv < 0.05):
					var tag := ("m" if mv > 0.6 else "i")
					if aloft:
						d["air" + tag] = int(d.get("air" + tag, 0)) + 1
					else:
						d.get_or_add("s" + tag, []).append(sl0.y - terrain.height_at(sl0.x, sl0.z))
					d.get_or_add("r" + tag, []).append(sl0.y - own)
					var cn := "-"
					for ap in e.find_children("*", "AnimationPlayer", true, false):
						if (ap as AnimationPlayer).is_playing():
							cn = str((ap as AnimationPlayer).current_animation).get_slice("|", 1) if "|" in str((ap as AnimationPlayer).current_animation) else str((ap as AnimationPlayer).current_animation)
							break
					(d.get_or_add("rc", {}) as Dictionary).get_or_add(cn + ("(buried)" if e is LesserSpeeb and (e as LesserSpeeb)._buried > 0.05 else ("" if not aloft else "(air)")), []).append(sl0.y - own)
					d.get_or_add("g" + tag, []).append(own - terrain.height_at(here.x, here.z))
			if mv > 0.6:
				d.v.append(mv)
				d.h.append(h)
				if lb == d.lb:
					var fw: Vector3 = e.global_transform.basis * ((q - (d.lq as Vector3)) / dts)
					fw.y = 0.0
					d.slide.append((vb + fw).length() / mv)
			elif mv < 0.05:
				d.hi.append(h)
			d.lb = lb
			d.lq = q
	var out := []
	for b in batch:
		var d: Dictionary = data[b[0]]
		if not d.has("seen"):
			out.append("%s nobones" % b[0])
			continue
		var h := _med(d.h)
		var hi := _med(d.hi)
		var sl: float = float(d.drift) / float(d.went) if float(d.get("went", 0.0)) > 0.5 else NAN
		var v := _med(d.v)
		var flag := ""
		if d.h.size() >= 20 and (h > 0.16 or h < -0.12 or sl > 0.35):
			flag = " BAD"
		if d.hi.size() >= 20 and (hi > 0.16 or hi < -0.12):
			flag = " BAD"
		var sk2 := _feet_skel(b[1]) if is_instance_valid(b[1]) else null
		var fb := ",".join(PackedStringArray((d.get("feet", []) as Array).slice(0, 2).map(func(x): return sk2.get_bone_name(x) if sk2 else "?")))
		if d.has("clips"):
			var hk: Dictionary = d.clips
			var ks := hk.keys()
			ks.sort_custom(func(a, b2): return hk[a] > hk[b2])
			b[0] += " " + ",".join(PackedStringArray(ks.slice(0, 3).map(func(k): return "%s x%d" % [k, hk[k]])))
		if d.has("step"):
			b[0] += " stepper"
		if d.has("ang"):
			b[0] += " heading_off=%.0f signed=%.0f" % [_med((d.ang as Array).map(func(x): return absf(x))), _med(d.ang)]
		if _feet_sole:
			# Judged by the skin when it is watched: its lowest point against the body's own floor, on the ground
			var on_ground := []
			for cn in d.get("rc", {}):
				if not "(" in cn:
					on_ground.append_array(d.rc[cn])
			flag = " BAD" if on_ground.size() >= 10 and absf(_med(on_ground)) > 0.04 else (flag.replace("BAD", "bones-only") if flag != "" else "")
			b[0] += " SOLE=%.3f/%.3f REL=%.3f/%.3f GAP=%.3f/%.3f (n=%d/%d air=%d/%d)" % [_med(d.get("sm", [])), _med(d.get("si", [])),
				_med(d.get("rm", [])), _med(d.get("ri", [])), _med(d.get("gm", [])), _med(d.get("gi", [])),
				d.get("sm", []).size(), d.get("si", []).size(), int(d.get("airm", 0)), int(d.get("airi", 0))]
			var rc: Dictionary = d.get("rc", {})
			for cn in rc:
				b[0] += " {%s:%.3f n%d}" % [cn, _med(rc[cn]), rc[cn].size()]
		out.append("%s v=%.2f h=%.2f idle_h=%.2f slide=%.2f footv=%.1f n=%d/%d [%s]%s" % [b[0], v, h, hi, sl, d.span, d.h.size(), d.hi.size(), fb, flag])
	return out


## (testing aid, feet_sole=1) also the lowest point of the skin, skinned on the CPU: what the eye sees on the ground
var _feet_sole := "feet_sole=1" in OS.get_cmdline_user_args()
var _sole_arrs := {}


## The lowest point of a body's visible skinned meshes, in the world (x, y, z); x is 1e9 when it has none.
func _sole_low(e: Node) -> Vector3:
	var best := Vector3(1e9, 1e9, 0)
	for mi in e.find_children("*", "MeshInstance3D", true, false):
		var mm := mi as MeshInstance3D
		if mm.mesh == null or mm.skin == null or not mm.is_visible_in_tree():
			continue
		var sk := mm.get_node_or_null(mm.skeleton) as Skeleton3D
		if sk == null:
			continue
		var skin := mm.skin
		var mats := {}
		for si in mm.mesh.get_surface_count():
			var key := mm.mesh.get_rid().get_id() * 64 + si
			if not _sole_arrs.has(key):
				_sole_arrs[key] = mm.mesh.surface_get_arrays(si)
			var arr: Array = _sole_arrs[key]
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bones = arr[Mesh.ARRAY_BONES]
			var wts = arr[Mesh.ARRAY_WEIGHTS]
			if v.is_empty() or bones == null or wts == null:
				continue
			var per: int = bones.size() / v.size()
			for i in range(0, v.size(), 2):
				var p: Vector3 = v[i]
				var sum := Vector3.ZERO
				var wsum := 0.0
				for j in per:
					var wj: float = wts[i * per + j]
					if wj <= 0.0:
						continue
					var bi: int = bones[i * per + j]
					if not mats.has(bi):
						var bone := -1
						if bi < skin.get_bind_count():
							bone = skin.get_bind_bone(bi)
							if bone < 0:
								bone = sk.find_bone(skin.get_bind_name(bi))
						mats[bi] = null if bone < 0 else sk.global_transform * sk.get_bone_global_pose(bone) * skin.get_bind_pose(bi)
					if mats[bi] == null:
						continue
					sum += (mats[bi] as Transform3D) * p * wj
					wsum += wj
				if wsum > 0.0:
					var q := sum / wsum
					if q.y < best.y:
						best = q
	return Vector3(best.x, best.y, best.z) if best.x < 1e8 else best


## The bones a body stands on: its feet, toes, paws and hooves by name, or else the ends of its limbs (the bones
## with no children, past the first three from the root).
static func _feet_bones(sk: Skeleton3D) -> Array:
	var out := []
	for bi in sk.get_bone_count():
		var nm := sk.get_bone_name(bi).to_lower()
		if "tail" in nm or "wing" in nm or "weapon" in nm or "hair" in nm or "pole" in nm or "target" in nm:
			continue
		for w in ["foot", "toe", "ankle", "heel", "paw", "hoof", "feet", "pie", "talon", "claw"]:
			if w in nm:
				out.append(bi)
				break
	var defs := out.filter(func(b): return sk.get_bone_name(b).begins_with("DEF"))
	if not defs.is_empty():
		out = defs
	# (the skinned feet, where a rig keeps its FK and IK controls as bones too)
	var binds := out.filter(func(b): return "_bind_" in sk.get_bone_name(b).to_lower())
	if not binds.is_empty():
		out = binds
	# feet named for Stride (SCANS "feet"), and the legs a LegStepper steps: their tips
	if not Stride.named_feet(sk).is_empty():
		out = Stride.named_feet(sk)
	for c in sk.get_children():
		if c is LegStepper and not (c as LegStepper)._legs.is_empty():
			out = (c as LegStepper)._legs.map(func(l): return l[0][l[0].size() - 1])
	if out.is_empty():
		for bi in sk.get_bone_count():
			var depth := 0
			var p := bi
			while p >= 0:
				p = sk.get_bone_parent(p)
				depth += 1
			if sk.get_bone_children(bi).is_empty() and depth > 3:
				out.append(bi)
	return out


func _feet_skel(e: Node) -> Skeleton3D:
	var best: Skeleton3D = null
	for s in e.find_children("*", "Skeleton3D", true, false):
		if best == null or (s as Skeleton3D).get_bone_count() > best.get_bone_count():
			best = s
	return best


static func _med(a: Array) -> float:
	if a.is_empty():
		return NAN
	var s := a.duplicate()
	s.sort()
	return float(s[s.size() / 2])


## Where a cigarette's drawn lit end is, from the mesh itself, and how far its glow and ember sit from it.
func _cig_measure(c: WSmoke) -> Dictionary:
	var ab: AABB = c._cig.get_aabb()   # in the cigarette's own space: its length along -Z
	var tip: Vector3 = c._cig.global_transform * Vector3(ab.get_center().x, ab.get_center().y, ab.position.z)
	var off: float = maxf(tip.distance_to(c._glow.global_position), tip.distance_to(c._ember.global_position))
	return {"off": off, "len": ab.size.z, "thin": ab.size.x < 0.01 and ab.size.y < 0.01}
