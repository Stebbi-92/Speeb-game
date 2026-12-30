#!/usr/bin/env python3
"""The road bot: plays Brelm's beacon road in simulated hours and measures it against the gameplay bible.

It plays on the real world: the places, the beacon road's steps and the land/sea map come from the game
(debug_worlddump, see tools/roadbot.sh). What a fellowship does is simulated, with a clock: travel at a
real pace for each way of going (on foot, on the cat, by boat), the beacon road's steps in order, the keys
the fouled bowls want, and the side things a normal fellowship stops for on the way. Every cost is a named
constant below, so a change to the game or to how we think people play is one line.

It reports what the bible's playtest table asks: hours to each beacon (against the 100-hour arc), the
longest stretch with no new goal, and milestones per evening. Three paces: "rush" (the road only),
"normal" (a fellowship at normal pace: the bible's target) and "full" (everything, the keeping).

After the ninth fire it plays the ending (Lena, the Lake Stair, the Tenth Hall, the page). On the way it makes a
base and draws settlers, answers some towns' pleas for safe roads, and takes the near isles' tales (by raft once
its plate is made for them, else by sloop). At sea at night, far out, it meets the Drowned Fleet's grey ships and
boards most (each named ship's keepsake once); it lights the lighthouses of the lanes it sails (the Fleet Log's
always, the far lands' at its choosing), slows in the Kelp Forest, and may build the longboat at the sixth fire. The Order keeps' day-book step is played when the dump has one;
--fake-keeps puts stand-ins in (three far home ruins, and the step after the fourth fire) to measure it now.

The late content (0.35-0.36): the ninth fire's coals are the shrine-bowl trials (teller, helper's oil, the bowl's
flame kept against its shore's forms and warden, the coal carried off the shore); the fouled vigils are a little
longer and the ninth is fought out with the Voice Below. The far lands' rare places (guard or rite, a named find),
far beasts hunted, far errands, the far gun-books and the parts they teach, the far build rungs at the seventh and
eighth fires, and growth to level 42 with renown and its far rewards (by the far-gear author's hourly estimate). The
near isles' dwellings and their tales, the Lamp-Mother's drowned captain for the Fleet Log, Corra's, Brynja's and
Sabri's tales, and the eighth bowl's Far Shore heart (d["heart_lands"]). Older dumps without these keep the old play.

The fourth road (0.37): Dren's last order on the beacon road after the eighth fire (to the Command Dome on the Thousand
Domes, then Sigrun at Hearthholm), a rare place in each home land (the six stations of the Round; the ruins nearest
each point the way), Hob the Round-Walker's three tales between the third fire and the fourth (he walks on to the
next station with each), renown paced by the first far town's welcome (d["growth"]["far_welcome"]), and the olive
ship's book given to Nell at the cove (the choice is played as the dump gives it).
The open sea toward the Bell-Wound (0.37, d["open_sea"]): sea events to a crewed boat out on that water (by its danger),
the sea's three rare places, and the Grey Ferry with Ronja Greywake's tale, taken on the way to the Bell-Wound.

The late road (0.39, d["heralds"], the tales star1-3, keeper_<land> and lay1): after Corra's tale Lens Camp raises the
Still Star (the lens blank won from a lens works and lens-glass panes, then from the eighth fire ice iron for the lamp's
cage once the Frostmark is known, and its first night held), from the seventh fire the Mouth's three heralds walk the Far
Shores round their bowls and are put down when the road brings the fellowship to their shore, Brynja asks for their
name-plates at Hearthholm (handed in there) and with all three goes south to Gallowmere to hang them, and with all three she stands on the lip at the ninth
(the Lay of the Ninth).

The ninth part (0.40, d["shrines"][i]["trial"], the main step "shores", d["lights"]["houses"][i]["twist"]): the three
bowls are kept three ways (a hold, a carry by day to a Reach town ahead of the dust wall, a chase of the ghost herd on
the cat), each bowl tale ends with a choice of teller or helper, the Lay with where the keepers' names hang, Sigrun sends
the fellowship onto all three Far Shores before the eighth fire, and each lane's lighthouses have their own twist.

The late road's pace (0.41, d["main"] "shores" sea_look): a shore counts for Sigrun once sailed in close under it, and a
heart in the pack passes the step. A normal fellowship lands on some shores (at the teller's town, its herald if it
walks there) and looks at the rest from the deck, and takes the heart home with only what is near the great one's lair:
the shores' long sweeps (towns' tales, hunts, delves, heralds) come with the bowls, after the eighth fire.

Usage: python3 tools/roadbot.py world.json [--pace normal] [--json out.json] [--log out.log] [--fake-keeps]
"""
import argparse
import json
import math
import random

# ------------------------------------------------------------------ how a fellowship goes (minutes, metres)
FOOT = 3.6          # m/s on foot over a whole leg: running between walks, looking, the odd fight (run is 5.8)
CAT_MULT = 1.8      # the cat, from the game (times walking pace, 3.4): with stops, a little under that
CAT_EFF = 0.75
BOAT = 12.0 * 0.6   # a sloop under sail (12 m/s), tacking and stopping
DETOUR = 1.25       # a path on land is longer than a straight line
TALK = 2.0          # a talk step: walking up, reading, answering
VIGIL = 90 / 60 + 3  # the vigil (90 s, from the game) and the fight about it
VIGIL_FRONT = 240 / 60 + 4
OIL_BATCH = 22.0    # one beacon oil: lamp oil, 10 salt, 4 ash-bloom gathered near a town, rendered at a bench
BOAT_BUILD = 35.0   # the first sloop: timber, cloth, the shipwright's bench
GREAT_FIGHT = 18.0  # a great one, for a ready fellowship
FAR_GREAT_FIGHT = 28.0
KRAKEN_FIGHT = 25.0
FLEET_SEARCH = 12.0  # once its lane is lit, any crate of Quietglass keeps the log (world/wasteland.gd key_find):
                     # the nearest of its places, its forms, its chest
DEEP_RENDER = 8.0
# The ninth vigil (world/mouth.gd): 150 s of vigil, but the flame holds only when the Voice Below falls (3,600 health,
# a little over a Far Shore great one's 2,900 to 3,400), with fouled waves and three smothers to break; Gallowmere's
# rifles help a little. A far great fight is 28 with its going; this one is fought where it stands.
LIP_VIGIL = 150 / 60 + 22
FOULED_EXTRA = 1.5   # a fouled bowl's vigil (fires six to eight, world/vigils.gd): every third wave the drowned come up
DAY = 40.0           # a whole day and night (DAY_SECONDS)
NIGHT = 15.0         # of which dark
SEVENTH = 18.0       # a seventh night's raid, held at a base
SIGHT = 280.0        # a town, beacon, column or lair is seen this far off: a new goal on the horizon
SIGHT_SMALL = 90.0   # a ruin or wayside

# What a normal fellowship stops for on the way (pace "normal"): [detour reach m, minutes, chance]
SIDE = {
    "town":    [450.0, 14.0, 1.0],   # first visit: talk, trade, a bed, an errand offered
    "errand":  [0.0, 22.0, 0.6],     # takes a town's errand on a first visit, and does it
    "ruin":    [120.0, 4.0, 0.7],    # a ruin with a story
    "delve":   [350.0, 18.0, 0.8],   # a delve: down, its keepers, its chest
    "rare":    [350.0, 7.0, 0.85],     # a far land's rare place (world/rares.gd): its guard or rite, its find
    "lair":    [500.0, GREAT_FIGHT, 0.5],  # a great one near the way
    "wayside": [60.0, 1.5, 0.6],
    "event":   [0.0, 5.0, 0.5],      # a roaming event in reach, joined
    "searare": [450.0, 0.0, 0.85],   # a sea rare place seen from the boat (world/open_sea.gd): its rite or guard, its find
    "ferry":   [600.0, 0.0, 0.9],    # the Grey Ferry seen on the water: Ronja Greywake and her tale
}
EVENT_EVERY = 7.0    # a roaming event starts near the fellowship (300 to 540 s, from the game)
SESSION = 150.0
DIG_IN = 0.6         # of nights a normal fellowship digs in (holds a camp, waits for dawn) rather than pressing on
NIGHT_HOLD = 12.0    # a night dug in: a camp made, the dark held, a little making by the fire
UPKEEP = 18.0        # each evening: waking at the base, sorting loot, making and mending (bible: gather, plan, payoff)
ISLE_VISIT = 30.0    # one of the Grey Sea's four isles: landing, its traces, its lost book

# The sea's own, past the isles (world/deep.gd, world/lights.gd, world/boat.gd). The dump carries the game's own
# numbers (d["fleet"], d["lights"]); these are the fallbacks and how a fellowship takes them.
# The Drowned Fleet: on a quiet night (from the second), each TICK s a crewed boat is far out (open water FAR_OUT m
# all round, not on a lit lane), a grey ship comes at CHANCE, once a night. Each of its SHIPS named ships, the first
# not yet found sailing first, gives up its keepsake (a named find, a title card) the first time its hold is opened.
FLEET_CHANCE = 0.08
FLEET_TICK = 10.0
FLEET_FAR_OUT = 160.0
FLEET_FROM_NIGHT = 2
FLEET_SHIPS = 6
FLEET_BOARD = 0.8     # of grey ships met, the share a normal fellowship climbs aboard (a rope over the side, 70-95 m off)
FLEET_BOARD_MIN = 6.0  # sail up, climb, the watch that stands up (five of vigil, saltbone and warden, scaled for four), the hold
# The Lighthouse chain: two lights on the lane to each far place. Each wants 3 lamp oil (a trader's) and its rock
# held 40 s against two waves (3 then 4 drowned and kelp drowners, scaled for four, and a weed eel each). Both lit:
# a sea lane, where the deep does not come. The Fleet Log's lane (Quietglass) must be lit; the rest are the
# fellowship's choice on the way to a far land for a key.
LIGHT_HOUSE = 5.0     # up onto the rock, the oil, the hold and its two waves
LANE_TAKEN = 0.5      # of the other far lands' lanes, the share a normal fellowship lights on its way there
LANE_SAFE = 260.0
KELP_SLOW = 0.45      # a boat in the Kelp Forest (KELP_R 170 m) goes this fast
# The longboat: the sixth fire brings its book (world/wasteland.gd VERB_BOOKS). 50 wood, 12 heartwood, 14 cloth,
# 10 scrap, 2 salt crystal at a bench: 88 units to the sloop's 52 (BOAT_BUILD), less a third for a pack already
# stocked by then. For four the sloop's four seats are enough: it is the sturdier boat (640 to 420) for the far sea.
LONGBOAT_BUILD = 40.0
LONGBOAT_TAKEN = 0.5
LONGBOAT = 10.5 * 0.6  # it sails a little slower than the sloop (10.5 to 12 m/s)

# The shrine-bowl trials (world/bowls.gd, world/quests.gd bowl_<land>): the ninth fire's three coals. Once eight fires
# burn, a teller in one of the shore's towns tells of the bowl; a helper in the other gives its oil; the bowl's
# flame is kept 105 s against the shore's forms in waves (every 8 s while there is room), and at 30 s left its
# warden comes (a named champion, 1.5x a champion's doubled health); it holds when the warden is down. The coal is
# trailed at night by the shore's forms (every 16 s) until it is off the shore; the teller pays for the telling.
BOWL_TRIAL = 105 / 60 + 3.0 + 5.0   # the vigil, setting about the bowl and clearing round it, the warden
COAL_PURSUIT = 4.0   # carrying a coal off its shore after dark: the forms that come at its bearer
# The near isles' own (world/isle_folk.gd, world/quests.gd croft1/cove1/cove2/stilts1): a dwelling on Hrafnsey,
# Kalaja and the Sunk Fen, found on landing there, each with a tale that asks something besides a fetch.
HAMLET = 8.0         # come to a dwelling: talk, trade, the map marks, a tale offered
ESCORT = 3.0         # Ketil kept close in the boat, set down at the old pier, waved off (The Mainland)
WRECK_HOLD = 15.0    # a night held at a wreck till dawn: her drowned crew in waves every 14 s (The Wages of the Drowned)
WAIT_DARK = 8.0      # waiting for dark at a night task: most of the wait goes on other things nearby
MOSSBACK = 12.0      # Old Mossback, from a boat over the fen's deep channel
WRECK_SEARCH = 6.0
CAPTAIN_FIGHT = 12.0  # the Lamp-Mother's drowned captain and his crew (drowned, kelp drowners), his chest: the Fleet Log
NIGHT_WATCH = 8.0    # a town kept by night against the forms: kill 10 within sight (The Mirror-Fire by Night)
# The open sea toward the Bell-Wound (0.37, world/open_sea.gd, d["open_sea"]): sea events to a crewed boat out on that
# water (every 20 to 30 min of it, from the fifth fire; rolled by danger, a ghost-light only by night), three sea rare
# places (the bell-buoy rung by night, the Ebb Chapel at low water with a lamp oil, the eyrie's keepers beaten) and the
# Grey Ferry, where Ronja Greywake's tale goes to the buoy and the chapel and pays in a vane (boats a tenth faster)
# and a chart of the rare places. [minutes, share a normal fellowship takes it up]
SEA4_EVENTS = {"ghostlight": [5.0, 0.8], "whales": [4.0, 0.7], "sinking": [7.0, 0.85], "flotsam": [6.0, 0.85]}
SEA4_EVERY = (20.0, 30.0)
SEA4_FAR_EDGE = 3500.0
SEA4_BY_TIER = {3: {"whales": 3, "sinking": 3, "flotsam": 2}, 4: {"ghostlight": 3, "whales": 1, "sinking": 2, "flotsam": 3}}
SEA4_RARE = {"rite": 3.0, "guard": 7.0}
SEA4_TIDE_WAIT = 6.0  # the Ebb Chapel is up 3.5 h of each 12 (about 6 min of every 20): the wait, on average, for low water
SEA4_FERRY = 6.0      # come alongside the Grey Ferry: talk, trade, a tale offered
SEA4_CHAPEL = 8.0     # Ansel's drowned crew at the benches (three at a time, every 45 s while there), the chest
SEA4_TALE_TAKEN = 0.85
# The late road (0.39, world/still_star.gd, world/heralds.gd). The Still Star: three tales at Lens Camp (from the sixth
# fire the lens blank from a lens works and lens-glass panes; from the eighth ice iron for the lamp's cage and its first
# night held against the drowned). The far stuff they want is had where its land's goods are (far errands, chests,
# smiths) once one has set foot in that land: STAR_GOODS for each. The heralds: one on each Far Shore from the seventh
# fire, at one of the shore's places round its shrine-bowl under a white light (moving on every second dawn); a named
# elite and two of the shore's forms.
STAR_GOODS = 10.0
STAR_LANDS = {"ice_iron": "frost", "dome_steel": "domes", "lens_glass": "quiet", "sunglass": "sun", "steppe_horn": "steppe"}
HERALD_FIGHT = 12.0
HERALD_TAKEN = 0.85   # of heralds whose light is seen while on its shore, the share hunted then (all, once Brynja asks)
KEEPER_TAKEN = 0.85   # Brynja's three tales of the keepers' names, taken up at Hearthholm from the seventh fire
KEEPER_TALES = ("keeper_frost", "keeper_sun", "keeper_steppe")
LATE7_OWN = KEEPER_TALES + ("lay1",)   # played by their own code, not by tale()
# The late road's ninth part (0.40, world/trials.gd, world/quests.gd "shores", world/lights.gd TWISTS). The three
# bowls are kept three ways (d["shrines"][i]["trial"]): the Frost Bowl's hold (Hrimkell breathes on it: stand in the
# light), the Sun Bowl's carry by day to a Reach town ahead of the dust wall (WALL_SPEED 3 m/s after a 20 s start, the
# Glass Abbess in the road), and the Horn Bowl's chase of the ghost herd on the cat (it runs 8 m/s round the bowl), then
# Tarkhan. Each bowl tale ends with a choice: the teller (a storied fitting and the shore's stuff) or the helper (the
# bowl fed for good: no oil to keep it again). After Sigrun's word at seven fires the road sends the fellowship to set
# foot on all three shores (the "shores" step) before the eighth. Each lane's two lighthouses have their own twist.
CARRY_FIGHT = 4.0     # the Sun Bowl's carry: the Abbess in the road and the forms at the coal, on top of the walk
CARRY_RESET = 0.25    # of carries, the share caught by the wall and begun again (a second oil, by day)
CHASE_CAT = 5.0       # the Horn Bowl's chase on the cat: round the Spine after the lead mare, the horn's turns
CHASE_FOOT = 14.0     # without a cat: waiting on the horn's turns to close on the herd, more than once
TARKHAN = 4.0         # Old Tarkhan stood up out of the broken herd, his horn calling the grass
HELPER_TAKEN = 0.45   # of bowl tales, the share whose fellowship tells the helper (the bowl fed) over the teller
SHORE_LOOK = 3.0      # set foot on a Far Shore for Sigrun: up the strand to its teller's town, the white light seen
# (0.41) A shore also counts for Sigrun once sailed in close under it (world/quests.gd SHORE_SEA of its round, at sea)
SHORE_LAND = 0.35     # of the shores not yet known, the share a normal fellowship lands on for Sigrun (at its teller's town)
SHORE_SEA = 1.3       # ... the rest it sails in under, this many of the shore's rounds out from its middle
SHORE_SAIL = 1.5      # ... along under it, the white light found from the deck
# Each lane's lighthouse twist (world/lights.gd TWISTS, d["lights"]["houses"][i]["twist"]): minutes on top of LIGHT_HOUSE
# (the hold itself is in it), and what is noted. fog: the wick trimmed in the fog; wreck: the barge stripped for its
# lamp-glass first; lens: the second lamp set with lens glass by day (a shorter hold); eels: a run of weed eels by day;
# horses: the grey horses up out of the swell.
TWIST_EXTRA = {"fog": 1.0, "wreck": 2.5, "lens": -0.5, "eels": 0.5, "horses": 1.5}
TWIST_SAY = {"fog": "trimmed in the fog", "wreck": "its glass stripped from a wrecked barge", "lens": "set with lens glass",
             "eels": "held against the eels", "horses": "held against the grey horses"}
# The far lands' rare places (world/rares.gd): one of a kind, a scene and a named find; a guard that rises (three of the
# land's forms) with the find in the chest, or a rite (lay an arm-ring or a rag, light a lamp, turn the mirror by day).
RARE_GUARD = 7.0
RARE_RITE = 3.0
ARM_RING_SEARCH = 5.0  # the Law-Rock wants a silver arm-ring: from the Frostmark's chests, if none found yet
# The far beasts (WBeast.FAR_FAUNA): two prey and a hunter on each Far Shore; their pelts sell well and the pelt
# bed wants one. A normal fellowship hunts the land's hunter once, for its pelt.
FAR_HUNT = 8.0
FAR_HUNT_TAKEN = 0.7
# Far errands: the far towns ask their land's own goods and pay 2.5x, with the land's stuff and now and then a rare
# fitting. Gathering the goods takes longer than a waste errand (22).
FAR_ERRAND = 28.0
FAR_ERRAND_TAKEN = 0.7
# Far gear (world/warms.gd, world/items.gd book_fit_<land>): each far land's gun-book (sold by its towns' smiths and
# traders, or in its chests) teaches two far parts, made at a bench from the land's own stuff (3 or 4 of it).
FAR_BOOK = 0.7        # of first visits to a far land's town, the share where the book is bought (else its first delve)
FAR_PART = 12.0       # gather the land's stuff, make and fit the part
FAR_PARTS = {"frost": ["Whale-bone Stock", "Ice-iron Barrel"], "sun": ["Sunglass Scope", "Sun-bronze Receiver"],
             "steppe": ["Horn Grip", "Rider's Stock"], "quiet": ["Lens-glass Sight", "Hushed Barrel"],
             "domes": ["Dome-steel Receiver", "Dome-steel Rounds"]}
# Far build rungs (world/build_tiers.gd): Far Lights at the seventh fire (lens lamp, dome-steel barricade, Dome Steel
# walls: lens glass and dome steel), Long-Hearth at the eighth (long-hearth, pelt bed, Ice Iron walls: ice iron,
# steppe horn, a pelt). Built at the base at the start of an evening once the stuff's lands are known.
RUNGS = [(7, "Far Lights", ("quiet", "domes")), (8, "Long-Hearth", ("frost", "steppe"))]
RUNG_BUILD = 25.0
DOMES_TRIP = 0.5      # after the seventh fire, before the road leads to the Domes for Dren's last order (after the
                      # eighth): the share of fellowships that go for dome steel (the Far Lights rung) early anyway
LAST_ORDER = "rare_last_order"   # the main step's find (world/quests.gd), in the Command Dome's order-safe (a rare place)
# The home lands' rare places (world/rares.gd, "home"): the Round's six stations, danger 1 to 3. The ruins nearest each
# tell its way, so one is gone to from further off than a far one seen by chance.
HOME_RARE_REACH = 650.0
# Hob the Round-Walker (world/wayfarer.gd, world/quests.gd round1-3): by the first station (the ash's) from the start;
# his tales are told from the third fire, one going out to the next land's station each; he walks on with each told.
# A normal fellowship takes the first after the third fire, the second before the fourth, the third after it; since
# 0.38 the second waits for five fires (its "fires" in the dump), and both are taken after the Grey Sea's isles.
HOB_TALES = ("round1", "round2", "round3")
HOB_NIGHT = 15.0      # the White Choir held through a night (8 of the salt's forms after dark), as at a wreck
# Growth (world/skills.gd): experience as the far-gear author estimates it, about 2,000 an hour (level 30 near hour 63)
# and 2,600 in the far lands, where some of it fills renown as well (d["growth"]["far_renown"], 0.72 since 0.37; 9,000 a step), and the first far town gives two steps at once; past the cap all of it does.
# The late levels (31 to 42, each a point toward the late skills) and the far renown rewards (2/4/6/8) are milestones.
XP_HOME = 1750.0
XP_FAR = 2600.0
FAR_KEYS = ("quiet", "domes", "frost", "sun", "steppe")
FAR_PLACE = 0.5      # of a far land's own places a normal fellowship takes in while there for a key
FAR_NEAR = 700.0     # ... of those near the way: within this of where the road brought it (its towns, all of them);
FAR_GLANCE = 350.0   # (0.41) ... with the eighth fire's heart in the pack: only what is this near the great one's lair
                     # the far side of a far land waits for another trip, or for the keeping
HOME_LANDS = ("ash", "salt", "dunes", "forest", "basalt", "marsh")
# The far lands' own tales (world/quests.gd STORIES, 0.33): [title, teller, kind of place, who it is brought to,
# minutes there (a delve's keepers, a nest)], the second told once the first is done
FAR_TALES = {
    "frost": [["The Law-Staff", "sigrun", "raventree", "sigrun", 4.0], ["The Oath-Ring", "eydis", "barrow", "sigrun", 15.0]],
    "quiet": [["Stored Light", "wenna", "archive", "wenna", 15.0], ["The Teacher's Loupe", "teodor", "sleepers", "teodor", 8.0]],
    "domes": [["Dren's Pay Roll", "brann", "bunker", "brann", 15.0], ["The Gun-Layer's Book", "mira", "trench", "mira", 4.0]],
    "sun": [["Twelve Bells", "asha", "bonearch", "asha", 4.0], ["The Singing Cistern", "tobiah", "cistern", "marah", 15.0]],
    "steppe": [["Kestrel's Father", "kestrel", "lonetree", "kestrel", 4.0], ["The Stolen Bell", "doran", "kurgan", "doran", 15.0]],
}
LAND_STEPS = [(0.25, "a quarter known"), (0.5, "half known"), (0.75, "three quarters known")]   # (world/wasteland.gd)
# The home towns' tales whose places are in the waste (world/quests.gd STORIES): [title, town, place, minutes there]
HOME_TALES = [["The Gully Wagon", "cinderwick", "tobin_wagon", 5.0], ["The Salt-Pan Caravans", "cinderwick", "salt_caravans", 10.0],
              ["Piet's Jar", "kiln", "piet_camp", 10.0], ["The Inward Seal", "mourners", "sealed_vault", 15.0],
              ["The Archive Tower", "hesk", "order_tower", 5.0]]
TALE_TAKEN = 0.8     # of a far land's tales a normal fellowship takes up while there
# Road-first (0.38): a home town's tale taken up is done when the way passes near its place (TODO_REACH, like a town
# seen off the road), or right away when its place is by the town (TODO_NOW); what is left is seen to after the sea
# opens (the Grey Sea's stretch), and the rest before the end. A town come to on a detour for something else does not
# send the fellowship rafting: its isle tales wait for the sloop.
TODO_REACH = 450.0
TODO_NOW = 350.0
FAR_DELVES = {"frost": "barrow", "quiet": "archive", "domes": "bunker", "steppe": "kurgan", "sun": "cistern"}      # an evening: two and a half hours

# The near isles' tales (world/quests.gd STORIES): home towns' people send the fellowship across the sea to the
# four near isles. None waits for the fifth fire; a raft (world/items.gd: 16 wood, 4 cloth, at a bench, no book)
# crosses before the sloop's book comes. [title, teller, town, "wreck" (a crate on the isle's shore) or "isle"
# (its ruin, inland), isle, minutes there, the tale it opens after]. Minutes: a crate searched on a shore with a
# few shore forms about it ~6; "kill n" (8 to 10 of the isle's forms, about a minute each for a group) then a
# crate in the ruin ~14 to 15; the lens is a crate in the keep, no kill step, but in the keep's own forms ~8.
ISLE_TALES = [["The Last Crossing", "ash_lena", "gallowmere", "wreck", "hrafn", 6.0, ""],
              ["The Bell on the Fen", "ash_lena", "gallowmere", "isle", "fen", 14.0, "The Last Crossing"],
              ["What the Ferryman Saw", "ash_lena", "gallowmere", "isle", "cog", 15.0, "The Bell on the Fen"],
              ["Salt for Olives", "orla", "hesk", "wreck", "kala", 6.0, ""],
              ["The Garrison of the Old Keep", "orla", "hesk", "isle", "kala", 15.0, "Salt for Olives"],
              ["Iron from the Sea", "hal", "kiln", "wreck", "cog", 6.0, ""],
              ["Names on the Stones", "ione", "mourners", "isle", "hrafn", 14.0, "The Inward Seal"],
              ["The Fen Cure", "tamsin", "saltreach", "wreck", "fen", 6.0, ""],
              ["A Lamp Across the Water", "aud", "lastlight", "isle", "kala", 8.0, ""],
              ["The Coal Ship", "gorm", "emberhollow", "wreck", "cog", 6.0, ""]]
RAFT_TALE = 0.5      # of the isle tales offered before the sea opens, the share a normal fellowship rafts over for
                     # (the rest wait for the sloop, and are done when the Grey Sea takes it to that isle)
RAFT_GEAR = 4        # the near isles lie ~3 km out: danger 4 (world/wasteland.gd tier_at, ring 1 + d/600 clamped to 4);
                     # a normal fellowship rafts over only once its plate is made for that
RAFT_BUILD = 10.0    # two rafts for four (a raft seats two): 32 wood, 8 cloth, at a bench
RAFT = 4.2 * 0.85    # m/s: the raft is paddled (world/boat.gd row 4.2), a little lost to steering and waves
ISLE_KNOWN = 10.0    # an isle already landed on by raft: its shore and traces known, the Grey Sea visit is shorter

# The base and its settlers (world/settlers.gd). A base is snug at comfort 4 (world/wasteland.gd comfort: a lit
# fire, a bedroll, a roof, three walls, a light); with a bed spare beyond the pilgrim's own it draws a wanderer at
# dawn, CHANCE 0.5, up to MAX_AT 3 a fire, each teaching its trade's book. The bot already spends UPKEEP each
# evening "at the base" and SEVENTH holding it; what it did not spend is making it.
BASE_BUILD = 20.0    # the first base, at the first nightfall after the first fire (the bible's first hour): fire, four bedrolls, three walls, a roof, a lamp;
                     # wood and stone gathered about it (the guide's campfire comes first, the rest by the first nights)
SETTLER_CHANCE = 0.5
SETTLERS_MAX = 3
SETTLER_JOBS = [["woodcutter", "book_rigging"], ["salt-digger", "book_salter"], ["scavenger", "book_gunwright"],
                ["hunter", "book_herbal"], ["fire-keeper", "book_lamp"]]

# Safe roads (world/wasteland.gd safety): each town's roads start at 40, slip 3 a day; under 25 a visited town's
# plea shows in What Now ("Slay what prowls near it, and break the camps about it"). A band is +5, a camp +15.
SAFETY_START = 40
SAFETY_DECAY = 3
SAFETY_PLEA = 25
SAFETY_REACH = 500.0  # paces from a town's heart that count as its roads
BEACON_HOLD = 700.0   # a town this near a lit beacon: its roads slip only HELD_DECAY a day (world/wasteland.gd BEACON_HOLD)
HELD_DECAY = 1
# Since 0.38 (d["safety"]["plea_week"]) a plea is sent, not just shown: one open in a land at a time, none within a week
# of the land's last, none from a town a lit beacon keeps (it does not go dangerous by days alone, "held_floor"); each
# is a small tale with a gift. A normal fellowship answers more of them (PLEA_TAKEN_SENT).
PLEA_TAKEN_SENT = 0.4
PLEA_BAND = 8.0       # (0.38) the plea's trouble, out on its roads (d["safety"]["plea_out"]): its band (4-6 and an elite) put down
PLEA_TAKEN = 0.25     # of the pleas met on the way (over that town's roads, once a day a town), the share answered:
                      # What Now shows only the nearest plea, and only when no task taken up is nearer
PLEA_CLEAR = 12.0     # break the raid camp near it (+15) and the prowlers about (about 10 kills): +25, uneasy again
PLEA_GAIN = 25
EVENT_SAFETY = 5      # a roaming event met on a town's roads is a band broken there

# The Order keeps (0.3x, being added): between the fourth fire and Ione's talk the road asks three day-books, one
# from an Order keep in each of the salt, the marsh and the basalt. A keep is a delve with its keepers and its
# chest, in hard country: a little longer than a waste delve (SIDE delve 18) and nearer a far great fight (28).
KEEP_DELVE = 22.0
# (early9) each keep gives up its book its own way (d["main"] books step, keeps[].way; world/quests.gd keep_tick):
# "delve" the Salt Keep's last keeper and his cellar's dead (a plated champion and 3, in danger 3-4) put down, then the
# chest; "riddle" the Marsh Keep's riddle answered at Ione's (the fellowship is with her when the step begins), then
# its chest searched in the keep's own forms; "hold" the Basalt Keep's fire kept one night: dark first, then 8 forms
# put down near it, at most 4 at once.
KEEPER_FIGHT = 6.0
RIDDLE_TALK = 3.0
KEEP_SEARCH = 8.0
KEEP_HOLD = 10.0
# (early9) Old Hal's measure (world/quests.gd smith1, smith2, d["early9"]): from the first fire, each piece of iron
# made (scrap plate, the first ward, salt-crust plate) is shown to Hal at the Kiln, when the way passes within
# SMITH_NEAR of it; the camp on the way to a second fire in hard ground (way2) is broken before that fire.
SMITH_NEAR = 1500.0
CAMP_FIGHT = 4.0      # 8 forms at a ruin of danger 2 or less, a minute each for a group, and the walk about it
# Festivals (world/festivals.gd): on the first day of each season after the first (days 6, 11, 16, ...) one known
# town with Safe roads keeps the season's festival, dawn to dusk; never the same town twice running.
FEST_KINDS = ["Naming Day", "The Long Day games", "Lantern Night", "The Hearth Feast"]   # Thaw, High Ember, Ashfall, Salt Frost
FEST_SAFE = 60        # Safe roads (festival_rules.safe_at)
FEST_NEAR = 1200.0    # a fellowship goes if the town is this near when the day before is told
FEST_TAKEN = 0.7      # and then, most often
FEST_STAY = 6.0       # talk to the giver, the activity (2-3 min, festival_rules.minutes), the fire, the crowd
# Waystones (world/wasteland.gd waystone_why, items "portal"): from the fourth fire, two stones of one name lead to
# each other if one stands in a lit beacon's ground or a town, both on the same land. People pass; beacon oil, deep oil,
# the fleet log, far stuff, hearts and coals go by road (WAY_CARGO), and the cat stays (whistled after).
WAY_HUB_BUILD = 10.0  # the first stones at home: 12 stone, 6 scrap, 2 oil each, gathered and set at Cinderwick
WAY_PAIR = 4.0        # a stone set at a town or lit beacon on the way, its twin named at home
WAY_STEP = 0.5        # stepping through (a door's line), twice by the home hub, and whistling the cat
WAY_WALK = 60.0       # a stone this near a spot is walked to on foot
# Wanted (world/wanted.gd): each town puts a price on a named champion of its land, one notice at a time, 4 in all,
# a day between a price paid and the next. Home towns from the 2nd fire; the far reaches and Far Shore towns once reached.
WANTED_NEAR = 120.0   # a town's notice is read when the fellowship comes this near its heart (the talk screen)
WANTED_TAKEN = 0.4    # of open notices read on the way, the share a normal fellowship takes up then and there
WANTED_FIGHT = 8.0    # a champion with 1.5x health and 2-4 escorts, for a ready fellowship (a great one is 18)
WANTED_SPOT = (300.0, 900.0)  # later notices: a spot this far from the town (older dumps carry each town's first only)
WANTED_WALK = 6.0     # a walking one (0.41): not at the first of its two ruins on the day, so on to the other
# Ruin happenings (world/ruin_events.gd): when a ruin's guard rises, now and then a squatter, a wired cache or a nest
RUIN_EVENT_MIN = {"squatter": 1.5, "cache": 1.0, "nest": 3.0}

# The ending (world/quests.gd "ferryway", world/hall.gd, world/wasteland.gd _rq_ending): when the road is done Lena
# at Gallowmere offers the Ferryman's Way. Talk; walk to the Lake Stair (24 m from the ninth beacon toward
# Gallowmere); go down; cross with Lena; "kill" 12 in the hall; the page, and the vote.
STAIR_FROM_B9 = 24.0
HALL_DOWN = 1.5      # the stair is a door (a teleport and its 4.5 s line), 4 m to Lena's boat, the crossing (a
                     # teleport and its 4 s line), 18 m from her landing to the hall's middle: under a minute of
                     # going, and a first group stops to look about a place this strange
HALL_FIGHT = 8.0     # twelve forms (n 12) from hollow, vigil, deacon, saltbone, hollow, warden (55/70/110/40/55/260
                     # hp: ~100 each, ~1200 in all before the group's scaling), sent two every 4 s and at most four
                     # at once (hall.gd host_tick), voices every 14 to 22 s: a tier-4 group kills one in ~30 to 40 s
PAGE_VOTE = 4.0      # 18 m to the page, the Tenth Page's panel (two short lines and two to four choices), the
                     # vote (the hall waits up to END_WAIT 60 s for the rest), and the ending's card read

# Danger and gear (world/wasteland.gd tier_at; world/warms.gd). A spot's danger: 1 within GENTLE of the start,
# else 1 per RING metres out, +1 in the hard lands, 1 to 4 (the Far Shores 5). A fellowship meets danger N in
# plate of tier N: bone mail (1), scrap plate (2: red iron from the dunes), salt-crust plate (3: salt crystal
# from the flats), obsidian plate (4: obsidian from the heights). The stuff for four sets is gathered in its
# land and made at a bench: minutes below are an estimate (roughly 12/24/32 of the stuff at about one in three
# nodes, with the rest of each recipe). A land's hardship wants its ward first (minutes to gather and make it).
GENTLE = 500.0
RING = 600.0
HARD_LANDS = ("salt", "marsh", "basalt")
GEAR = {2: ("dunes", 30.0), 3: ("salt", 45.0), 4: ("basalt", 60.0)}
WARD = {"dunes": 8.0, "forest": 8.0, "salt": 12.0, "marsh": 12.0, "basalt": 15.0, "frost": 10.0, "sun": 10.0, "steppe": 10.0}
FAR_TIER5 = ("frost", "sun", "steppe")

# The bible's 100-hour arc: [hours by which, what]
# The bible's arc (updated 2026-12-06 to the bot's normal pace with side work; Steve kept the long road)
# (moved 2026-12-30 to the normal pace measured then, at Stefan's choice in the systems review, G3)
ARC = [(1, "beacon 1"), (13, "beacons 2 and 3"), (35, "beacons 4 and 5, the sea opens"),
       (68, "beacon 6"), (79, "beacon 7"), (99, "beacon 8"), (143, "the ninth"), (146, "an ending")]
ARC_BEACON = {1: 1, 2: 13, 3: 13, 4: 35, 5: 35, 6: 68, 7: 79, 8: 99, 9: 143}


def e9_why(why):
    """The tale a leg's reason names (a tale's legs go by its title)."""
    return why if isinstance(why, str) else ""


def dist(a, b):
    return math.hypot(a[0] - b[0], a[1] - b[1])


class World:
    def __init__(self, d):
        self.d = d
        g = d["grid"]
        self.cell, self.ext, self.rows = g["cell"], g["ext"], g["rows"]
        self.half = 2048.0
        self.isles = d["isles"]

    def on_land(self, p):
        x, z = p
        if abs(x) < self.half - 30 and abs(z) < self.half - 30:
            xi = int((x + self.ext) / self.cell)
            zi = int((z + self.ext) / self.cell)
            if 0 <= zi < len(self.rows) and 0 <= xi < len(self.rows[zi]):
                return self.rows[zi][xi] != "~"
            return False
        return self.isle_at(p) != ""

    def far_out(self, p, r):
        """Open water r m all round (world/sea.gd open_water, sampled on the dump's 64 m grid)."""
        if self.on_land(p):
            return False
        for f in (0.5, 1.0):
            for k in range(8):
                a = k * math.pi / 4
                if self.on_land([p[0] + math.cos(a) * r * f, p[1] + math.sin(a) * r * f]):
                    return False
        return True

    def isle_at(self, p):
        for il in self.isles:
            if dist(p, il["c"]) < il["r"] * 1.05:
                return il["key"]
        return ""

    def land_of(self, p):
        il = self.isle_at(p)
        if il:
            return il
        if abs(p[0]) < self.half and abs(p[1]) < self.half:
            return "waste"
        return "sea"


class Bot:
    def __init__(self, w, pace, seed=1):
        self.w, self.d, self.pace = w, w.d, pace
        self.rng = random.Random(seed)
        self.t = 0.0
        self.pos = list(self.d["start"])
        self.cat = False
        self.boat = False
        self.sea_open = False
        self.lit = []
        self.items = {}
        self.log = []          # [t, kind, text, milestone]
        self.seen = set()
        self.done = set()
        self.towns_visited = set()
        self.great = set()
        self.gear = 1            # the danger the fellowship's plate is made for
        self.wards = set()
        self.gear_min = 0.0
        self.lands = set()
        self.next_event = EVENT_EVERY
        self.days_seen = 0
        self.sessions_seen = 0
        self.travel_min = 0.0
        self.ruin_by = {r["id"]: r for r in self.d["ruins"]}
        self.found = set()
        self.trophies = []       # home great ones' trophies in the pack (lands)
        self.tokens = set()      # lands whose trophy a warded bowl has had
        self.dry = 0.0           # minutes on the way since anything new was seen or begun
        self.driest = [0.0, 0.0, ""]
        self.dry_runs = []
        self.dry_where = ""
        self.far_done = set()
        self.surveyed = set()
        self.side_min = 0.0
        self.raft = False
        self.landed = set()      # isles landed on (by raft or boat)
        self.seen_shores = set()  # (0.41) Far Shores looked on from the deck for Sigrun
        self.tales_done = set()
        self.isle_left = []      # isle tales offered before the sea opened and left for the sloop
        self.base = False
        self.stones = []
        self.fest_todo = []
        self.fest_last = ""
        self.fest_hosted = {}
        self.fests = 0
        self.hunting_way = False         # waystones paired with the home hub at Cinderwick
        self.way_used = 0
        self.settlers = 0
        self.safety = {}         # visited town -> [safety, day it was last set]
        self.below = False       # down the Lake Stair: the night does not come there
        self.ending_at = None
        self.plea_seen = set()
        self.pleas = {}          # town -> day its plea was sent (0.38)
        self.plea_day = {}       # land -> day of its last plea
        self.hunting = False
        self.depth = 0           # how deep in side things (a side thing met on the way to a side thing is 2)
        self.later = []          # towns come to deep in a side thing: their tales, taken up once back on the way
        self.sweeping = False
        self.todo = []           # home tales taken up, road-first: [title, town, spot, minutes there, told] (world/quests.gd)
        self.wanted_read = set()
        self.wanted_todo = []
        self.wanted_n = {}
        self.wanted_done = 0    # [minutes when the road was done, minutes at the page]
        self.wanted_ways = {}   # way -> notices hunted
        self.ruin_events = {}   # "kind:land" -> happenings met at ruins
        self.sea_rng = random.Random(seed * 7919 + 17)   # the sea's own chances, so the rest of the road keeps its draws
        self.fleet_night = -1     # the night a grey ship last came
        self.fleet_found = 0      # the Drowned Fleet's keepsakes found
        self.houses_lit = set()   # lighthouses lit (names)
        self.lanes_lit = set()    # far places whose lane burns
        self.lane_asked = set()   # far places whose lane the fellowship has chosen to light or not
        self.longboat = False
        self.kelp_seen = False
        g = self.d.get("growth", {})
        self.max_level = int(g.get("max_level", 50))
        self.late_level = int(g.get("late_level", 31))
        self.renown_step = float(g.get("renown_step", 9000))
        self.far_renown = float(g.get("far_renown", 0.5))
        self.renown_rewards = sorted(((int(v["at"]), v["name"]) for v in g.get("rewards", {}).values()), key=lambda x: x[0]) or \
            [(2, "A far name"), (4, "Friend of the far towns"), (6, "Hearth-right"), (8, "The Far-Walker's Mantle")]
        self.xp = 0.0
        self.level = 1
        self.level_at = {}       # level -> hour reached
        self.renown_xp = 0.0
        self.renown = 0
        self.renown_at = {}      # renown -> hour reached
        self.books = set()       # far lands whose gun-book is read
        self.parts = []          # far parts made
        self.rungs = set()       # far build rungs built
        self.hamlets = set()     # the near isles' dwellings come to
        self.hunts = set()       # far lands whose hunter has been hunted
        self.rares = set()       # rare places taken (their finds)
        self.trials = []         # [land, hour] of the shrine-bowl trials kept
        self.far_errands = 0
        self.hob_stop = 0        # how many of Hob's tales are told (he stands by that station)
        self.welcomed = False    # the first far town's welcome (two steps of renown) had
        self.sea4_rng = random.Random(seed * 104729 + 41)   # the open sea's own chances (keeps the fleet's draws as they were)
        self.sea4_t = 0.0          # minutes out on the open sea's stretch since the last sea event (world/open_sea.gd)
        self.sea4_next = None
        self.sea4_won = {}         # sea event kind -> times won
        self.sea4_rares = set()    # sea rare places done
        self.sea4_ferry = False
        self.sea4_vane = False
        self.heralds_down = []     # heralds put down (ids), in order
        self.plates = set()        # their name-plates still in the pack
        self.keepers_taken = None  # Brynja's tales of the keepers' names: None not yet asked, else taken or not
        self.lay = False           # the Lay of the Ninth told: Brynja on the lip
        self.night_themes = {}     # named nights met, by name (log_night)

    # -------------------------------------------------------------- the record
    def note(self, kind, text, milestone=False, goal=True):
        if goal or kind in ("sight", "ruin"):
            if self.dry > 10.0:
                self.dry_runs.append([round(self.dry, 1), round(self.t / 60, 1), self.dry_where])
            self.dry = 0.0   # something new: the road is not empty here
        self.log.append({"t": round(self.t, 1), "kind": kind, "text": text, "milestone": milestone, "goal": goal})

    def night_theme(self, n):
        """The named night n, where the bot is (world/wasteland.gd night_theme_for, from the dump's "nights"):
        a Far Shore's own on that shore, the home lands' own in the waste, the four old ones anywhere. "" if plain."""
        nt = self.d.get("nights") or {}
        by = nt.get("by_land") or {}
        land = self.w.land_of(self.pos)
        row = by.get("home" if land == "waste" else land) or by.get("sea") or []
        return row[n - 1] if 0 < n <= len(row) else ""

    def log_night(self, n):
        """Logs each named night (not a goal), and counts them by name for the summary."""
        k = self.night_theme(n)
        if not k:
            return
        name = (self.d.get("nights") or {}).get("names", {}).get(k, k)
        self.night_themes[name] = self.night_themes.get(name, 0) + 1
        self.note("theme", "Night %d: %s (%s)" % (n, name, self.w.land_of(self.pos)), goal=False)

    def spend(self, mins, side=False):
        before = self.t
        self.t += mins
        if side:
            self.side_min += mins
        # Days pass: each seventh night is a raid held at a base; on other nights a fellowship often digs in
        while int(self.t // DAY) > self.days_seen:
            self.days_seen += 1
            if self.below:
                continue   # the night does not come down the Lake Stair (world/wasteland.gd)
            if self.pace != "rush" and not self.base and self.lit:
                # The first nightfall after the first fire: the camp becomes a base the settlers and the seventh nights ask for
                self.base = True
                self.t += BASE_BUILD
                self.side_min += BASE_BUILD
                self.note("base", "Made a base: a fire, beds, walls, a roof, a lamp", milestone=True)
            elif self.base and self.settlers < SETTLERS_MAX and self.rng.random() < SETTLER_CHANCE:
                job, book = SETTLER_JOBS[self.rng.randrange(len(SETTLER_JOBS))]
                self.settlers += 1
                self.note("settler", "A wanderer settled at the fire: a %s (teaches %s)" % (job, book), milestone=True)
            self.festival_eve()
            self.pleas_dawn()
            self.log_night(self.days_seen)
            if self.days_seen % 7 == 0:
                self.t += SEVENTH
                self.note("night", "The seventh night (day %d) held" % self.days_seen, milestone=self.days_seen == 7)
            elif self.pace != "rush" and self.rng.random() < DIG_IN:
                self.t += NIGHT_HOLD
                self.note("night", "Dug in for the night", goal=False)
        # Each evening begins at the base: sorting, making, mending
        while self.pace != "rush" and int(self.t // SESSION) > self.sessions_seen:
            self.sessions_seen += 1
            self.t += UPKEEP
            self.build_rungs()
        self.grow(self.t - before)
        return before

    # -------------------------------------------------------------- growth (world/skills.gd)
    def grow(self, mins):
        """Experience for minutes played (nights, upkeep and all, as the author's hourly rate counts them).
        Experience as the far-gear author estimates it, by where the fellowship is; the late levels and the far
        renown rewards are milestones (levels to 30 are noted, as before this content they were not counted)."""
        if mins <= 0:
            return
        far = self.w.isle_at(self.pos) in FAR_KEYS
        gain = mins / 60.0 * (XP_FAR if far else XP_HOME)
        ren = gain * self.far_renown if far else 0.0
        if self.level >= self.max_level:
            ren += gain
            gain = 0.0
        self.xp += gain
        while self.level < self.max_level and self.xp >= self.need(self.level):
            self.xp -= self.need(self.level)
            self.level += 1
            self.level_at[self.level] = round(self.t / 60, 1)
            late = self.level >= self.late_level
            self.note("level", "Level %d%s" % (self.level, " (a late skill point)" if late else ""), milestone=late, goal=late)
        self.add_renown(ren)

    def add_renown(self, ren):
        self.renown_xp += ren
        while self.renown_xp >= self.renown_step:
            self.renown_xp -= self.renown_step
            self.renown += 1
            self.renown_at[self.renown] = round(self.t / 60, 1)
            rw = [n for at, n in self.renown_rewards if at == self.renown]
            if rw:
                self.note("renown", "Renown %d: %s" % (self.renown, rw[0]), milestone=True)
            else:
                self.note("renown", "Renown %d: a reward to choose" % self.renown, goal=False)

    def need(self, lv):
        """Experience from this level to the next: the game's own curve when the dump carries it (0.43), else the old one."""
        n = self.d.get("growth", {}).get("need")
        if n and 1 <= lv <= len(n):
            return int(n[lv - 1])
        return round(90.0 * lv ** 1.35)

    def build_rungs(self):
        """The far build rungs, at the base at the start of an evening, once their fire burns and their stuff's lands
        are known."""
        for fire, name, lands in RUNGS:
            if name in self.rungs or len(self.lit) < fire or not all(l in self.lands for l in lands):
                continue
            self.rungs.add(name)
            self.t += RUNG_BUILD
            self.side_min += RUNG_BUILD
            self.note("build", "Built the %s rung at the base" % name, milestone=True)

    # -------------------------------------------------------------- places
    def pois(self):
        d = self.d
        out = []
        for s in d["settlements"]:
            out.append(("town", s["k"], s["name"], s["pos"]))
        for b in d["beacons"]:
            out.append(("beacon", "b%d" % b["i"], b["name"], b["pos"]))
        for r in d["ruins"]:
            delve = r["far"] != "" and FAR_DELVES.get(r["far"]) == r["kind"]
            # An Order keep is the road's own (its day-book step): seen on the way, not stopped at
            kind = "keep" if r["kind"] == "keep" else ("delve" if delve else ("rare" if r.get("rare") else "ruin"))
            out.append((kind, r["id"], r.get("name", r["kind"]), r["pos"]))
        for l in d["lairs"]:
            out.append(("lair", l["id"], l["name"], l["pos"]))
        for i, p in enumerate(d["waysides"]):
            out.append(("wayside", "w%d" % i, "a wayside", p))
        for s in d["shrines"]:
            out.append(("shrine", s["coal"], s["name"], s["pos"]))
        out += self.sea4_pois()
        return out

    def speed(self, a, b):
        sea = not self.w.on_land(b) or not self.w.on_land(a)
        if sea:
            vane = 1.1 if self.boat and getattr(self, "sea4_vane", False) else 1.0   # Ronja's vane (world/open_sea.gd)
            return ((LONGBOAT if self.longboat else BOAT) if self.boat else RAFT) * 60 * vane, True
        if self.cat:
            return 3.4 * CAT_MULT * CAT_EFF * 60, False
        return FOOT * 60, False

    def way_ok(self):
        return len(self.lit) >= 4 and self.pace != "rush" and not self.below

    def place_stone(self, p, name):
        """At a town or a lit beacon in the waste, once the stones wake: a stone, its twin at home."""
        if not self.way_ok() or self.w.land_of(p) == "sea" or self.w.isle_at(p):
            return
        if not self.stones:
            hub = self.town_pos("cinderwick")
            here = list(self.pos)
            self.stones.append(list(hub))
            if dist(here, hub) > WAY_WALK:
                self.go(hub, "home, to raise the waystones")
            self.spend(WAY_HUB_BUILD)
            self.note("way", "Raised the first waystones at Cinderwick", milestone=True)
            if dist(here, hub) > WAY_WALK:
                self.go(here, name)
        if any(dist(p, q) < WAY_WALK * 2 for q in self.stones):
            return
        self.spend(WAY_PAIR)
        self.stones.append(list(p))
        self.note("way", "A waystone set at %s, its twin at home" % name, goal=True)

    def way_route(self, to):
        """A shorter way by the stones: walk to the stone nearest, step through (by home), walk on. None if not."""
        if not self.stones or not self.way_ok() or self.items.get("beacon_oil", 0) > 0 or self.hunting_way:
            return None
        if self.w.isle_at(self.pos) or self.w.isle_at(to) or not self.w.on_land(self.pos) or not self.w.on_land(to):
            return None
        a = min(self.stones, key=lambda q: dist(self.pos, q))
        b = min(self.stones, key=lambda q: dist(to, q))
        if a is b:
            return None
        spd = self.speed(self.pos, to)[0]
        direct = dist(self.pos, to) * DETOUR / spd
        via = (dist(self.pos, a) + dist(b, to)) * DETOUR / spd + WAY_STEP
        return (a, b) if via < direct * 0.7 else None

    def go(self, to, why=""):
        """Travel to a spot, by land and sea, noticing and stopping for things on the way."""
        if not hasattr(self, "_pois"):
            self._pois = self.pois()
        total = dist(self.pos, to)
        if total < 1:
            return
        r = self.way_route(to)
        if r:
            self.hunting_way = True
            self.go(r[0], why)
            self.spend(WAY_STEP)
            self.pos = list(r[1])
            self.way_used += 1
            self.hunting_way = False
            total = dist(self.pos, to)
            if total < 1:
                return
        steps = max(1, int(total / 25.0))
        a = list(self.pos)
        for k in range(1, steps + 1):
            p = [a[0] + (to[0] - a[0]) * k / steps, a[1] + (to[1] - a[1]) * k / steps]
            seg = dist(self.pos, p)
            spd, sea = self.speed(self.pos, p)
            if sea and not self.boat:
                if self.sea_open:
                    self.get_boat()
                elif not self.raft:
                    # Before the fifth fire there is no sloop's book (world/wasteland.gd VERB_BOOKS): a raft
                    self.spend(RAFT_BUILD)
                    self.raft = True
                    self.note("boat", "Lashed two rafts", milestone=True)
                spd, sea = self.speed(self.pos, p)
            mins = seg * (1.0 if sea else DETOUR) / spd
            if sea and self.in_kelp(p):
                mins /= KELP_SLOW
                if not self.kelp_seen:
                    self.kelp_seen = True
                    self.note("sight", "Into the Kelp Forest")
            self.spend(mins)
            self.travel_min += mins
            if self.dry == 0.0:
                self.dry_where = "%s -> %s%s" % (self.w.land_of(a), why, " (at sea)" if sea else "")
            self.dry += mins
            if self.dry > self.driest[0]:
                self.driest = [self.dry, self.t, "%s -> %s%s" % (self.w.land_of(a), why, " (at sea)" if sea else "")]
            self.pos = p
            ln = self.w.land_of(p)
            if ln not in self.lands and ln not in ("sea",):
                self.lands.add(ln)
                self.note("land", "First steps in %s" % ln, milestone=ln != "waste")
            self.look(p)
            self.maybe_event(mins)
            self.plea(p)
            self.wanted_seen(p)
            if self.todo and self.depth == 0 and not self.hunting and not self.hunting_way and self.pace != "rush":
                near = [x for x in self.todo if dist(p, x[2] if not x[4] else self.town_pos(x[1])) < TODO_REACH]
                if near:
                    self.depth += 1
                    for x in near:
                        self.do_todo(x)
                    self.depth -= 1
                    self.go(p, why)
            if self.wanted_todo and not self.hunting and not self.hunting_way and self.depth == 0 and not self.tale_leg(why):
                # A notice taken up on the road is hunted from its town, then on: not after the leg, back from its end
                self.depth += 1
                self.hunt_wanted()
                self.depth -= 1
                self.note("goal", "Back on the way: %s" % why, goal=True)
            if sea:
                self.fleet_watch(p, mins)
                self.sea4_watch(p, mins)
        while self.fest_todo and not self.hunting and not self.hunting_way:
            k, kind, day = self.fest_todo.pop(0)
            if self.days_seen > day:
                continue   # its day went by while the fellowship was busy elsewhere
            back = list(self.pos)
            self.hunting = True
            self.depth += 1
            self.keep_festival(k, kind)
            self.depth -= 1
            self.hunting = False
            self.go(back, why)
        if self.depth > 0:
            return   # deep in a side thing: notices and tales taken up wait till back on the way
        while self.later and not self.hunting and not self.hunting_way:
            k = self.later.pop(0)
            back = list(self.pos)
            self.depth += 1
            self.town_tales(k, [s["name"] for s in self.d["settlements"] if s["k"] == k][0])
            self.depth -= 1
            self.go(back, why)
        if self.wanted_todo and not self.hunting and not self.tale_leg(why):
            # (early9) never on a tale's leg: What Now no longer puts a notice in front of a tale's step
            back = list(self.pos)
            self.depth += 1
            self.hunt_wanted()
            self.depth -= 1
            self.note("goal", "Back on the way: %s (What Now shows it once the mark is paid)" % why, goal=True)
            self.go(back, why)

    def look(self, p):
        for kind, pid, name, at in self._pois:
            if pid in self.seen:
                continue
            reach = SIGHT if kind in ("town", "beacon", "lair", "shrine", "rare", "searare", "ferry") else SIGHT_SMALL
            dd = dist(p, at)
            if dd < reach:
                self.seen.add(pid)
                self.note("sight", "Sighted %s (%s)" % (name, kind))
            if self.pace == "rush" or pid in self.done:
                continue
            side = SIDE.get(kind)
            # Before the first fire the road leads by the hand: only what lies right on the way
            reach = side[0] if side and self.lit else 100.0
            if kind == "rare" and self.ruin_by.get(pid, {}).get("home") and self.lit:
                reach = HOME_RARE_REACH   # the ruins near a station of the Round point the way to it
            if side and dd < reach and pid not in self.done:
                self.done.add(pid)
                if self.rng.random() < side[2]:
                    self.side(kind, pid, name, at)

    def side(self, kind, pid, name, at):
        back = list(self.pos)
        detour = dist(back, at) * 2 * DETOUR / self.speed(back, at)[0]
        self.spend(detour, side=True)
        self.depth += 1
        if kind == "town":
            self.visit_town(pid, name)
        elif kind in ("searare", "ferry"):
            self.sea4_side(kind, pid, name)
        elif kind == "lair":
            self.fight_great(pid, name)
        else:
            self.take_in(kind, pid, name)
        self.depth -= 1

    def take_in(self, kind, pid, name):
        """A delve or a ruin, there: its time, and what it adds up to (a delve's find; a far land's survey)."""
        if kind == "rare" and not self.rare(pid, name):
            return
        if kind != "rare":
            self.spend(SIDE[kind][1], side=True)
        if kind == "delve":
            self.note("delve", "Cleared the delve at %s, and its find" % name, milestone=True)
            r0 = self.ruin_by.get(pid)
            if r0 and r0["far"] and r0["far"] not in self.books:
                self.gun_book(r0["far"], "in the chest at %s" % name)
        elif kind == "rare":
            pass
        else:
            self.note("ruin", "A ruin's story: %s" % name, goal=False)
            self.ruin_event(pid, name)
        r = self.ruin_by.get(pid)
        if r and not r["far"] and r.get("land") in HOME_LANDS and not r["id"].startswith(("isle_", "wreck_")):
            self.found.add(pid)
            self.land_steps(r["land"], home=True)
        if not r or not r["far"]:
            return
        self.found.add(pid)
        land, kind2 = r["far"], r["kind"]
        self.land_steps(land)
        same = [x for x in self.d["ruins"] if x["far"] == land and x["kind"] == kind2]
        if all(x["id"] in self.found for x in same) and (land, kind2) not in self.surveyed:
            self.surveyed.add((land, kind2))
            self.note("survey", "Surveyed every %s of %s" % (kind2, land), milestone=True)
            if all(x["id"] in self.found for x in self.d["ruins"] if x["far"] == land) and land not in self.surveyed:
                self.surveyed.add(land)
                self.note("survey", "Surveyed all of %s" % land, milestone=True)

    def ruin_event(self, pid, name):
        """A ruin's guard rising may bring a happening (world/ruin_events.gd roll): logged, with a minute or two."""
        rules = self.d.get("ruin_events")
        r = self.ruin_by.get(pid)
        if not rules or not r or not r.get("happen"):
            return
        t = max(1, min(5, int(r.get("tier") or self.tier_of(r["pos"]))))
        if self.rng.random() >= float(rules["chance"][t]):
            return
        if not r["far"] and dist(r["pos"], self.d["start"]) < GENTLE:
            kind = "squatter"
        else:
            ws = rules["weights"]
            kind = self.rng.choices(list(ws.keys()), [ws[k][t] for k in ws])[0]
        land = r["far"] or ("waste late" if len(self.lit) >= int(rules.get("late_fires", 8)) else "waste")
        self.spend(RUIN_EVENT_MIN.get(kind, 1.0), side=True)
        key = "%s:%s" % (kind, land)
        self.ruin_events[key] = self.ruin_events.get(key, 0) + 1
        self.note("ruin_event", "At %s: %s (%s)" % (name, kind, land), goal=False)

    def rare(self, pid, name):
        """A rare place (world/rares.gd): its guard risen and beaten, or its rite done; its named find. A rite of the
        hour (the Mirror Tower) waits for day: left, to be come back to when passed again. Returns whether it was done."""
        r = self.ruin_by.get(pid, {})
        if r.get("kind") == "mirrortower" and self.t % DAY >= DAY - NIGHT:
            self.done.discard(pid)
            if (pid, self.days_seen) not in self.rares:
                self.rares.add((pid, self.days_seen))
                self.note("rare", "%s: the mirror throws nothing by night; back by day" % name, goal=False)
            return False
        if r.get("by") == "rite":
            if r.get("kind") == "lawrock" and not any(self.ruin_by.get(x, {}).get("far") == "frost" for x in self.found):
                self.spend(ARM_RING_SEARCH, side=True)   # an arm-ring from a Frostmark chest first
            self.spend(RARE_RITE, side=True)
        else:
            self.spend(RARE_GUARD, side=True)
        self.rares.add(pid)
        self.note("rare", "%s: %s, and its find (%s)" % (name, "the rite done" if r.get("by") == "rite" else "its guard beaten",
                                                      r.get("find", "?")), milestone=True)
        return True

    def gun_book(self, land, how):
        """A far land's gun-book read, and a far part it teaches made at a bench from the land's stuff."""
        if land in self.books or land not in FAR_PARTS or self.pace == "rush":
            return
        self.books.add(land)
        self.note("book", "The %s gun-book, %s" % (land, how), milestone=True)
        part = FAR_PARTS[land][self.rng.randrange(2)]
        self.spend(FAR_PART, side=True)
        self.parts.append(part)
        self.note("make", "Made and fitted a far part: the %s" % part, milestone=True)

    def far_hunt(self, land):
        """A Far Shore's hunter (the far beasts), once, for its pelt."""
        if land in self.hunts or not self.d.get("fauna", {}).get(land) or self.pace == "rush" or self.rng.random() > FAR_HUNT_TAKEN:
            return
        self.hunts.add(land)
        kinds = self.d["fauna"][land]
        self.spend(FAR_HUNT, side=True)
        self.note("hunt", "Hunted the %s of the %s, for its pelt" % (kinds[-1].replace("_", " "), land), milestone=True)

    def land_steps(self, land, home=False):
        """A land's places add up in steps (a quarter, half, three quarters found), each with its reward."""
        if home:
            mine = [x for x in self.d["ruins"] if not x["far"] and not x["id"].startswith(("isle_", "wreck_")) and x.get("land") == land]
        else:
            mine = [x for x in self.d["ruins"] if x["far"] == land]
        if len(mine) < 4:
            return
        n = sum(1 for x in mine if x["id"] in self.found)
        for i, (f, words) in enumerate(LAND_STEPS):
            if (land, i, home) not in self.surveyed and n >= math.ceil(f * len(mine)):
                self.surveyed.add((land, i, home))
                self.note("survey", "%s: %s" % (land, words), milestone=True)

    def visit_town(self, k, name):
        if k in self.towns_visited:
            return
        self.towns_visited.add(k)
        self.done.add(k)
        self.safety[k] = [SAFETY_START, self.days_seen]
        self.place_stone(self.town_pos(k), name)
        self.spend(SIDE["town"][1], side=True)
        self.note("town", "First came to %s" % name, milestone=True)
        far = self.w.isle_at(self.town_pos(k))
        far = far if far in FAR_KEYS else ""
        if far and not self.welcomed:
            # The first far town has watched the fires across the sea: it knows the name already (world/skills.gd)
            self.welcomed = True
            self.add_renown(float(self.d.get("growth", {}).get("far_welcome", 0)))
        if far and self.pace != "rush":
            if self.rng.random() < FAR_ERRAND_TAKEN:
                self.spend(FAR_ERRAND, side=True)
                self.far_errands += 1
                self.note("errand", "Did a far errand for %s (its land's goods, paid 2.5x)" % name, milestone=False)
            if far not in self.books and self.rng.random() < FAR_BOOK:
                self.gun_book(far, "bought at %s" % name)
        elif self.pace != "rush" and self.rng.random() < SIDE["errand"][2]:
            self.spend(SIDE["errand"][1], side=True)
            self.note("errand", "Did an errand for %s" % name, milestone=False)
        if self.pace != "rush":
            if self.depth > 1:
                # Come to on the way to some other side thing: its tales are taken up, and seen to once back on the way
                # (a road-first fellowship does not chase a tale met on a detour for another tale)
                self.later.append(k)
                return
            self.town_tales(k, name)

    def town_tales(self, k, name):
        if True:
            here = list(self.pos)
            for title, town, rid, there in HOME_TALES:
                r = self.ruin_by.get(rid)
                if town != k or not r or self.rng.random() > TALE_TAKEN:
                    continue
                self.done.add(rid)
                x = [title, town, r["pos"], there, False]
                if dist(r["pos"], here) < TODO_NOW:
                    self.do_todo(x)
                else:
                    self.todo.append(x)
                    self.note("tale", "Took up %s, for when the way goes by it" % title, goal=True)
            self.isle_tales(k)
            self.go(here, name)

    def do_todo(self, x):
        """A home tale taken up: its place (if not yet), then its teller, if near; else the telling waits on the way."""
        title, town, spot, there, told = x
        if x in self.todo:
            self.todo.remove(x)
        if not told:
            self.go(spot, title)
            self.spend(there, side=True)
            if dist(self.pos, self.town_pos(town)) > TODO_REACH * 2 and self.depth <= 1 and not self.sweeping:
                self.todo.append([title, town, spot, there, True])
                return
        self.go(self.town_pos(town), town)
        self.spend(TALK)
        self.tales_done.add(title)
        self.note("tale", "Saw a tale through: %s" % title, milestone=True)

    def sweep_todo(self, why):
        """What is left of the home tales taken up, nearest first (after the sea opens, and before the end)."""
        self.sweeping = True
        while self.todo:
            self.todo.sort(key=lambda x: dist(self.pos, x[2] if not x[4] else self.town_pos(x[1])))
            self.depth += 1
            self.do_todo(self.todo[0])
            self.depth -= 1
        self.sweeping = False

    # -------------------------------------------------------------- the near isles' tales, safe roads
    def isle_spot(self, tale):
        """Where an isle tale's work is: its isle's ruin, or a wreck on the isle's shore facing the teller's town."""
        il = [x for x in self.d["isles"] if x["key"] == tale[4]]
        r = self.ruin_by.get("isle_" + tale[4])
        if tale[3] == "isle" and r:
            return r["pos"]
        if not il:
            return r["pos"] if r else None
        c, rad = il[0]["c"], il[0]["r"]
        home = self.town_pos(tale[2])
        dd = max(1.0, dist(c, home))
        return [c[0] + (home[0] - c[0]) / dd * rad * 0.85, c[1] + (home[1] - c[1]) / dd * rad * 0.85]

    def town_pos(self, k):
        for s in self.d["settlements"]:
            if s["k"] == k:
                return s["pos"]
        return self.pos

    def isle_tales(self, town):
        """A home town's tales across the sea: before the fifth fire some are rafted over now, the rest wait for
        the sloop; after it, taken like any tale. A tale done opens the next of its teller (in list order)."""
        for tale in ISLE_TALES:
            title, who, at, kind, isle, there, after = tale
            if at != town or title in self.tales_done or tale in self.isle_left or (after and after not in self.tales_done):
                continue
            if self.isle_spot(tale) is None:
                continue
            if not self.sea_open and (self.gear < RAFT_GEAR or self.depth > 0 or self.rng.random() > RAFT_TALE):
                self.isle_left.append(tale)
                self.note("tale", "Took up %s, for when there is a boat" % title, goal=True)
                continue
            if self.sea_open and self.rng.random() > TALE_TAKEN:
                continue
            self.go(self.person(who), who)
            self.spend(TALK)
            self.ready_for(self.isle_spot(tale), title)
            self.go(self.isle_spot(tale), title)
            self.spend(there, side=True)
            self.landed.add(isle)
            self.hamlet(isle)
            self.go(self.person(who), who)
            self.spend(TALK)
            self.tales_done.add(title)
            self.note("tale", "Saw a tale through: %s (%s)" % (title, isle), milestone=True)

    # -------------------------------------------------------------- the near isles' own, and the late tales (0.36)
    def folk(self):
        return self.d.get("isle_folk") or {}

    def hamlet(self, isle):
        """Landed on a near isle: its dwelling, if the world has one there, come to; its tales taken up."""
        if self.pace == "rush":
            return
        for k, h in self.folk().get("hamlets", {}).items():
            if h.get("isle") != isle or k in self.hamlets:
                continue
            self.hamlets.add(k)
            back = list(self.pos)
            self.go(h["pos"], h["name"])
            self.spend(HAMLET, side=True)
            self.note("town", "Came to %s on %s" % (h["name"], isle), milestone=True)
            for sid, tl in self.folk().get("tales", {}).items():
                if tl.get("at") == k:
                    self.tale(sid)
            self.go(back, isle)

    def tale_ok(self, sid):
        tl = self.folk().get("tales", {}).get(sid)
        if not tl or not tl.get("ready") or tl["title"] in self.tales_done:
            return None
        after = tl.get("after", "")
        if after.startswith("done_"):
            prev = self.folk()["tales"].get(after[5:], {}).get("title")
            if prev and prev not in self.tales_done:
                return None
        if tl.get("fires", 0) > len(self.lit):
            return None
        for a in tl.get("after_all") or []:
            prev = self.folk()["tales"].get(a[5:], {}).get("title") if a.startswith("done_") else None
            if prev and prev not in self.tales_done:
                return None
        for st in tl.get("steps", []):
            if st.get("t") == "gather" and STAR_LANDS.get(st.get("item")) and STAR_LANDS[st["item"]] not in self.lands:
                return None   # its far goods: not until that land is known
        return tl

    def tale(self, sid, must=False):
        """One of the late tales, step by step as the game dumps it (reach, kill, watch, recover, talk, choose). A tale
        done opens the next of its giver's (after)."""
        tl = self.tale_ok(sid)
        if not tl or (not must and self.rng.random() > TALE_TAKEN):
            return False
        places = self.folk().get("places", {})
        giver = tl["giver"]
        self.go(self.person(giver), giver)
        self.spend(TALK)
        if sid in HOB_TALES and self.d.get("wayfarer", {}).get("ahead"):
            self.hob_stop += 1   # he walks on ahead (world/wayfarer.gd AHEAD) to the next station once a tale is taken, and hears its end there
        pick = {}
        for key, (land, kind) in (tl.get("pick") or {}).items():
            mine = [r for r in self.d["ruins"] if r["far"] == land and r["kind"] == kind] or [r for r in self.d["ruins"] if r["far"] == land]
            if mine:
                r = min(mine, key=lambda r: dist(self.person(giver), r["pos"]))
                pick["{%s}" % key] = r
        last = None
        for st in tl["steps"]:
            t = st["t"]
            spot = None
            if st.get("ruin") in pick:
                spot = pick[st["ruin"]]["pos"]
                self.done.add(pick[st["ruin"]]["id"])
                self.found.add(pick[st["ruin"]]["id"])
            elif st.get("ruin"):
                spot = places.get(st["ruin"]) or (self.ruin_by.get(st["ruin"]) or {}).get("pos")
            elif st.get("crate"):
                cr = st["crate"][:-2] if st["crate"].endswith("_0") else st["crate"]
                spot = places.get(cr) or places.get(st["crate"]) or (self.ruin_by.get(cr) or {}).get("pos")
            elif st.get("at"):
                spot = self.town_pos(st["at"])
            if t in ("reach", "kill", "watch", "recover") and spot is None:
                spot = last or self.person(giver)
            rid = st.get("ruin") or (st.get("crate", "")[:-2] if st.get("crate", "").endswith("_0") else "")
            if rid and self.ruin_by.get(rid, {}).get("rare") and rid not in self.rares and t in ("reach", "watch", "recover"):
                # A tale that goes to a rare place (Hob's, to the Round's stations): its guard or rite, there
                self.ready_for(spot, tl["title"])
                self.go(spot, tl["title"])
                self.done.add(rid)
                self.rare(rid, self.ruin_by[rid].get("name", rid))
            if t == "reach":
                self.ready_for(spot, tl["title"])
                self.go(spot, tl["title"])
                if sid == "croft1":
                    self.spend(ESCORT, side=True)
            elif t == "kill":
                self.ready_for(spot, tl["title"])
                self.go(spot, tl["title"])
                if st.get("beast") == "mossback":
                    self.spend(MOSSBACK, side=True)
                    self.note("great", "Killed Old Mossback over the fen's deep channel", milestone=True)
                elif st.get("beast") == "drowned_captain":
                    self.spend(CAPTAIN_FIGHT, side=True)
                    self.note("great", "Beat the Lamp-Mother's drowned captain", milestone=True)
                else:
                    self.spend(4.0 + st.get("n", 0) * 1.0, side=True)
            elif t == "watch":
                self.go(spot, tl["title"])
                self.wait_dark()
                self.spend((HOB_NIGHT if sid in HOB_TALES else WRECK_HOLD) if st.get("ruin") else NIGHT_WATCH, side=True)
            elif t == "recover":
                self.go(spot, tl["title"])
                self.spend(WRECK_SEARCH if spot != last else 1.0, side=True)
            elif t == "talk":
                self.go(self.person(st["who"]), st["who"])
                self.spend(TALK)
            elif t == "gather":
                self.spend(STAR_GOODS, side=True)   # gathered over the evenings since (errands, chests), carried here
                self.go(self.person(st["who"]), st["who"])
                self.spend(TALK)
            elif t == "kindle":
                continue   # (the Lay of the Ninth: done with the ninth fire, see brynja)
            elif t == "choose":
                opts = [o for o in st.get("opts", []) if o] or [giver]
                far_off = [o for o in opts if dist(self.person(o), self.pos) > 2000]
                who = self.rng.choice(opts) if self.sea_open else ([o for o in opts if o not in far_off] or opts)[0]
                self.go(self.person(who), who)
                self.spend(TALK)
            last = spot if spot is not None else last
        self.tales_done.add(tl["title"])
        self.note("tale", "Saw a tale through: %s" % tl["title"], milestone=True)
        if sid in HOB_TALES:
            return True   # Hob walks on; his next is told at the next station, later on the road (hob_tales)
        for nsid, ntl in self.folk().get("tales", {}).items():
            if ntl.get("after") == "done_" + sid:
                self.tale(nsid)
        return True

    def hob_tales(self, upto):
        """Hob the Round-Walker's tales, up to the nth: to his station (its rare place taken in, the first time), the
        tale (out to the next land's station), and he walks on to the next station."""
        if self.pace == "rush" or not self.d.get("wayfarer", {}).get("stops"):
            return
        while self.hob_stop < min(upto, len(HOB_TALES)):
            sid = HOB_TALES[self.hob_stop]
            if not self.tale_ok(sid):
                return
            here = list(self.pos)
            station = "rare_" + ("ash", "forest", "marsh", "basalt")[self.hob_stop]
            if station in self.ruin_by and station not in self.rares:
                r = self.ruin_by[station]
                self.ready_for(r["pos"], r.get("name", station))
                self.go(r["pos"], r.get("name", station))
                self.done.add(station)
                self.rare(station, r.get("name", station))
            if self.hob_stop == 0:
                self.note("talk", "Met Hob the Round-Walker, a pedlar, by the first station of the Round", milestone=True)
            if not self.tale(sid, must=True):
                return
            if not self.d["wayfarer"].get("ahead"):
                self.hob_stop += 1
                self.go(here, "back on the road")
            # (he walks on ahead: the tale ends at his next station, on the way round, and the road goes on from there)

    def last_order(self, st):
        """Dren's last order (world/quests.gd, after the eighth fire): to the Thousand Domes and the Command Dome's
        order-safe (its guard), the Domes' camp and places on the way; then on to Sigrun (the next, a talk)."""
        r = self.ruin_by.get("rare_command")
        to = st.get("pos") or (r or {}).get("pos")
        if not to:
            return   # a world with no Command Dome: the step passes by itself
        self.maybe_lane(to)
        self.note("goal", "To the Thousand Domes, for Dren's last order", goal=True)
        town = [s for s in self.d["settlements"] if self.w.isle_at(s["pos"]) == "domes"]
        if town and town[0]["k"] not in self.towns_visited:
            self.go(town[0]["pos"], town[0]["name"])
            self.visit_town(town[0]["k"], town[0]["name"])
        self.ready_for(to, "the Command Dome")
        self.go(to, "the Command Dome")
        if "rare_command" not in self.rares:
            self.done.add("rare_command")
            self.rare("rare_command", (r or {}).get("name", "The Command Dome"))
        self.note("key", "Dren's last order, from the Command Dome's order-safe", milestone=True)
        self.far_land("domes")
        self.still_star()   # (0.39) Quietglass is the Domes' near neighbour: the Star's first night, on the way back

    def wait_dark(self):
        r = self.t % DAY
        if r < DAY - NIGHT:
            self.spend(min(WAIT_DARK, DAY - NIGHT - r))

    def town_near(self, p):
        best, bd = "", SAFETY_REACH
        for s in self.d["settlements"]:
            if s["k"] in self.safety and dist(p, s["pos"]) < bd:
                best, bd = s["k"], dist(p, s["pos"])
        return best

    def safety_of(self, k):
        v, day = self.safety[k]
        sr = self.d.get("safety") or {}
        dec = SAFETY_DECAY
        if sr and any(dist(self.town_pos(k), self.d["beacons"][i]["pos"]) < sr.get("hold", BEACON_HOLD) for i in self.lit):
            dec = sr.get("held_decay", HELD_DECAY)   # the beacon in sight keeps its roads (older dumps: no such rule)
        if dec != SAFETY_DECAY and sr.get("held_floor"):
            return max(0, v - dec * (self.days_seen - day), min(v, SAFETY_PLEA))   # the fire keeps them from going dangerous
        return max(0, v - dec * (self.days_seen - day))

    def pleas_dawn(self):
        """(0.38) Each dawn the worst dangerous town of each land free to ask sends its plea."""
        week = (self.d.get("safety") or {}).get("plea_week")
        if not week or self.pace == "rush":
            return
        for k in list(self.pleas):
            if self.safety_of(k) >= SAFETY_PLEA:
                del self.pleas[k]
                self.note("plea", "A plea from %s answered on the way (its roads kept)" % k, goal=True)
        land = {s["k"]: s.get("land", "") for s in self.d["settlements"]}
        worst = {}
        for k in sorted(self.safety):
            if k in self.pleas or self.safety_of(k) >= SAFETY_PLEA:
                continue
            ln = land.get(k, "")
            if ln not in worst or self.safety_of(k) < self.safety_of(worst[ln]):
                worst[ln] = k
        gap = (self.d.get("safety") or {}).get("plea_gap", 0)
        for ln, k in sorted(worst.items(), key=lambda x: self.safety_of(x[1])):
            if any(land.get(t) == ln for t in self.pleas) or self.days_seen - self.plea_day.get(ln, -999) < week:
                continue
            if gap and self.days_seen - max(self.plea_day.values(), default=-999) < gap:
                break   # (0.38) no plea within plea_gap days of the last, anywhere
            self.pleas[k] = self.days_seen
            self.plea_day[ln] = self.days_seen

    def set_safety(self, k, v):
        self.safety[k] = [max(0, min(100, v)), self.days_seen]

    def festival_eve(self):
        """The day before a season turns: a town is named. A normal fellowship near enough goes."""
        day = self.days_seen + 1
        if self.pace == "rush" or day < 6 or (day - 1) % 5 != 0 or not self.d.get("festival_rules"):
            return
        known = [k for k in sorted(self.towns_visited) if k in self.safety and not self.w.isle_at(self.town_pos(k))] or \
                [k for k in sorted(self.towns_visited) if k in self.safety]
        if not known:
            return
        safe = [k for k in known if self.safety_of(k) >= FEST_SAFE and k != self.fest_last] or \
               [max([k for k in known if k != self.fest_last] or known, key=self.safety_of)]
        k = min(safe, key=lambda x: (self.fest_hosted.get(x, 0), x))
        self.fest_last = k
        self.fest_hosted[k] = self.fest_hosted.get(k, 0) + 1
        kind = FEST_KINDS[((day - 1) // 5) % 4]
        if dist(self.pos, self.town_pos(k)) < FEST_NEAR and self.rng.random() < FEST_TAKEN:
            self.fest_todo.append((k, kind, day))

    def keep_festival(self, k, kind):
        name = [s["name"] for s in self.d["settlements"] if s["k"] == k][0]
        self.go(self.town_pos(k), name)
        self.spend(FEST_STAY, side=True)
        self.set_safety(k, self.safety_of(k))
        self.fests += 1
        self.note("festival", "%s at %s" % (kind, name), milestone=True)

    def wanted_seen(self, p):
        """Passing a town with a notice up: a normal fellowship sometimes takes it up (after this leg)."""
        if self.pace == "rush" or self.below or self.hunting:
            return
        rules = self.d.get("wanted_rules")
        if not rules:
            return
        for s in self.d["settlements"]:
            k = s["k"]
            if dist(p, s["pos"]) > WANTED_NEAR or (k, self.days_seen) in self.wanted_read:
                continue
            self.wanted_read.add((k, self.days_seen))
            w = s.get("wanted") or {}
            if not w.get("posts"):
                continue
            n, paid_day = self.wanted_n.get(k, (0, -99))
            if n >= int(rules.get("cap", 4)) or self.days_seen - paid_day < int(rules.get("wait_days", 1)):
                continue
            if len(self.lit) < int(w.get("from_beacons", 0)) or (w.get("needs_reach") and k not in self.towns_visited):
                continue
            if self.rng.random() < WANTED_TAKEN and k not in self.wanted_todo:
                self.wanted_todo.append(k)

    def hunt_wanted(self):
        """The notices taken up: out to the named one's spot, readied for its danger, the fight, the mark home."""
        self.hunting = True
        while self.wanted_todo:
            k = self.wanted_todo.pop(0)
            s = [x for x in self.d["settlements"] if x["k"] == k][0]
            n, _ = self.wanted_n.get(k, (0, -99))
            first = [x for x in self.d.get("wanted", []) if x.get("town") == k]
            row = next((x for x in self.d.get("wanted_all", []) if x.get("town") == k and int(x.get("n", -1)) == n), None)
            way = "stands"
            if row:
                late = row.get("late") if len(self.lit) >= int((self.d.get("wanted_rules") or {}).get("late_fires", 99)) else None
                src = late or row
                at, name, way = src["pos"], row.get("name", "a named one"), src.get("way", row.get("way", "stands"))
            elif n == 0 and first:
                at, name = first[0]["pos"], first[0].get("name", "a named one")
            else:
                a = self.rng.uniform(0, 2 * math.pi)
                r = self.rng.uniform(*WANTED_SPOT)
                at, name = [s["pos"][0] + math.cos(a) * r, s["pos"][1] + math.sin(a) * r], "a named one"
            if min(self.tier_of(at), 4) > self.gear + 1:
                continue   # too hard yet: left on the board
            self.note("wanted", "Took up %s's notice: %s%s" % (s["name"], name, "" if way == "stands" else " (%s)" % way), goal=True)
            self.ready_for(at, name)
            self.go(at, name)
            if way == "night":
                self.wait_dark()   # it comes out only after dark
            elif way == "walks" and self.rng.random() < 0.5:
                self.spend(WANTED_WALK, side=True)   # at its other ruin today
            self.spend(WANTED_FIGHT, side=True)
            self.wanted_ways[way] = self.wanted_ways.get(way, 0) + 1
            self.go(s["pos"], s["name"])
            self.spend(TALK)
            self.place_stone(s["pos"], s["name"])
            self.wanted_n[k] = (n + 1, self.days_seen)
            self.wanted_done += 1
            self.note("wanted", "Hunted %s for %s" % (name, s["name"]), milestone=True)
        self.hunting = False

    def plea(self, p):
        """A visited town whose roads have slipped to dangerous pleas for help (What Now); met on the way, over
        its roads, a normal fellowship answers about half. Asked once a day for each town."""
        if self.pace == "rush" or self.below:
            return
        k = self.town_near(p)
        sent = bool((self.d.get("safety") or {}).get("plea_week"))
        if not k or self.safety_of(k) >= SAFETY_PLEA or (k, self.days_seen) in self.plea_seen or (sent and k not in self.pleas):
            return
        self.plea_seen.add((k, self.days_seen))
        if self.rng.random() > (PLEA_TAKEN_SENT if sent else PLEA_TAKEN):
            return
        out = (self.d.get("safety") or {}).get("plea_out")
        if sent and out:
            a = self.rng.uniform(0, 2 * math.pi)
            tp = self.town_pos(k)
            spot = [tp[0] + math.cos(a) * out, tp[1] + math.sin(a) * out]
            self.spend(dist(p, spot) * 2 * DETOUR / self.speed(p, spot)[0] + PLEA_BAND, side=True)
            self.set_safety(k, max(self.safety_of(k) + 5, SAFETY_PLEA + 5))
        else:
            self.spend(PLEA_CLEAR, side=True)
            self.set_safety(k, self.safety_of(k) + PLEA_GAIN)
        self.pleas.pop(k, None)
        self.note("plea", "Answered a plea from %s: its roads cleared, a raid camp broken" % k, goal=True)

    def fight_great(self, pid, name, must=False):
        if pid in self.great:
            return
        at = self.d_lair(pid)["pos"]
        if not must and min(self.tier_of(at), 4) > self.gear:
            self.done.discard(pid)
            return   # a lair met on the way, in country too hard for the fellowship's plate: left for later
        self.ready_for(at, name)
        self.go(at, name)
        far = self.w.land_of(self.d_lair(pid)["pos"]) != "waste"
        self.spend(FAR_GREAT_FIGHT if far else GREAT_FIGHT, side=True)
        self.great.add(pid)
        self.done.add(pid)
        self.note("great", "Brought down %s" % name, milestone=True)
        land = self.d_lair(pid).get("land", "")
        if land in HOME_LANDS:
            self.trophies.append(land)

    def d_lair(self, pid):
        for l in self.d["lairs"]:
            if l["id"] == pid:
                return l
        return {}

    def maybe_event(self, mins):
        """Roaming events start near the fellowship while it is out on the land (not while it is busy)."""
        if self.pace == "rush" or not self.lit:
            return
        self.next_event -= mins
        while self.next_event <= 0:
            self.next_event += EVENT_EVERY * self.rng.uniform(0.75, 1.3)
            if self.rng.random() < SIDE["event"][2]:
                self.spend(SIDE["event"][1], side=True)
                self.note("event", "A roaming event, met", goal=True)
                k = self.town_near(self.pos)
                if k:
                    self.set_safety(k, self.safety_of(k) + EVENT_SAFETY)

    def get_boat(self):
        if self.boat:
            return
        self.spend(BOAT_BUILD)
        self.boat = True
        self.note("boat", "Built a boat", milestone=True)

    # -------------------------------------------------------------- the far sea (world/deep.gd, world/lights.gd)
    def in_kelp(self, p):
        lt = self.d.get("lights", {})
        return bool(lt.get("kelp")) and dist(p, lt["kelp"]) < lt.get("kelp_r", 170.0)

    def lane_safe(self, p):
        lanes = self.d.get("lights", {}).get("lanes", {})
        for k in self.lanes_lit:
            if k not in lanes:
                continue
            a, b = lanes[k]
            dx, dz = b[0] - a[0], b[1] - a[1]
            ll = dx * dx + dz * dz
            t = 0.0 if ll == 0 else max(0.0, min(1.0, ((p[0] - a[0]) * dx + (p[1] - a[1]) * dz) / ll))
            if dist(p, [a[0] + dx * t, a[1] + dz * t]) < self.d["lights"].get("safe", LANE_SAFE):
                return True
        return False

    def fleet_watch(self, p, mins):
        """A grey ship of the Drowned Fleet: once a night, to a crewed boat far out off any lit lane."""
        f = self.d.get("fleet", {})
        if self.pace == "rush" or self.below or self.t % DAY < DAY - NIGHT:
            return
        if self.days_seen < f.get("from_night", FLEET_FROM_NIGHT) or self.fleet_night == self.days_seen:
            return
        if not self.w.far_out(p, f.get("far_out", FLEET_FAR_OUT)) or self.lane_safe(p):
            return
        chance = 1.0 - (1.0 - f.get("chance", FLEET_CHANCE)) ** (mins * 60.0 / f.get("tick", FLEET_TICK))
        if self.sea_rng.random() > chance:
            return
        self.fleet_night = self.days_seen
        if self.pace == "normal" and self.sea_rng.random() > FLEET_BOARD:
            self.note("sight", "Grey sails: a ship of the Drowned Fleet, let pass")
            return
        self.spend(FLEET_BOARD_MIN, side=True)
        if self.fleet_found < f.get("ships", FLEET_SHIPS):
            self.fleet_found += 1
            self.note("fleet", "Boarded a grey ship of the Drowned Fleet: its keepsake (%d of %d)" % (self.fleet_found, f.get("ships", FLEET_SHIPS)), milestone=True)
        else:
            self.note("fleet", "Boarded a grey ship of the Drowned Fleet again", goal=True)

    def light_lane(self, key, side=True):
        """The two lighthouses on the lane to a far place, nearest first; both lit make a sea lane."""
        hs = [h for h in self.d.get("lights", {}).get("houses", []) if h["lane"] == key and h["name"] not in self.houses_lit]
        while hs:
            hs.sort(key=lambda h: dist(self.pos, h["pos"]))
            h = hs.pop(0)
            self.go(h["pos"], h["name"])
            tw = self.house_twist(h)
            self.spend(LIGHT_HOUSE + TWIST_EXTRA.get(tw, 0.0), side=side)
            self.houses_lit.add(h["name"])
            self.note("light", "Lit %s%s" % (h["name"], (" (%s)" % TWIST_SAY[tw]) if tw in TWIST_SAY else ""), milestone=True)
        if key not in self.lanes_lit and any(h["lane"] == key for h in self.d.get("lights", {}).get("houses", [])):
            self.lanes_lit.add(key)
            self.note("lane", "A sea lane is lit, to %s" % key, goal=True)

    def house_twist(self, h):
        """A lighthouse's twist (0.40), as the dump gives it; the pair's lens lamp is its second (one of oil, one of glass)."""
        tw = h.get("twist", "")
        if tw == "lens" and not any(c[0] == "lens_glass" for c in h.get("cost", [])):
            return ""   # the lens pair's oil lamp
        return tw

    def maybe_lane(self, p):
        """On the way to a far land for a key: light its lane, at a normal fellowship's choosing."""
        key = self.w.isle_at(p)
        if not key or key in self.lane_asked or self.pace == "rush":
            return
        self.lane_asked.add(key)
        if self.pace == "full" or self.sea_rng.random() < LANE_TAKEN:
            self.light_lane(key)

    def longboat_built(self):
        """The sixth fire brings the Longboat-wright's book."""
        if self.pace == "rush" or self.longboat or not (self.pace == "full" or self.sea_rng.random() < LONGBOAT_TAKEN):
            return
        self.spend(LONGBOAT_BUILD, side=True)
        self.longboat = True
        self.note("boat", "Built the longboat", milestone=True)

    # -------------------------------------------------------------- the beacon road
    def oil(self):
        if self.items.get("beacon_oil", 0) > 0:
            return
        self.spend(OIL_BATCH)
        self.items["beacon_oil"] = 1
        self.note("make", "Rendered beacon oil", goal=True)

    def nearest_dark(self):
        best, bd = -1, 1e18
        for b in self.d["beacons"]:
            i = b["i"]
            if i in self.lit or (i == 8 and len(self.lit) < 8):
                continue
            dd = dist(self.pos, b["pos"])
            if dd < bd:
                best, bd = i, dd
        return best

    def key_for(self, nth):
        """The key the nth fire wants: 3 and 5 a home great one's trophy (warded), 6 deep oil, 7 the fleet log,
        8 a heart, 9 the coals."""
        return {3: "token", 5: "token", 6: "deep_oil", 7: "fleet_log", 8: "heart", 9: "coals"}.get(nth, "")

    def fetch_key(self, key):
        d = self.d
        if key == "token":
            have = [t for t in self.trophies if t not in self.tokens]
            if not have:
                home = [l for l in d["lairs"] if l["land"] in HOME_LANDS and l["land"] not in self.tokens]
                l = min(home, key=lambda l: dist(self.pos, l["pos"]))
                self.go(l["pos"], l["name"])
                if l["id"] in self.great:
                    self.spend(GREAT_FIGHT, side=True)   # (beaten before, its trophy spent: again, once it returns)
                    self.trophies.append(l["land"])
                else:
                    self.fight_great(l["id"], l["name"], must=True)
                have = [l["land"]]
            self.tokens.add(have[0])
            self.trophies.remove(have[0])
            self.note("key", "A great one's trophy for the warded bowl", goal=True)
        elif key == "deep_oil":
            self.sea4_stretch()
            self.go(d["kraken"], "the Kraken-Bell")
            self.spend(KRAKEN_FIGHT)
            self.note("great", "Brought down the Bell-Wound", milestone=True)
            self.spend(DEEP_RENDER)
            self.note("make", "Rendered Deep Oil", goal=True)
        elif key == "fleet_log":
            q = [il for il in d["isles"] if il["key"] == "quiet"][0]
            self.lane_asked.add("quiet")
            self.light_lane("quiet", side=False)
            ship = self.folk().get("places", {}).get("fleet_flagship")
            if self.folk().get("fleet_log") == "captain" and ship:
                # The Lamp-Mother (0.36): her drowned captain wakes once the lane burns; beaten, his chest keeps the log.
                # Lens Camp is the way in, and Corra's tale is the same road (taken if she is met)
                camp = [s for s in d["settlements"] if s["k"] == "lenscamp"]
                if camp and self.pace != "rush":
                    self.go(camp[0]["pos"], camp[0]["name"])
                    self.visit_town(camp[0]["k"], camp[0]["name"])
                if self.pace == "rush" or not self.tale("corra1"):
                    self.go(ship, "the Lamp-Mother")
                    self.spend(CAPTAIN_FIGHT)
                    self.note("great", "Beat the Lamp-Mother's drowned captain", milestone=True)
                self.still_star()
                self.note("key", "Found the Fleet Log, in the captain's chest", milestone=True)
                self.far_land("quiet")
                return
            spots = [r["pos"] for r in d["ruins"] if r["id"].startswith(("fs_quiet_", "isle_quiet"))] or [q["c"]]
            self.go(min(spots, key=lambda x: dist(self.pos, x)), "Quietglass")
            self.spend(FLEET_SEARCH)
            self.note("key", "Found the Fleet Log", milestone=True)
            self.far_land("quiet")
        elif key == "heart":
            # Since 0.36 the eighth bowl takes only a Far Shore's heart (d["heart_lands"]); older dumps: any far one
            far = [l for l in d["lairs"] if l["land"] in d.get("heart_lands", FAR_KEYS)]
            l = min(far, key=lambda l: dist(self.pos, l["pos"]))
            self.maybe_lane(l["pos"])
            self.go(l["pos"], l["name"])
            self.fight_great(l["id"], l["name"], must=True)
            self.note("key", "Took a far great one's heart", milestone=True)
            self.far_land(l["land"], glance=True)
            self.herald(l["land"])
        elif key == "coals":
            left = [x for x in d["shrines"] if x["land"] not in [t[0] for t in self.trials]]
            while left:
                left.sort(key=lambda s: dist(self.pos, s["pos"]))
                self.trial(left.pop(0))

    def trial(self, s):
        """A shrine-bowl trial (world/bowls.gd): the teller, the helper's oil, the bowl's flame kept against the shore's
        forms and its warden, the coal carried off the shore (trailed after dark), the teller paid."""
        self.maybe_lane(s["pos"])
        teller, helper = s.get("teller_pos") or None, s.get("helper_pos") or None
        bowl = s.get("bowl", s["name"])
        if teller and self.pace != "rush":
            self.go(teller, s.get("teller", "the teller"))
            town = [x for x in self.d["settlements"] if x["k"] == s.get("teller_at")]
            if town:
                self.visit_town(town[0]["k"], town[0]["name"])
            self.spend(TALK)
            self.note("talk", "%s told of %s" % (s.get("teller", "?"), bowl), goal=True)
        if helper and self.pace != "rush":
            self.go(helper, s.get("helper", "the helper"))
            self.spend(TALK)
        self.ready_for(s["pos"], bowl)
        self.go(s["pos"], bowl)
        self.bowl_trial(s, bowl)
        self.trials.append([s["land"], round(self.t / 60, 1)])
        self.note("trial", "%s burns: %s down, its coal taken" % (bowl, s.get("warden") or "its keeper"), milestone=True)
        self.far_land(s["land"])
        self.herald(s["land"], must=bool(self.keepers_taken))
        if teller and self.pace != "rush":
            self.bowl_choice(s, bowl, teller, helper)
            self.note("tale", "Saw a tale through: %s" % bowl, milestone=True)
            self.brynja()
        if self.t % DAY >= DAY - NIGHT:
            self.spend(COAL_PURSUIT)   # off the shore after dark: its forms after the coal

    # -------------------------------------------------------------- the late road's ninth part (0.40)
    def bowl_trial(self, s, bowl):
        """The bowl's own trial (world/trials.gd): a hold, a carry ahead of the dust wall, or a chase on the cat."""
        kind = s.get("trial", "hold")
        if kind == "carry" and s.get("goal_pos"):
            if self.t % DAY >= DAY - NIGHT:
                self.spend(WAIT_DARK)   # it takes oil only by day: other things nearby till the sun is up
            walk = dist(s["pos"], s["goal_pos"]) * DETOUR / (FOOT * 60)
            tries = 2 if self.rng.random() < CARRY_RESET else 1
            for k in range(tries):
                self.spend(walk + CARRY_FIGHT)
                if k + 1 < tries:
                    self.note("trial", "The dust wall came over the Sun Bowl's coal; back for another", goal=True)
                    self.spend(walk)
            self.pos = list(s["goal_pos"])
            self.note("trial", "Carried the Sun Bowl's coal into the shade ahead of the dust wall", goal=True)
        elif kind == "chase":
            self.spend((CHASE_CAT if self.cat else CHASE_FOOT) + TARKHAN)
            self.note("trial", "Rode down Old Tarkhan's herd%s" % ("" if self.cat else " (on foot, at the horn's turns)"), goal=True)
        else:
            self.spend(BOWL_TRIAL if "vigil" in s or "teller" in s else 6.0)

    def bowl_choice(self, s, bowl, teller, helper):
        """The bowl tale's end: tell the teller (a storied fitting, the shore's stuff) or the helper (the bowl fed)."""
        to_helper = helper and s.get("choice") and self.rng.random() < HELPER_TAKEN
        who, at = (s.get("helper", "the helper"), helper) if to_helper else (s.get("teller", "the teller"), teller)
        self.go(at, who)
        self.spend(TALK)
        self.note("choose", "Told %s that %s burns: %s" % (who, bowl, "the bowl is fed now" if to_helper else "a storied fitting"), goal=True)

    def three_shores(self, st):
        """Sigrun's word at seven fires (world/quests.gd "shores"): look on each Far Shore before the eighth. Since 0.41 a
        shore counts once set foot on or once sailed in close under it (its herald's white light seen from the deck),
        and the step passes once a heart is in the pack. A shore underfoot already (Hearthholm's) is counted as it is;
        a full fellowship sets foot on each (and sweeps it when the road brings it back); a normal one lands on some,
        at its teller's town, and looks at the rest from the deck: a first landing's long sweep waits for the heart,
        the bowls and the heralds."""
        left = [x for x in st.get("lands", []) if x["land"] not in self.far_done and x["land"] not in self.landed and x["land"] not in self.lands]
        while left:
            left.sort(key=lambda x: dist(self.pos, x["pos"]))
            x = left.pop(0)
            if self.w.isle_at(self.pos) == x["land"] or x["land"] in self.lands:
                continue   # set foot on already (Hearthholm's own shore, or on the way): the step counts it
            if self.pace == "normal" and st.get("sea_look") and self.rng.random() > SHORE_LAND:
                il = [i for i in self.d["isles"] if i["key"] == x["land"]]
                if il:
                    c = il[0]["c"]
                    dd = max(1.0, dist(self.pos, c))
                    k = il[0]["r"] * SHORE_SEA / dd
                    off = [c[0] + (self.pos[0] - c[0]) * k, c[1] + (self.pos[1] - c[1]) * k]
                    self.maybe_lane(off)
                    self.go(off, x["land"])
                    self.spend(SHORE_SAIL)
                    self.seen_shores.add(x["land"])
                    self.note("sight", "Sailed in under %s for Sigrun: its herald's white light seen from the deck" % x["land"], milestone=True)
                    continue
            self.maybe_lane(x["pos"])
            self.go(x["pos"], x["land"])
            self.spend(SHORE_LOOK)
            self.landed.add(x["land"])
            self.note("sight", "Set foot on %s, sent by Sigrun" % x["land"], milestone=True)
            town = [s for s in self.d["settlements"] if dist(s["pos"], x["pos"]) < 5]
            if town:
                self.visit_town(town[0]["k"], town[0]["name"])
            self.herald(x["land"])   # its white light seen up the strand; the shore swept when the road brings it back

    def land_near(self, p):
        """The land a spot is in: the far land's key on a far shore, else the land of the nearest waste ruin."""
        il = self.w.isle_at(p)
        if il:
            return il
        if not hasattr(self, "_home_r"):
            self._home_r = [r for r in self.d["ruins"] if not r["far"] and r.get("land") in HOME_LANDS]
        return min(self._home_r, key=lambda r: dist(p, r["pos"]))["land"] if self._home_r else "ash"

    def tier_of(self, p):
        ln = self.land_near(p)
        if ln in FAR_TIER5:
            return 5
        d = dist(p, self.d["start"])
        if d < GENTLE:
            return 1
        return max(1, min(4, 1 + int(d / RING) + (1 if ln in HARD_LANDS else 0)))

    def ready_for(self, p, why):
        """Before a fight in harder country: plate for its danger (gathered in its land, made at a bench), and
        the land's ward. Returns to where it was going after."""
        t = min(self.tier_of(p), 4)
        ln = self.land_near(p)
        back = list(self.pos)
        moved = False
        while self.gear < t:
            g = self.gear + 1
            land, mins = GEAR[g]
            if land not in self.wards and land in WARD:
                self.spend(WARD[land])
                self.gear_min += WARD[land]
                self.wards.add(land)
            near = min([r for r in self.d["ruins"] if not r["far"] and r.get("land") == land] or [{"pos": self.pos}],
                       key=lambda r: dist(self.pos, r["pos"]))
            self.go(near["pos"], "gear: %s" % land)
            moved = True
            self.spend(mins)
            self.gear_min += mins
            self.gear = g
            self.note("make", "Plate for danger %d (before %s)" % (g, why), goal=True)
            self.smith_piece("plate %d" % g)
        if ln in WARD and ln not in self.wards:
            self.spend(WARD[ln])
            self.gear_min += WARD[ln]
            self.wards.add(ln)
            self.note("make", "A ward for %s" % ln, goal=True)
        if self.wards:
            self.smith_piece("ward")
        if moved:
            self.go(back, why)
        self.smith_show()

    def kindle(self, i):
        b = self.d["beacons"][i]
        nth = len(self.lit) + 1
        if nth == 4:
            self.hob_tales(2)   # Hob's second tale, before the fourth fire
        key = self.key_for(nth)
        if key:
            self.fetch_key(key)
        if i == 8:
            self.still_star()      # the Star's first night, if it waits yet
            self.brynja(trip=True)  # the keepers' names, and the lay, before the lip
        self.oil()
        if nth == 2:
            self.early_way(b)   # (early9) a camp on the way to a second fire in hard ground
        self.ready_for(b["pos"], b["name"])
        self.go(b["pos"], b["name"])
        self.spend(LIP_VIGIL if i == 8 else (VIGIL_FRONT if nth >= 5 else VIGIL) + (FOULED_EXTRA if nth >= 6 else 0.0))
        if i == 8:
            self.note("great", "The Voice Below came up out of the Mouth, and fell", milestone=True)
            if self.lay:
                self.tales_done.add(self.folk()["tales"]["lay1"]["title"])
                self.note("tale", "Saw a tale through: The Lay of the Ninth (Brynja said the keepers' names on the lip)", milestone=True)
        self.items["beacon_oil"] = 0
        self.lit.append(i)
        self.place_stone(b["pos"], b["name"])
        self.note("beacon", "Beacon %d lit: %s" % (nth, b["name"]), milestone=True)
        if nth == 1:
            self.cat = True
            self.note("cat", "The cat saddle", milestone=True)
        if nth in (3, 4):
            self.hob_tales(1 if nth == 3 else 3)   # Hob's first tale after the third fire, his last after the fourth
        if nth == 6:
            self.longboat_built()
        if nth == 7 and self.pace != "rush" and "domes" not in self.far_done and (self.pace == "full" or self.rng.random() < DOMES_TRIP):
            self.domes_trip()
        if nth == 5:
            self.sea_open = True
            self.note("sea", "The sea opens", milestone=True)
            if self.pace != "rush":
                self.grey_sea()
                self.hob_tales(3)   # (0.38) Hob's second and third, once five fires burn: before the Bell-Wound
                self.sweep_todo("the sea open")

    def domes_trip(self):
        """For dome steel (the Far Lights rung): to the Thousand Domes, its lane at choosing, its town and places."""
        il = [x for x in self.d["isles"] if x["key"] == "domes"]
        town = [s for s in self.d["settlements"] if self.w.isle_at(s["pos"]) == "domes"]
        if not il:
            return
        to = town[0]["pos"] if town else il[0]["c"]
        self.maybe_lane(to)
        self.note("goal", "To the Thousand Domes, for dome steel", goal=True)
        self.go(to, "the Thousand Domes")
        if town:
            self.visit_town(town[0]["k"], town[0]["name"])
        self.far_land("domes")

    # -------------------------------------------------------------- the open sea toward the Bell-Wound (0.37)
    def sea4(self):
        return self.d.get("open_sea") or {}

    def sea4_in_stretch(self, p):
        """Open water short of the far sea and clear of the far isles, from the fifth fire (world/open_sea.gd in_stretch)."""
        if self.w.on_land(p) or len(self.lit) < self.sea4().get("from_fires", 5):
            return False
        if math.hypot(p[0], p[1]) > self.sea4().get("far_edge", SEA4_FAR_EDGE):
            return False
        for il in self.d["isles"]:
            if il["key"] in FAR_KEYS and dist(p, il["c"]) < il["r"] + 250.0:
                return False
        return self.tier_of(p) >= 3

    def sea4_watch(self, p, mins):
        """A sea event: after 20 to 30 min of a crewed boat out on this water, one comes, by the water's danger."""
        if not self.sea4() or self.pace == "rush" or not self.sea4_in_stretch(p):
            return
        ev = self.sea4().get("every", [s * 60.0 for s in SEA4_EVERY])
        if self.sea4_next is None:
            self.sea4_next = self.sea4_rng.uniform(ev[0] / 60.0, ev[1] / 60.0)
        self.sea4_t += mins
        if self.sea4_t < self.sea4_next:
            return
        self.sea4_t = 0.0
        self.sea4_next = self.sea4_rng.uniform(ev[0] / 60.0, ev[1] / 60.0)
        by = self.sea4().get("by_tier") or SEA4_BY_TIER
        table = dict(by.get(str(max(3, min(4, self.tier_of(p)))), by.get(max(3, min(4, self.tier_of(p))), {})))
        if self.t % DAY < DAY - NIGHT:
            table.pop("ghostlight", None)
        if not table:
            return
        kinds = list(table.keys())
        kind = self.sea4_rng.choices(kinds, weights=[table[k] for k in kinds])[0]
        mins_there, taken = SEA4_EVENTS[kind]
        if self.pace == "normal" and self.sea4_rng.random() > taken:
            self.note("sight", "At sea: %s, let go by" % kind, goal=False)
            return
        self.spend(mins_there, side=True)
        n = self.sea4_won.get(kind, 0) + 1
        self.sea4_won[kind] = n
        what = {"ghostlight": "Ran down a ghost-light before dawn", "whales": "Followed a whale pod to its ambergris",
                "sinking": "Pulled folk out of the sea from a sinking boat, and brought them to land",
                "flotsam": "Hauled in a storm-wreck's flotsam with the eels about it"}[kind]
        self.note("seaevent", "%s%s" % (what, "" if n == 1 else " (again)"), milestone=n == 1, goal=True)
        if kind == "sinking" and self.base and self.settlers < SETTLERS_MAX and self.sea4_rng.random() < SETTLER_CHANCE:
            self.settlers += 1
            self.note("settler", "One of the castaways came to the fire to stay", milestone=True)

    def sea4_pois(self):
        out = []
        for r in self.sea4().get("rares", []):
            out.append(("searare", r["id"], r["name"], r["pos"]))
        if self.sea4().get("ferry"):
            out.append(("ferry", "sea4_ferry", "the Grey Ferry", self.sea4()["ferry"]))
        return out

    def sea4_rare(self, pid):
        """A sea rare place: the buoy rung by night (else left for a night), the chapel at low water (a lamp oil), the
        eyrie's keepers beaten (the find in their chest). Returns whether it was done."""
        r = next((x for x in self.sea4().get("rares", []) if x["id"] == pid), None)
        if r is None or pid in self.sea4_rares:
            return False
        self.seen.add(pid)
        if r.get("night") and self.t % DAY < DAY - NIGHT:
            self.done.discard(pid)
            if (pid, self.days_seen) not in self.sea4_rares:
                self.sea4_rares.add((pid, self.days_seen))
                self.note("rare", "%s: the bell will not swing by day; back by night" % r["name"], goal=False)
            return False
        if r.get("tide"):
            self.spend(SEA4_TIDE_WAIT, side=True)
        self.spend(SEA4_RARE.get(r.get("by"), 3.0), side=True)
        self.sea4_rares.add(pid)
        self.rares.add(pid)
        self.note("rare", "%s: %s, and its find (%s)" % (r["name"], "the rite done" if r.get("by") == "rite" else "its keepers beaten",
                                                      r.get("find", "?")), milestone=True)
        return True

    def sea4_side(self, kind, pid, name):
        """Seen from the boat on the way: the detour there is paid by side(); the ferry's tale goes on from there."""
        back = list(self.pos)
        if kind == "ferry":
            self.sea4_meet(there=True)
        else:
            self.sea4_rare(pid)
        if dist(self.pos, back) > 50.0:
            self.go(back, "back on the way")

    def sea4_meet(self, there=False):
        """The Grey Ferry: Ronja Greywake, and her tale (the buoy, Ansel's horn from the Ebb Chapel at low water)."""
        if self.sea4_ferry or not self.sea4().get("ferry"):
            return
        self.sea4_ferry = True
        self.done.add("sea4_ferry")
        if not there:
            self.go(self.sea4()["ferry"], "the Grey Ferry")
        self.spend(SEA4_FERRY, side=True)
        self.note("town", "Came alongside the Grey Ferry: Ronja Greywake", milestone=True)
        tl = self.sea4().get("tale") or {}
        if not tl.get("ready") or (self.pace == "normal" and self.sea4_rng.random() > SEA4_TALE_TAKEN):
            return
        rares = {r["id"]: r for r in self.sea4().get("rares", [])}
        for st in tl.get("steps", []):
            if st["t"] == "reach" and st.get("ruin") in rares:
                self.go(rares[st["ruin"]]["pos"], tl["title"])
                self.spend(1.0)
                self.sea4_rare(st["ruin"])   # rung, if it is night
            elif st["t"] == "recover":
                cid = st.get("crate", "")[:-2]
                if cid in rares:
                    self.go(rares[cid]["pos"], tl["title"])
                    self.spend(SEA4_TIDE_WAIT + SEA4_CHAPEL, side=True)
                    if cid not in self.sea4_rares:
                        self.spend(SEA4_RARE["rite"], side=True)
                        self.sea4_rares.add(cid)
                        self.rares.add(cid)
                        self.note("rare", "%s: the rite done, and its find" % rares[cid]["name"], milestone=True)
            elif st["t"] == "talk":
                self.go(self.sea4()["ferry"], "the Grey Ferry")
                self.spend(TALK)
        self.tales_done.add(tl["title"])
        self.sea4_vane = True
        self.note("tale", "Saw a tale through: %s (a vane for the boat, and Ronja's chart)" % tl["title"], milestone=True)

    def sea4_stretch(self):
        """On the way to the Bell-Wound: the Grey Ferry and its tale, then what Ronja's chart shows of the sea's rare
        places, nearest first (a normal fellowship takes most; the buoy waits for a night it is passed by)."""
        if self.pace == "rush" or not self.sea4():
            return
        if self.sea4().get("ferry") and not self.sea4_ferry and (self.pace == "full" or self.sea4_rng.random() < SIDE["ferry"][2]):
            self.sea4_meet()
        if not self.sea4_vane:
            return
        left = [r for r in self.sea4().get("rares", []) if r["id"] not in self.sea4_rares and not (r.get("night") and self.t % DAY < DAY - NIGHT)]
        while left:
            left.sort(key=lambda r: dist(self.pos, r["pos"]))
            r = left.pop(0)
            if self.pace == "normal" and self.sea4_rng.random() > SIDE["searare"][2]:
                continue
            self.go(r["pos"], r["name"])
            self.done.add(r["id"])
            self.sea4_rare(r["id"])

    def grey_sea(self):
        """The bible's 30 to 55: boats and the four isles, each with its traces and a lost book."""
        left = [il for il in self.d["isles"] if il["r"] < 400]
        carry = []
        while left:
            left.sort(key=lambda il: dist(self.pos, il["c"]))
            il = left.pop(0)
            self.go(il["c"], il["key"])
            self.spend(ISLE_VISIT - (ISLE_KNOWN if il["key"] in self.landed else 0), side=True)
            self.landed.add(il["key"])
            self.note("isle", "Landed on %s and found its lost book" % il["key"], milestone=True)
            self.hamlet(il["key"])
            # The isle tales taken up before there was a boat: their work here, carried home after
            for tale in [t for t in self.isle_left if t[4] == il["key"]]:
                self.isle_left.remove(tale)
                self.go(self.isle_spot(tale), tale[0])
                self.spend(tale[5], side=True)
                carry.append(tale)
        # Home with what was found: each to its teller, who may have the next tale
        while carry:
            carry.sort(key=lambda t: dist(self.pos, self.person(t[1])))
            tale = carry.pop(0)
            self.go(self.person(tale[1]), tale[1])
            self.spend(TALK)
            self.tales_done.add(tale[0])
            self.note("tale", "Saw a tale through: %s (%s)" % (tale[0], tale[4]), milestone=True)
            self.isle_tales(tale[2])

    def far_land(self, key, glance=False):
        """While in a far land for a key, a normal fellowship takes in some of its own places and its towns.
        glance (0.41, the eighth fire's heart): a normal fellowship with the key in its pack takes in only what is near
        on its way back to the boat, and leaves the land's towns, tales and hunts for when the bowls bring it back."""
        if self.pace == "rush" or key in self.far_done:
            return
        glance = glance and self.pace == "normal"
        if not glance:
            self.far_done.add(key)
        here = [p for p in self.pois() if p[1] not in self.done and self.w.isle_at(p[3]) == key and p[0] in ("town", "delve", "ruin", "lair", "rare")
                and (p[0] == "town" or self.pace == "full" or dist(p[3], self.pos) < (FAR_GLANCE if glance else FAR_NEAR))]
        here.sort(key=lambda p: dist(self.pos, p[3]))
        for kind, pid, name, at in here:
            if kind != "town" and self.rng.random() > (SIDE["rare"][2] if kind == "rare" else FAR_PLACE):
                continue
            self.go(at, name)
            if pid in self.done:
                continue   # taken in on the way there
            self.done.add(pid)
            if kind == "town":
                self.visit_town(pid, name)
            elif kind == "lair":
                self.fight_great(pid, name)
            else:
                self.take_in(kind, pid, name)
        if glance:
            return
        self.far_hunt(key)
        self.far_tales(key)
        for sid, tl in self.folk().get("tales", {}).items():
            town = [x for x in self.d["settlements"] if x["k"] == tl.get("at")]
            if town and self.w.isle_at(town[0]["pos"]) == key and sid != "corra1" and sid not in LATE7_OWN:
                self.tale(sid)
        self.herald(key)

    # -------------------------------------------------------------- the late road (0.39)
    def herald(self, land, must=False):
        """The Mouth's herald on this Far Shore (world/heralds.gd), from the seventh fire: its white light seen, to the
        place it stands at today, its fight; its name-plate kept for Brynja."""
        hd = self.d.get("heralds") or {}
        if self.pace == "rush" or len(self.lit) < int(hd.get("fires", 7)):
            return
        for hb, h in (hd.get("walk") or {}).items():
            if h["land"] != land or hb in self.heralds_down or not h.get("places"):
                continue
            if not must and not self.keepers_taken and self.rng.random() > HERALD_TAKEN:
                continue
            spot = min((self.rng.choice(h["places"]) for _ in range(2)), key=lambda q: dist(self.pos, q))   # the light seen from the way
            self.note("sight", "A white light walks %s: %s" % (land, h["name"]), goal=True)
            self.ready_for(spot, h["name"])
            self.go(spot, h["name"])
            self.spend(HERALD_FIGHT, side=True)
            self.heralds_down.append(hb)
            self.plates.add(hb)
            self.note("great", "Put down %s, a keeper of the Ninth; took the name-plate" % h["name"], milestone=True)

    def brynja(self, trip=False):
        """Brynja the skald (world/quests.gd keeper_<land>, lay1): from the seventh fire she asks at Hearthholm for the
        keepers' names; each plate is handed in to her there, and with all three she goes south to Gallowmere
        (world/heralds.gd) and tells the Lay of the Ninth. trip: go to her for it (before the ninth), hunting what heralds are left."""
        tales = self.folk().get("tales", {})
        walk = (self.d.get("heralds") or {}).get("walk") or {}
        if self.pace == "rush" or not walk or not all(tales.get(k, {}).get("ready") for k in KEEPER_TALES):
            return
        if len(self.lit) < int(tales[KEEPER_TALES[0]].get("fires", 7)):
            return
        here = dist(self.pos, self.person("brynja")) < 400
        if not here and not trip:
            return
        if self.keepers_taken is None:
            if not here:
                return
            take = self.rng.random() < KEEPER_TAKEN
            if take:
                self.go(self.person("brynja"), "brynja")   # (at Hearthholm: she goes south once all three plates are in)
                self.spend(TALK)
                self.note("talk", "Brynja the skald asked for the names of the ninth's three keepers", goal=True)
            self.keepers_taken = take
        if not self.keepers_taken:
            return
        if trip:
            for hb, h in walk.items():
                if hb not in self.heralds_down:
                    self.herald(h["land"], must=True)
        if self.plates or (len(self.heralds_down) == len(walk) and not self.lay):
            self.go(self.person("brynja"), "brynja")
        for hb in list(self.plates):
            self.plates.discard(hb)
            self.spend(TALK)
            title = tales[walk[hb]["tale"]]["title"]
            self.tales_done.add(title)
            self.note("tale", "Saw a tale through: %s (the name-plate hung on Brynja's post)" % title, milestone=True)
        if len(self.heralds_down) == len(walk) and not self.lay and tales.get("lay1", {}).get("ready"):
            self.go(self.person("brynja"), "brynja")   # (south now, at Gallowmere's gate)
            self.spend(TALK)
            self.lay = True
            self.note("talk", "Brynja made the Lay of the Ninth, and will stand on the lip", milestone=True)
            self.names_choice(tales.get("lay1", {}))

    def names_choice(self, lay):
        """The Lay's choice (0.40): the keepers' names stay at Corvin's gate in Gallowmere or go home to Hearthholm."""
        if not any(st.get("t") == "choose" for st in lay.get("steps", [])):
            return   # an older dump: no choice in the Lay
        where = "Gallowmere" if self.rng.random() < 0.5 else "Hearthholm"
        if where == "Gallowmere":
            self.go(self.person("corvin"), "corvin")
        self.spend(TALK)
        self.note("choose", "Said the keepers' names hang at %s" % where, goal=True)

    def still_star(self):
        """The Still Star at Lens Camp (world/still_star.gd): its next tale, if it is ready (fires, and the far goods'
        lands known); the first follows Corra's own."""
        if self.pace == "rush":
            return
        for sid in ("star1", "star2", "star3"):
            tl = self.folk().get("tales", {}).get(sid)
            if not tl or tl["title"] in self.tales_done:
                continue
            if sid == "star1" and "The Lamp-Mother's Captain" not in self.tales_done:
                return
            if not self.tale_ok(sid) or not self.tale(sid, must=sid != "star1"):
                return

    def far_tales(self, key):
        """A far land's two tales: its teller, the place (the nearest of its kind to them), back to whom it is for."""
        used = set()
        for title, who, kind, to, there in FAR_TALES.get(key, []):
            if self.rng.random() > TALE_TAKEN:
                return
            home = self.person(who)
            mine = [r for r in self.d["ruins"] if r["far"] == key and r["id"] not in used]
            if not mine:
                return
            pick = [r for r in mine if r["kind"] == kind] or mine
            r = min(pick, key=lambda r: dist(home, r["pos"]))
            used.add(r["id"])
            self.go(home, who)
            self.spend(TALK)
            self.go(r["pos"], title)
            self.spend(there if r["id"] not in self.done else 3.0, side=True)
            self.done.add(r["id"])
            self.found.add(r["id"])
            self.land_steps(key)
            self.go(self.person(to), to)
            self.spend(TALK)
            self.note("tale", "Saw a tale through: %s" % title, milestone=True)

    def person(self, who):
        walk = (self.d.get("heralds") or {}).get("walk") or {}
        if who == "brynja" and self.keepers_taken and walk and len(self.heralds_down) == len(walk) and not self.plates \
                and (self.d.get("heralds") or {}).get("south") and 8 not in self.lit:
            return self.d["heralds"]["south"]   # (0.47) gone south to Gallowmere once all three plates are home
        wf = self.d.get("wayfarer") or {}
        if who == wf.get("who") and wf.get("stops"):
            return wf["stops"][min(self.hob_stop, len(wf["stops"]) - 1)]
        p = self.d["people"].get(who)
        if p:
            return p
        return self.pos

    # -------------------------------------------------------------- the first hours (early9)
    def early9(self):
        """d["early9"] (Old Hal's measure, the camp on the way), or {} for an older dump; the bot's own state for it."""
        if not hasattr(self, "_e9"):
            self._e9 = {"pending": [], "shown": set(), "busy": False, "titles": None}
        return self.d.get("early9") or {}

    def smith_piece(self, piece):
        """A piece of iron made that Hal asked to see (from the first fire): kept to show him."""
        e9 = self.early9()
        if not e9 or self.pace == "rush":
            return
        want = [p for _, pieces in e9.get("smith", []) for p in pieces]
        if piece in want and piece not in self._e9["shown"] and piece not in self._e9["pending"]:
            self._e9["pending"].append(piece)

    def smith_show(self):
        """The pieces made, shown to Old Hal at the Kiln when the way is near it: a step each, his tales done."""
        e9 = self.early9()
        if not e9 or not self._e9["pending"] or self._e9["busy"]:
            return
        hal = self.person("hal")
        if dist(self.pos, hal) > SMITH_NEAR:
            return
        # A tale's pieces are shown once Hal has told it: the first from the first fire, the second from the second
        # and once the first is done
        told = [p for n, (title, pieces) in enumerate(e9["smith"]) if len(self.lit) > n and (n == 0 or e9["smith"][n - 1][0] in self.tales_done)
                for p in pieces]
        now = [p for p in self._e9["pending"] if p in told]
        if not now:
            return
        self._e9["busy"] = True
        back = list(self.pos)
        self.go(hal, [t for t, pieces in e9["smith"] if now[0] in pieces][0])   # (a tale's leg: no notice taken up on it)
        for piece in now:
            self._e9["pending"].remove(piece)
            self._e9["shown"].add(piece)
            self.spend(TALK)
            self.note("tale", "Showed Old Hal the %s (%s)" % ({"plate 2": "Scrap Plate", "plate 3": "Salt-crust Plate"}.get(piece, "first ward"),
                      [t for t, pieces in e9["smith"] if piece in pieces][0]), milestone=True)
        for title, pieces in e9["smith"]:
            if title not in self.tales_done and all(p in self._e9["shown"] for p in pieces):
                self.tales_done.add(title)
                self.note("tale", "Saw a tale through: %s" % title, milestone=True)
        self.go(back, "back on the way")
        self._e9["busy"] = False

    def early_way(self, b):
        """A second fire in hard ground: the camp on the way to it (a plain ruin of the near waste by the way, as
        world/quests.gd way_pick), broken first; Wren's word and pay had at the next pass home."""
        way = self.early9().get("way")
        if not way or self.pace == "rush" or self.tier_of(b["pos"]) < int(way["tier"]):
            return
        home = self.town_pos("cinderwick")
        vx, vy = b["pos"][0] - home[0], b["pos"][1] - home[1]
        ll = max(1.0, vx * vx + vy * vy)
        best, bd = None, float(way["off"])
        for r in self.d["ruins"]:
            if r["far"] or r.get("rare") or r["kind"] == "keep" or r.get("named") or int(r.get("tier", 9)) > int(way["camp_tier"]):
                continue
            t = ((r["pos"][0] - home[0]) * vx + (r["pos"][1] - home[1]) * vy) / ll
            if t < way["along"][0] or t > way["along"][1]:
                continue
            dd = dist(r["pos"], [home[0] + vx * t, home[1] + vy * t])
            if dd < bd:
                best, bd = r, dd
        if best is None or random.Random(int(b["i"]) * 7 + len(self.d["ruins"])).random() > TALE_TAKEN:
            return
        self.note("tale", "Took up %s: forms camped on the way to %s" % (way["title"], b["name"]), goal=True)
        self.ready_for(best["pos"], way["title"])
        self.go(best["pos"], way["title"])
        self.done.add(best["id"])
        self.found.add(best["id"])
        self.spend(CAMP_FIGHT + int(way["kills"]) * 1.0, side=True)
        self.note("fight", "Broke the forms' camp on the way to %s" % b["name"], milestone=True)
        self.spend(TALK)   # (Wren's word and pay, on the next pass by Cinderwick)
        self.tales_done.add(way["title"])
        self.note("tale", "Saw a tale through: %s" % way["title"], milestone=True)

    def tale_leg(self, why):
        """Whether a leg goes about a tale's step (a notice taken up waits till it is done: What Now, early9)."""
        self.early9()
        if self._e9["titles"] is None:
            ts = {t[0] for t in HOME_TALES} | {t[0] for t in ISLE_TALES} | {t[0] for v in FAR_TALES.values() for t in v}
            ts |= {tl.get("title") for tl in self.folk().get("tales", {}).values()}
            e9 = self.d.get("early9") or {}
            ts |= {t for t, _ in e9.get("smith", [])} | ({e9["way"]["title"]} if e9.get("way") else set())
            self._e9["titles"] = ts
        return bool(e9_why(why)) and e9_why(why) in self._e9["titles"]

    @staticmethod
    def daybooks(st):
        """The day-books a main step asks, whatever its shape: an items list ([id, n] or ids), item, key or give."""
        out = [k["book"] for k in st.get("keeps", []) if isinstance(k, dict) and k.get("book")]
        for k in ("items", "item", "key", "give", "need", "want"):
            v = st.get(k)
            for x in (v if isinstance(v, list) else [v]):
                x = x[0] if isinstance(x, list) and x else x
                if isinstance(x, str) and x.endswith("_daybook") and x not in out:
                    out.append(x)
        return out

    def recover_daybooks(self, st, books, nxt):
        """The Order keeps' step: each keep (one each in the salt, the marsh, the basalt) readied for, gone to,
        delved, its day-book taken; then back to whoever asked. No keeps in the world: nothing to do."""
        keeps = [r for r in self.d["ruins"] if r.get("kind") == "keep"]
        if not keeps:
            return
        want = [b[:-len("_daybook")] for b in books]
        todo = [r for r in keeps if r.get("land") in want] or keeps
        giver = st.get("who") or st.get("giver") or ""
        ways = {k.get("land"): k.get("way", "") for k in st.get("keeps", []) if isinstance(k, dict)}
        if "riddle" in [ways.get(r.get("land")) for r in todo]:
            # (early9) the Marsh Keep's riddle, answered at Ione's while she sends for the books
            self.spend(RIDDLE_TALK)
            self.note("talk", "Answered the dead's riddle: where the Marsh Keep's keeper hid her day-book", milestone=True)
        while todo:
            todo.sort(key=lambda r: dist(self.pos, r["pos"]))
            r = todo.pop(0)
            name = "the Order keep in the %s" % r.get("land", "waste")
            way = ways.get(r.get("land"), "")
            self.ready_for(r["pos"], name)
            self.go(r["pos"], name)
            if way == "delve":
                self.spend(KEEP_DELVE + KEEPER_FIGHT)
                self.note("fight", "Put down the last keeper of %s, in its cellar" % name, milestone=True)
            elif way == "riddle":
                self.spend(KEEP_SEARCH)
            elif way == "hold":
                self.wait_dark()
                self.spend(KEEP_HOLD)
                self.note("hold", "Kept the fire of %s through the night" % name, milestone=True)
            else:
                self.spend(KEEP_DELVE)
            self.done.add(r["id"])
            self.found.add(r["id"])
            self.note("keep", "The %s day-book, from %s" % (r.get("land", "?"), name), milestone=True)
        if not giver and not (nxt and nxt.get("t") == "talk"):
            giver = self.last_who
        if giver:
            self.go(self.person(giver), giver)
            self.spend(TALK)
            self.note("talk", "Brought the day-books to %s" % giver, goal=True)

    def play_ending(self):
        """The Ferryman's Way (world/quests.gd ferryway): Lena at Gallowmere; the Lake Stair by the ninth beacon;
        down, across with Lena, the hall held, the page."""
        lena = self.d["people"].get("ash_lena")
        b9 = [b for b in self.d["beacons"] if b["i"] == 8]
        g = self.town_pos("gallowmere")
        if not lena or not b9:
            self.note("end", "An ending", milestone=True)
            return
        self.ending_at = [self.t, None]
        self.go(lena, "Lena")
        self.spend(TALK)
        self.note("talk", "Lena will take the fellowship across: the Ferryman's Way", milestone=True)
        b = b9[0]["pos"]
        dd = max(1.0, dist(b, g))
        stair = [b[0] + (g[0] - b[0]) / dd * STAIR_FROM_B9, b[1] + (g[1] - b[1]) / dd * STAIR_FROM_B9]
        self.ready_for(stair, "the Tenth Hall")
        self.go(stair, "the Lake Stair")
        self.below = True
        self.spend(HALL_DOWN)
        self.note("hall", "Down the Lake Stair; crossed with the Ferryman's widow", milestone=True)
        self.spend(HALL_FIGHT)
        self.note("hall", "Held the Tenth Hall against what would not let them near the page", milestone=True)
        self.spend(PAGE_VOTE)
        self.note("end", "The page, and the vote: an ending", milestone=True)
        self.below = False
        self.ending_at[1] = self.t

    def play_road(self):
        main = self.d["main"]
        self.last_who = ""
        for n, st in enumerate(main):
            t = st["t"]
            nxt = main[n + 1] if n + 1 < len(main) else None
            books = self.daybooks(st)
            if t == "recover" and st.get("item") == LAST_ORDER:
                self.last_order(st)
            elif books or t in ("recover", "books"):
                self.recover_daybooks(st, books, nxt)
            elif t == "reach":
                self.go(st["pos"], st["at"])
                for s in self.d["settlements"]:
                    if s["k"] == st["at"]:
                        self.visit_town(s["k"], s["name"])
            elif t == "talk":
                self.go(self.person(st["who"]), st["who"])
                self.spend(TALK)
                for g in st.get("give", []):
                    self.items[g[0]] = self.items.get(g[0], 0) + int(g[1])
                self.note("talk", "Spoke with %s" % st["who"], goal=True)
                self.last_who = st["who"]
                if len(self.lit) >= 7 and self.pace != "rush":
                    self.brynja()       # at Hearthholm: the keepers' names
                    self.still_star()   # the far iron known: back to Lens Camp for the Star
                if len(self.lit) >= 8 and self.pace != "rush":
                    # Eight fires: a shore's teller in the town the road brings it to (Halvard, at Sigrun's hall) tells
                    # of its bowl, and a fellowship there keeps that trial now rather than sail back for it
                    for sh in self.d["shrines"]:
                        if sh.get("teller_pos") and dist(sh["teller_pos"], self.pos) < 400 and sh["land"] not in [x[0] for x in self.trials]:
                            self.trial(sh)
            elif t == "shores":
                self.three_shores(st)
            elif t == "kindle":
                self.kindle(int(st["beacon"]))
            elif t == "count":
                while len(self.lit) < int(st["n"]):
                    self.kindle(self.nearest_dark())
        self.sweep_todo("before the end")
        self.play_ending()

    def play_keeping(self):
        """After the ending (pace "full"): everything not yet done, nearest first."""
        left = [p for p in self.pois() if p[1] not in self.done and p[0] in ("town", "delve", "lair", "ruin", "rare")]
        while left:
            left.sort(key=lambda p: dist(self.pos, p[3]))
            kind, pid, name, at = left.pop(0)
            if pid in self.done:
                continue
            self.go(at, name)
            self.done.add(pid)
            if kind == "town":
                self.visit_town(pid, name)
            elif kind == "lair":
                self.fight_great(pid, name, must=True)
            else:
                self.take_in(kind, pid, name)

    # -------------------------------------------------------------- after the page (0.40, d["after"], world/afterward.gd)
    def play_after(self):
        """After the ending (pace "full"): the leftovers nearest first, as play_keeping does, with the keeping's own
        things in among them: the three epilogue tales (Lena's ferry, Ketil's lamp, Hob's Round by firelight), the
        towns' new houses (a stage raised every few dawns, each asking for timber, stone or cloth), the Night of the
        Fires at a lit beacon, the keeping's wanted notices (more per town), the keepsake shelf's sets laid at the base
        and the Fleet's at the Still Star's foot, and Brynja's verse for the delve finds. Older dumps: play_keeping."""
        a = self.d.get("after")
        if not a:
            return self.play_keeping()
        self.after_day0 = self.days_seen
        rules = self.d.get("wanted_rules")
        if rules:
            # The keeping's notices: each town puts up a few more (this bot's own copy of the rules)
            self.d = dict(self.d)
            self.d["wanted_rules"] = dict(rules, cap=int(rules.get("cap", 4)) + int(a.get("wanted", {}).get("extra", 0)))
        self.after_houses = {}       # town -> [stages raised, stages brought]
        self.after_turn = self.after_day0 + 1
        self.after_fires = set()
        self.after_sets = set()
        self.after_told = set()
        self.after_shelf = False
        self.after_tales = [[sid, 0] for sid, tl in a.get("tales", {}).items() if self.after_tale_ok(tl)]
        left = [p for p in self.pois() if p[1] not in self.done and p[0] in ("town", "delve", "lair", "ruin", "rare")]
        while True:
            self.after_tick()
            jobs = [("left", p, p[3]) for p in left if p[1] not in self.done]
            for tq in self.after_tales:
                jobs.append(("tale", tq, self.after_spot(tq)))
            for k, hs in self.after_houses.items():
                if hs[0] > hs[1] and dist(self.pos, self.town_pos(k)) < AFTER_HOUSE_NEAR:
                    jobs.append(("house", k, self.town_pos(k)))   # brought when the way passes near, not sailed for
            if not self.after_star_done() and self.after_star_ready():
                jobs.append(("star", None, self.after_star_pos()))
            if not any(j[0] != "house" for j in jobs):
                break   # the houses go on rising as long as the world does; the keeping is played till the rest is done
            job = min(jobs, key=lambda j: dist(self.pos, j[2]))
            kind, x, at = job
            if kind == "left":
                left.remove(x)
                k2, pid, name, at2 = x
                self.go(at2, name)
                self.done.add(pid)
                if k2 == "town":
                    self.visit_town(pid, name)
                elif k2 == "lair":
                    self.fight_great(pid, name, must=True)
                else:
                    self.take_in(k2, pid, name)
            elif kind == "tale":
                self.after_tale_step(x)
            elif kind == "house":
                self.after_house(x)
            elif kind == "star":
                self.go(at, "the Still Star")
                self.spend(TALK)
                self.after_sets.add("fleet")
                self.note("after", "Laid the Fleet's six keepsakes at the Still Star's foot: the grey ships come in", milestone=True)

    def after_tale_ok(self, tl):
        if not tl.get("ready"):
            return False
        for f in tl.get("after_all") or []:
            prev = self.folk().get("tales", {}).get(f[5:], {}).get("title") if f.startswith("done_") else None
            if prev and prev not in self.tales_done:
                return False
        return True

    def after_spot(self, tq):
        sid, i = tq
        tl = self.d["after"]["tales"][sid]
        st = tl["steps"][i]
        places = dict(self.folk().get("places", {}), **self.d["after"].get("places", {}))
        if st["t"] in ("talk", "gather"):
            return self.person(st["who"])
        if st.get("ruin"):
            return places.get(st["ruin"]) or (self.ruin_by.get(st["ruin"]) or {}).get("pos") or self.person(tl["giver"])
        if st.get("at"):
            return self.town_pos(st["at"])
        return self.person(tl["giver"])

    def after_tale_step(self, tq):
        """One step of an epilogue tale: there, and done (a gather is the goods brought, gathered over the evenings)."""
        sid, i = tq
        tl = self.d["after"]["tales"][sid]
        st = tl["steps"][i]
        if i == 0:
            self.go(self.person(tl["giver"]), tl["giver"])
            self.spend(TALK)
            self.note("tale", "Took up %s" % tl["title"], goal=True)
        spot = self.after_spot(tq)
        if st["t"] == "gather":
            self.spend(AFTER_GATHER, side=True)
        self.go(spot, tl["title"])
        if st["t"] == "watch":
            self.wait_dark()
            self.spend(WRECK_HOLD, side=True)
            self.note("tale", "%s: held the night" % tl["title"], milestone=True)
        elif st["t"] == "reach":
            self.spend(AFTER_STAND, side=True)
            self.note("tale", "%s: stood at %s" % (tl["title"], st.get("ruin", "the place")), milestone=True)
        else:
            self.spend(TALK)
            self.note("tale", "%s: %s" % (tl["title"], "brought the %s" % st["item"] if st["t"] == "gather" else "spoke with %s" % st["who"]),
                      milestone=st["t"] == "gather")
        tq[1] += 1
        if tq[1] >= len(tl["steps"]):
            self.after_tales.remove(tq)
            self.tales_done.add(tl["title"])
            self.note("tale", "Saw a tale through: %s" % tl["title"], milestone=True)

    def after_house(self, k):
        """A town's new house wants its stage's stuff: gathered on the way, brought in."""
        hs = self.after_houses[k]
        self.spend(AFTER_GATHER * 0.5, side=True)
        self.go(self.town_pos(k), k)
        self.spend(TALK)
        hs[1] = hs[0]
        self.note("after", "Brought what %s's new house wanted (stage %d)" % (k, hs[0]), milestone=True)

    def after_tick(self):
        """The keeping's turning: a town's house raised a stage every few dawns; the Night of the Fires kept at the
        nearest lit beacon; sets laid on the shelf at the base; Brynja's verse when she is near."""
        a = self.d["after"]
        every = int(a.get("rebuild_days", 2))
        stages = len(a.get("stages", [])) or 3
        while self.days_seen >= self.after_turn:
            known = [k for k in sorted(self.towns_visited) if self.after_houses.get(k, [0, 0])[0] < stages]
            if known:
                start = self.d["start"]
                k = min(known, key=lambda x: (self.after_houses.get(x, [0, 0])[0], dist(self.town_pos(x), start)))
                self.after_houses.setdefault(k, [0, 0])[0] += 1
            self.after_turn += every
        fe = int(a.get("fire_every", 6))
        d = self.days_seen + 1   # the game counts days from one
        dark = self.t % DAY >= DAY - NIGHT
        since = self.days_seen - self.after_day0
        if dark and since > 0 and since % fe == 0 and (d - 1) % 5 != 0 and d not in self.after_fires and self.lit:
            self.after_fires.add(d)
            b = min((x for x in self.d["beacons"] if x["i"] in self.lit), key=lambda x: dist(self.pos, x["pos"]), default=None)
            if b and dist(self.pos, b["pos"]) < AFTER_FIRE_NEAR:
                self.go(b["pos"], "the Night of the Fires")
                self.spend(AFTER_FIRE, side=True)
                self.note("after", "The Night of the Fires at %s" % b["name"], milestone=True)
        # The shelf, at the base at an evening's start (here: whenever a set has come whole)
        for k in self.after_whole():
            if not self.after_shelf:
                self.after_shelf = True
                self.spend(AFTER_SHELF, side=True)
                self.note("build", "Built a keepsake shelf at the base", milestone=True)
            self.after_sets.add(k)
            self.spend(2.0, side=True)
            self.note("after", "Laid out a set on the keepsake shelf: %s" % a["sets"][k]["name"], milestone=True)
            if "all" not in self.after_sets and all(x in self.after_sets for x in a["sets"]):
                self.after_sets.add("all")
                self.note("renown", "Every named find laid out: a step of renown", milestone=True)
        # Brynja hears the delve finds
        new = [r for r in self.after_delves() if r not in self.after_told]
        if new and dist(self.pos, self.person("brynja")) < AFTER_BRYNJA_NEAR:
            self.go(self.person("brynja"), "Brynja")
            self.spend(TALK)
            self.after_told.update(new)
            self.note("after", "Brynja put %d delve find%s in her verse" % (len(new), "" if len(new) == 1 else "s"), milestone=True)

    def after_delves(self):
        return [x for x in self.found if (self.ruin_by.get(x) or {}).get("far") and
                FAR_DELVES.get(self.ruin_by[x]["far"]) == self.ruin_by[x]["kind"]]

    def after_whole(self):
        """The shelf's sets the fellowship could lay out whole now (not the Fleet's: that is the Star's)."""
        out = []
        delves = self.after_delves()
        for k, sd in self.d["after"]["sets"].items():
            if k in self.after_sets or sd.get("star"):
                continue
            if k == "round":
                ok = all(x in self.rares for x in self.ruin_by if self.ruin_by[x].get("rare") and self.ruin_by[x].get("home"))
            elif k == "sea":
                ok = sum(1 for x in self.sea4_rares if isinstance(x, str)) >= len(sd["items"])
            else:
                rares = [x for x in self.ruin_by if self.ruin_by[x].get("rare") and self.ruin_by[x].get("far") == k]
                need = len(self.d["after"].get("delve", {}).get(k, []))
                ok = bool(rares) and all(x in self.rares for x in rares) and sum(1 for x in delves if self.ruin_by[x]["far"] == k) >= need
            if ok:
                out.append(k)
        return out

    def after_star_ready(self):
        return self.fleet_found >= 6 and "The First Night of the Star" in self.tales_done and self.after_star_pos() is not None

    def after_star_done(self):
        return "fleet" in self.after_sets

    def after_star_pos(self):
        return self.folk().get("places", {}).get("star_site") or self.d["people"].get("corra")


def after_measure(bot):
    """Evenings after the page: how many, and how many thin (under three milestones)."""
    if not bot.ending_at or not bot.ending_at[1]:
        return None
    ms = [e["t"] for e in bot.log if e["milestone"]]
    a = int(bot.ending_at[1] // SESSION) + 1
    n = int(math.ceil(bot.t / SESSION))
    ev = [sum(1 for t in ms if s * SESSION <= t < (s + 1) * SESSION) for s in range(a, n)]
    return {"evenings": len(ev), "thin": sum(1 for x in ev if x < 3), "hours": round((bot.t - bot.ending_at[1]) / 60, 1),
            "tales": sum(1 for e in bot.log if e["kind"] == "tale" and e["milestone"] and e["text"].startswith("Saw a tale through") and e["t"] > bot.ending_at[1]),
            "after": sum(1 for e in bot.log if e["kind"] == "after")}


# After the page (0.40): minutes for the keeping's own things (world/afterward.gd)
AFTER_GATHER = 8.0       # an epilogue tale's or a new house's goods, gathered over the evening (wood, tar, stone, cloth, oil)
AFTER_STAND = 2.0        # Hob's stations, stood at a while
AFTER_FIRE = 6.0         # the Night of the Fires: up to a lit beacon with the town's folk till the lanterns are up
AFTER_FIRE_NEAR = 1500.0  # ... a fellowship goes if a lit beacon is this near when dark comes
AFTER_SHELF = 6.0        # the keepsake shelf built at the base (wood, stone, cloth)
AFTER_BRYNJA_NEAR = 1200.0  # delve finds shown to Brynja when the way passes near her
AFTER_HOUSE_NEAR = 1000.0   # a town's new house is brought what it wants when the way passes this near


# ------------------------------------------------------------------ the measures
def measure(bot):
    log = bot.log
    beacons = [e for e in log if e["kind"] == "beacon"]
    goals = [0.0] + [e["t"] for e in log if e["goal"]] + [bot.t]
    gaps = [(goals[i + 1] - goals[i], goals[i]) for i in range(len(goals) - 1)]
    longest = max(gaps)
    ms = [e for e in log if e["milestone"]]
    sessions = []
    n = int(math.ceil(bot.t / SESSION))
    for s in range(n):
        a, b = s * SESSION, (s + 1) * SESSION
        sessions.append(sum(1 for e in ms if a <= e["t"] < b))
    return {
        "hours": round(bot.t / 60, 1),
        "travel_hours": round(bot.travel_min / 60, 1),
        "side_hours": round(bot.side_min / 60, 1),
        "gear_hours": round(bot.gear_min / 60, 1),
        "beacons": [[i + 1, round(e["t"] / 60, 1), ARC_BEACON[i + 1], e["text"]] for i, e in enumerate(beacons)],
        "longest_no_goal_min": round(bot.driest[0], 1),
        "longest_at_hour": round(bot.driest[1] / 60, 1),
        "longest_where": bot.driest[2],
        "gaps_over_10": len(bot.dry_runs),
        "dry_runs": sorted(bot.dry_runs, reverse=True)[:12],
        "milestones": len(ms),
        "evenings": len(sessions),
        "milestones_per_evening_min": min(sessions) if sessions else 0,
        "evenings_under_3": sum(1 for x in sessions if x < 3),
        "evening_milestones": sessions,
        "thin_at_h": [round(i * SESSION / 60, 1) for i, x in enumerate(sessions) if x < 3],
        "levels": {"30": bot.level_at.get(30), "31": bot.level_at.get(31), "42": bot.level_at.get(42), "50": bot.level_at.get(50), "top": bot.level},
        "renown": {str(k): v for k, v in sorted(bot.renown_at.items())},
        "trials_h": bot.trials,
        "rares": sum(1 for x in bot.rares if isinstance(x, str)),
        "hamlets": len(bot.hamlets),
        "far_hunts": len(bot.hunts),
        "far_parts": bot.parts,
        "rungs": sorted(bot.rungs),
        "far_errands": bot.far_errands,
        "first_great_h": next((round(e["t"] / 60, 1) for e in log if e["kind"] == "great"), None),
        "towns": len(bot.towns_visited),
        "greats": len(bot.great),
        "delves": sum(1 for e in log if e["kind"] == "delve"),
        "lands": sorted(bot.lands),
        "ending_min": round(bot.ending_at[1] - bot.ending_at[0], 1) if bot.ending_at and bot.ending_at[1] else None,
        "ending_h": [round(x / 60, 1) for x in bot.ending_at] if bot.ending_at and bot.ending_at[1] else None,
        "keeps_h": [round(e["t"] / 60, 1) for e in log if e["kind"] == "keep"],
        "settlers": bot.settlers,
        "pleas": sum(1 for e in log if e["kind"] == "plea"),
        "isle_tales": sum(1 for e in log if e["kind"] == "tale" and e["milestone"] and "(" in e["text"]),
        "fleet": bot.fleet_found,
        "lights": len(bot.houses_lit),
        "longboat": bot.longboat,
        "wanted": bot.wanted_done,
        "wanted_ways": dict(bot.wanted_ways),
        "ruin_events": dict(sorted(bot.ruin_events.items())),
        "way": [len(bot.stones), bot.way_used],
        "festivals": bot.fests,
        "home_rares": sorted(x for x in bot.rares if isinstance(x, str) and bot.ruin_by.get(x, {}).get("home")),
        "home_rares_h": [round(e["t"] / 60, 1) for e in log if e["kind"] == "rare" and e["milestone"] and
                         any(bot.ruin_by.get(x, {}).get("home") and bot.ruin_by[x].get("name", "") in e["text"] for x in bot.ruin_by)],
        "hob": [round(e["t"] / 60, 1) for e in log if e["kind"] == "tale" and any(n in e["text"] for n in ("A Bead Short", "The Night at the White Choir", "The Last Station"))],
        "last_order_h": next((round(e["t"] / 60, 1) for e in log if e["kind"] == "key" and "last order" in e["text"]), None),
        "welcome": bot.welcomed,
        "sea4_events": dict(bot.sea4_won),
        "sea4_rares": sum(1 for x in bot.sea4_rares if isinstance(x, str)),
        "sea4_tale": bot.sea4_vane,
        "h50_70": sum(1 for e in ms if 3000 <= e["t"] < 4200),
        "night_themes": dict(sorted(bot.night_themes.items(), key=lambda x: -x[1])),
    }


def fake_keeps(d):
    """Stand-ins for the Order keeps' step (being added to the game): in each of the salt, the marsh and the basalt,
    the home ruin farthest from the start becomes a keep, and the step goes in after the fourth fire."""
    d["ruins"] = [r for r in d["ruins"] if r.get("kind") != "keep"]
    added = []
    for land in ("salt", "marsh", "basalt"):
        home = [r for r in d["ruins"] if not r["far"] and r.get("land") == land and not r["id"].startswith(("isle_", "wreck_"))]
        if not home:
            continue
        r = max(home, key=lambda r: dist(r["pos"], d["start"]))
        d["ruins"].append({"id": "keep_" + land, "kind": "keep", "land": land, "pos": list(r["pos"]), "far": "", "delve": True, "story": True})
        added.append(land + "_daybook")
    step = {"t": "recover", "items": [[b, 1] for b in added], "who": "", "at": "", "beacon": -1, "give": [], "key": "", "n": 0,
            "text": "Bring the day-books of the three Order keeps."}
    main = [st for st in d["main"] if not Bot.daybooks(st)]
    at = next((i for i, st in enumerate(main) if st["t"] == "count" and int(st["n"]) == 4), None)
    if at is not None and added:
        main.insert(at + 1, step)
    d["main"] = main


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("world")
    ap.add_argument("--pace", default="all")
    ap.add_argument("--json")
    ap.add_argument("--log")
    ap.add_argument("--seeds", type=int, default=5)
    ap.add_argument("--fake-keeps", action="store_true", help="add stand-in Order keeps and their day-book step")
    a = ap.parse_args()
    d = json.load(open(a.world))
    if a.fake_keeps:
        fake_keeps(d)
    w = World(d)
    out = {}
    for pace in (["rush", "normal", "full"] if a.pace == "all" else [a.pace]):
        runs = []
        for seed in range(1, a.seeds + 1):
            bot = Bot(w, pace, seed)
            bot.play_road()
            if pace == "full":
                bot.play_after()   # (0.40) the leftovers and the keeping's own things; play_keeping on older dumps
            runs.append((measure(bot), bot))
        runs.sort(key=lambda r: r[0]["hours"])
        m, bot = runs[len(runs) // 2]   # the middle run
        m["hours_range"] = [runs[0][0]["hours"], runs[-1][0]["hours"]]
        out[pace] = m
        print("ROADBOT pace=%s hours=%.1f (%.1f-%.1f) travel=%.1f side=%.1f gear=%.1f longest_no_goal=%.1fmin@%.1fh gaps>10=%d milestones=%d evenings=%d min/evening=%d under3=%d first_great=%sh towns=%d greats=%d delves=%d" % (
            pace, m["hours"], m["hours_range"][0], m["hours_range"][1], m["travel_hours"], m["side_hours"], m["gear_hours"], m["longest_no_goal_min"], m["longest_at_hour"],
            m["gaps_over_10"], m["milestones"], m["evenings"], m["milestones_per_evening_min"], m["evenings_under_3"], m["first_great_h"], m["towns"], m["greats"], m["delves"]))
        print("ROADBOT %s beacons: %s" % (pace, " ".join("%d@%.1fh(<=%d)" % (b[0], b[1], b[2]) for b in m["beacons"])))
        print("ROADBOT %s ending=%smin (road done %sh, page %sh) keeps=%s settlers=%d pleas=%d isle_tales=%d fleet=%d lights=%d longboat=%s wanted=%d stones/steps=%s festivals=%d" % (
            pace, m["ending_min"], *(m["ending_h"] or [None, None]), m["keeps_h"], m["settlers"], m["pleas"], m["isle_tales"],
            m["fleet"], m["lights"], m["longboat"], m["wanted"], m["way"], m["festivals"]))
        print("ROADBOT %s far: level30=%sh level31=%sh level42=%sh level50=%sh top=%s renown=%s trials=%s rares=%d hamlets=%d hunts=%d parts=%d rungs=%s far_errands=%d thin_at=%s" % (
            pace, m["levels"]["30"], m["levels"]["31"], m["levels"]["42"], m["levels"]["50"], m["levels"]["top"], m["renown"], m["trials_h"], m["rares"], m["hamlets"], m["far_hunts"],
            len(m["far_parts"]), m["rungs"], m["far_errands"], m["thin_at_h"]))
        print("ROADBOT %s road4: last_order=%sh home_rares=%d at=%s hob=%s welcome=%s renown2=%sh renown8=%sh" % (
            pace, m["last_order_h"], len(m["home_rares"]), m["home_rares_h"], m["hob"], m["welcome"], m["renown"].get("2"), m["renown"].get("8")))
        print("ROADBOT %s open sea: events=%s rares=%d ferry_tale=%s milestones_h50-70=%d" % (
            pace, m["sea4_events"], m["sea4_rares"], m["sea4_tale"], m["h50_70"]))
        print("ROADBOT %s review3: wanted_ways=%s ruin_events=%s" % (pace, m["wanted_ways"], m["ruin_events"]))
        print("ROADBOT %s nights: %s" % (pace, ", ".join("%s %d" % (k, v) for k, v in m["night_themes"].items()) or "none in the dump"))
        am = after_measure(bot)
        if am and pace == "full":
            print("ROADBOT %s after the page: hours=%s evenings=%d thin=%d tales=%d keeping=%d" % (
                pace, am["hours"], am["evenings"], am["thin"], am["tales"], am["after"]))
        if a.log and pace == "normal":
            with open(a.log, "w") as f:
                for e in bot.log:
                    f.write("%7.1f  %-7s %s%s\n" % (e["t"], e["kind"], e["text"], "  *" if e["milestone"] else ""))
    if a.json:
        json.dump(out, open(a.json, "w"), indent=1)


if __name__ == "__main__":
    main()
