# Brelm quest / activity inventory

Read-only survey of `/home/user/speeb-game` (Godot 4.3, GDScript). Every file:line points into that tree. Nothing in the repo was changed.

## 0. Summary counts

| Kind | Count | Where defined | Repeatable? |
|---|---|---|---|
| Main quest ("The Dead Beacons") | 1 quest, 23 steps | world/quests.gd:35-91 | no |
| Authored tales (STORIES) | 54 | world/quests.gd:93-616 | no (each told once; `story_<id>` key) |
| - home-waste tales | 9 (wagon, piet, seal, archive, caravans, smith1, smith2, way2, well) | quests.gd:94-174 | no |
| - town chains to the near isles | 11 (ferry1-3, ferryway, olives, keep, seairon, saga, moss, lens, coal) | quests.gd:175-263 | no |
| - far-land tales | 13 (frost1/2, quiet1/2, domes1/2, sun1/2, steppe1/2, corra1, skald1, sabri1) | quests.gd:266-416 | no |
| - near-isle folk | 4 (croft1, cove1, cove2, stilts1) | quests.gd:350-388 | no |
| - Hob's Round | 4 (round1-3, round4 after the ending) | quests.gd:418-440, 605 | no |
| - open sea | 1 (ronja1) | quests.gd:443 | no |
| - Still Star | 3 (star1-3) | quests.gd:454-482 | no |
| - Ninth's keepers + Lay | 4 (keeper_frost/sun/steppe, lay1) | quests.gd:484-524 | no |
| - shrine-bowl tales | 3 (bowl_frost/sun/steppe) | quests.gd:526-580 | no (the bowl itself can be kept again for a new coal) |
| - after the page | 2 (lena_ferry, ketil_home) (+round4 above) | quests.gd:583-604 | no |
| Random town errands | 8 templates (9 weighted picks: gather x2, hunt, recover, deliver, scout, nest, watch, find) | quests.gd:1667-1761 | **yes, endless**: 3 offers per town x 17 towns, rerolled each dawn (half fade), quests.gd:1482-1494 |
| Settler favours | 5 (salter, hunter, scavenger, woodcutter, keeper) | quests.gd:619-635 | once per trade per world |
| Wanted notices (named champion hunts) | up to 4 per town (CAP) + 3 more after the page (KEEP_CAP) = up to 119 over 17 towns | world/wanted.gd:13-46 | yes, capped |
| Roaming events | 14 kinds (caravan, star, cache, swarm, camp, convoy, geysers, lightsout, hatches, herd, dustwall, crew, mirror, thieves) | world/events.gd:9-24 | **yes, endless** (every 300-540 s, events.gd:7) |
| Sea events | 4 (ghostlight, whales, sinking, flotsam) | world/open_sea.gd:21-38 | yes, every 1200-1800 s at sea |
| Ruin happenings | 3 (squatter, wired cache, nest) | world/ruin_events.gd:17-22 | yes (rolled once a day per ruin) |
| Road pleas (town safety) | 8 flavours, all "put down a band out on the road" | world/wasteland.gd:23039-23070 | yes (one per land per 7 days) |
| Rare places | 14 land (7 guard, 7 rite) + 3 sea (1 guard, 2 rite) | world/rares.gd:12-80, world/open_sea.gd:55-69 | once each |
| Great ones (lairs) | 11 + the Voice Below | scripts/enemy.gd:398-412 | once each; "walk abroad" again in the keeping (wasteland.gd:2676) |
| Delves (far) | 13 (barrow 3, archive 2, bunker 2, kurgan 3, cistern 3) | wasteland.gd:1066 | once (named find) |
| Deep vaults | one under every sealed vault | world/vaults.gd:1-5 | yes, refill after 3 days |
| Kraken-Bell | 1 | world/kraken.gd:1-5 | yes, back after 3 days |
| Drowned Fleet ships | 6 keepsakes | world/deep.gd:1-5 | met on calm nights |
| Order keeps (day-books) | 3, each its own way (keeper fight, riddle, night hold) | quests.gd:764-990 | no (part of main) |
| Shrine-bowl trials | 3 (hold, carry, chase) | world/bowls.gd, world/trials.gd:1-10 | bowl can be kept again for another coal |
| Lighthouses | 10 on 5 lanes, each lane with a twist | world/lights.gd:1-10 | once each |
| Beacon vigils | 9 | wasteland.gd:2407-2461, world/vigils.gd | once each (Second Vow: tending) |
| Festivals | 4 seasonal kinds (Naming Day, Long Day games, Lantern Night, Hearth Feast) | world/festivals.gd:27-40 | yes, each season |
| Great raid / night themes | every 7th night; ~10 night themes | wasteland.gd:4033, 8829 | yes |
| Endings side-paths | Ruth of the Unlit (put out a beacon); 9 journal leaves + 6 Tenth Page leaves | world/endings.gd:1-8 | once |
| After the page | keepsake shelf sets, town rebuilding (every 2 days), Night of the Fires (every 6 days) | world/afterward.gd:1-20, 76-95 | yes |
| Completion | surveys per far land, bestiary/map quarters, isle traces (16), lost books | wasteland.gd:2718, 4794; isle_life.gd:560 | once |

## 1. How quest steps are represented

A quest is a Dictionary `{id, title, giver, at, steps: [step...], stage, have, state, reward}`. `stage` indexes `steps`. `have` is the kill counter for the current step. `state` is offered, active or done. The host owns all quests (`Net.authority()`), and every pilgrim of the fellowship shares them (quests.gd:1-4, 1816-1843). A step is a dict whose `t` is its type. It also has `text` (the HUD line) and can carry `give`, `flag`, `reveal`, `take`, `ask`/`say` (dialogue), `shows`, `with`, `leave`, `beast` and `key`.

Moving on: `ask_advance` (a client asks) goes to `_rq_qadvance`, then to `advance()` on the host (quests.gd:1386-1412), then to `step_done()` on every machine, which hands out `give`, flags, choice branches and reveals (quests.gd:1415-1454). `_finish` sets `done_<story>` (quests.gd:1457). Tales are offered when their gates pass: `after`, `after_all`, `fires`, `lane`, a hamlet being placed, `tale_ready` (quests.gd:1508-1537). Players can hold at most 6 side quests at once (MAX_ACTIVE, quests.gd:6, 1823-1829). **There is no abandon or cancel anywhere in the game code.** Only the debug tests erase quests.

### Step vocabulary (16 types) and how each completes

| t | Completes when | Code |
|---|---|---|
| reach | A "move" event comes within 25 m of the ruin (40 m for a town `at`; 3D inside the Hall). `with`: the escorted NPC must be beside you. `leave`: an item is taken from the pack | quests.gd:1287-1299, 1426-1429 |
| talk | A dialogue option with `who`. `take` [item,n] must be in the talker's own pack. `shows`: one of the listed items must be carried or worn | quests.gd:1965-1970, 1987-2004 |
| kindle | A "lit" event for that beacon. A tale's kindle passes on its own if that beacon is already lit | quests.gd:1307-1310, 1893 |
| count | lit.size() >= n (main only). `key` = what a fouled bowl wants | quests.gd:1309, 1888 |
| books | Three keep day-books handed in one by one (Salt Keep keeper fight / Marsh riddle / Basalt night hold of 8). Passes if the world has no keeps | quests.gd:722-990, 1885 |
| shores | All three Far Shores set foot on or sailed near (SHORE_SEA), or a heart in the pack, or 8 lit | quests.gd:1089-1130, 1286-1290, 1887 |
| recover | The item shows up in someone's pack. The crate gives it once per quest stage (`cached_<stage>`) | quests.gd:1361-1384, 1929-1945 |
| kill | Kills within 70 m of the target. `beast`: only that one creature's fall counts (passes if `tale_felled_<beast>` is set). A host spawner keeps forms coming while you are near | quests.gd:1272-1281, 1891; wasteland.gd:9474-9497 |
| nest | A Nest object (260 hp, spawns swarm/rusher/spider every 14 s) is destroyed | quests.gd:1852; wasteland.gd:11489-11575 |
| gather | A talk option once inv >= n. Takes them | quests.gd:1967-1969 |
| deliver | The item is handed over at accept (`hands`, to the accepting peer only), then a talk option with the recipient | quests.gd:1970-1972, 1838 |
| watch | Kills at night within 50 m (ruin) or 90 m (town). Advances **at dawn** if have >= n. `have` is not reset when the dawn comes short | quests.gd:1282-1285, 1320-1326, 1354 |
| choose | Pick one of `opts` (each is a different NPC). Branch flag, give and rep | quests.gd:1952-1958, 2007-2027, 1430-1436 |
| trial | A "bowl" event for that land (the WBowls/WTrials set piece). Passes if `trial_<land>` is already set | quests.gd:1312-1317, 1889 |
| page | The Tenth Hall's page (WHall) | quests.gd:208, 1022 |
| find | Speak with a lost NPC spawned at the ruin | quests.gd:1856; wasteland.gd:11585-11604 |

("cand" in scripts/tunnel.gd:235 is a network message, not a quest step.)

### Step-type counts

Authored data (MAIN + 54 STORIES = 55 quests, 179 steps):

| Step | Count | Share |
|---|---|---|
| talk | 67 | 37% |
| reach | 32 | 18% |
| recover | 31 | 17% |
| kill | 15 (5 of them single-boss `beast`) | 8% |
| gather | 6 | 3% |
| watch | 6 | 3% |
| count | 5 (main) | 3% |
| choose | 5 | 3% |
| kindle | 3 | 2% |
| nest | 3 | 2% |
| trial | 3 | 2% |
| books, shores, page | 1 each | |
| deliver, find | 0 authored (random errands only) | |

Random-errand templates (quests.gd:1676): gather 2/9, hunt(kill) 1/9, recover 1/9, deliver 1/9, scout(reach) 1/9, nest 1/9, watch 1/9, find 1/9. Every one except gather and deliver ends in a "Return to X" talk.

So **reach + recover + talk is 72% of all authored steps**. Kill (incl. watch) is 12%. The verbs that are not "walk/search/talk/shoot" (choose, trial, books, shores, page, escort `with`, show `shows`, leave) add up to about 9% of steps.

## 2. Full per-quest inventory (MAIN + STORIES)

Format: steps as `t(n)`. "boss" = a `beast` kill (one named creature). Rewards are salt, items and standing (rep).

| id | title | giver @ town | defined | steps | gates | notes | reward |
|---|---|---|---|---|---|---|---|
| main | The Dead Beacons | maud @ cinderwick | quests.gd:35 | reach > talk > kindle > talk > talk > count(4) > talk > books > talk > talk > count(5) > talk > count(6) > talk > count(7) > talk > shores > count(8) > recover > talk > talk > kindle > talk | - | choice: none (heart: pick 1 of 3 great ones); set pieces: 9 beacon vigils, fouled-bowl keys, Voice Below at lip; co-op: ember run, second front (5+), breath broken by someone in the light | (per step gives) |
| wagon | The Gully Wagon | tobin @ cinderwick | quests.gd:94 | reach > recover > talk | - | - | 40 salt, [[hatchet, 1]], rep 2 |
| piet | Piet's Jar | ysolde @ kiln | quests.gd:102 | reach > nest > recover > talk | - | nest | 60 salt, [[salve, 2]], rep 3 |
| seal | The Inward Seal | ione @ mourners | quests.gd:111 | reach > kill(8) > recover > talk | - | chest wants pry bar | 50 salt, [[beacon_oil, 1]], rep 3 |
| archive | The Archive Tower | hesk_marro @ hesk | quests.gd:120 | reach > recover > talk | - | reveals beacons on map | 80 salt, [[coin, 4]], rep 2 |
| caravans | The Salt-Pan Caravans | wren @ cinderwick | quests.gd:128 | kill(10) > talk | - | - | 30 salt, [[shells, 40], [bandage, 2]], rep 2 |
| smith1 | The Smith's Measure | hal @ kiln | quests.gd:137 | talk > talk | fires=1 | craft & show (shows) | 40 salt, [[fittings_fine, 1], [red_iron, 3]], rep 2 |
| smith2 | Salt in the Iron | hal @ kiln | quests.gd:149 | talk | after=done_smith1, fires=2 | craft & show; heap guarded | 60 salt, [[fittings_storied, 1], [tempered, 2]], rep 3 |
| way2 | The Camp on the Way | wren @ cinderwick | quests.gd:160 | reach > kill(8) > talk | way=true | procedural camp on way to 2nd fire | 40 salt, [[red_iron, 4], [bandage, 2]], rep 2 |
| well | What Turns at the Bottom | benedek @ lanternwell | quests.gd:168 | gather(10) | after=oilcraft | pure gather | 20 salt, [[beacon_oil, 2]], rep 2 |
| ferry1 | The Last Crossing | ash_lena @ gallowmere | quests.gd:175 | recover > talk | - | isle wreck fetch | 60 salt, [[cloth, 6], [wood, 20]], rep 2 |
| ferry2 | The Bell on the Fen | ash_lena @ gallowmere | quests.gd:182 | kill(8) > recover > talk | after=done_ferry1 | - | 80 salt, [[bandage, 3]], rep 3 |
| ferry3 | What the Ferryman Saw | ash_lena @ gallowmere | quests.gd:190 | reach > kill(10) > recover > talk | after=done_ferry2 | chest wants pry bar | 150 salt, [[coin, 6]], rep 4 |
| ferryway | The Ferryman's Way | ash_lena @ gallowmere | quests.gd:200 | talk > reach > reach > kill(12) > page | after=done_main | set piece: Lake Stair, boat crossing, Tenth Hall, page = ending vote (co-op vote) | 200 salt, [[coin, 10]], rep 5 |
| olives | Salt for Olives | orla @ hesk | quests.gd:210 | recover > talk | - | isle wreck fetch | 70 salt, [[stew, 2]], rep 2 |
| keep | The Garrison of the Old Keep | orla @ hesk | quests.gd:217 | reach > kill(10) > recover > talk | after=done_olives | - | 120 salt, [[coin, 4]], rep 3 |
| seairon | Iron from the Sea | hal @ kiln | quests.gd:226 | recover > talk | - | isle wreck fetch | 60 salt, [[scrap, 20], [prybar, 1]], rep 2 |
| saga | Names on the Stones | ione @ mourners | quests.gd:233 | reach > kill(8) > recover > talk | after=done_seal | - | 90 salt, [[beacon_oil, 1]], rep 3 |
| moss | The Fen Cure | tamsin @ saltreach | quests.gd:242 | recover > talk | - | isle wreck fetch | 50 salt, [[salve, 3], [bandage, 3]], rep 2 |
| lens | A Lamp Across the Water | aud @ lastlight | quests.gd:249 | recover > talk | - | isle keep fetch | 100 salt, [[oil, 4]], rep 3 |
| coal | The Coal Ship | gorm @ emberhollow | quests.gd:256 | recover > talk | - | isle wreck fetch | 90 salt, [[coin, 3], [torchwood, 4]], rep 3 |
| frost1 | The Law-Staff | sigrun @ hearthholm | quests.gd:266 | reach > recover > talk | , pick | procedural place | 80 salt, [[ice_iron, 3]], rep 3 |
| frost2 | The Oath-Ring | eydis @ rimefold | quests.gd:274 | reach > recover > talk | after=done_frost1, pick | delve (barrow) | 120 salt, [[fittings_storied, 1], [coin, 4]], rep 4 |
| quiet1 | Stored Light | wenna @ lenscamp | quests.gd:282 | reach > recover > talk | , pick | delve (archive) | 80 salt, [[lens_glass, 3]], rep 3 |
| quiet2 | The Teacher's Loupe | teodor @ lenscamp | quests.gd:290 | reach > nest > recover > talk | after=done_quiet1, pick | nest | 120 salt, [[fittings_storied, 1], [coin, 4]], rep 4 |
| domes1 | Dren's Pay Roll | brann @ hatchpost | quests.gd:299 | reach > recover > talk | , pick | delve (bunker) | 80 salt, [[dome_steel, 3]], rep 3 |
| domes2 | The Gun-Layer's Book | mira @ hatchpost | quests.gd:307 | reach > recover > talk | after=done_domes1, pick | - | 120 salt, [[fittings_storied, 1], [coin, 4]], rep 4 |
| sun1 | Twelve Bells | asha @ hanging | quests.gd:315 | reach > recover > talk | , pick | - | 80 salt, [[sunglass, 3]], rep 3 |
| sun2 | The Singing Cistern | tobiah @ hanging | quests.gd:323 | reach > nest > recover > talk | after=done_sun1, pick | nest; delve (cistern); turn-in at other town | 120 salt, [[fittings_storied, 1], [coin, 4]], rep 4 |
| steppe1 | Kestrel's Father | kestrel @ stillwater | quests.gd:332 | reach > recover > talk | , pick | - | 80 salt, [[steppe_horn, 3]], rep 3 |
| steppe2 | The Stolen Bell | doran @ hornring | quests.gd:340 | reach > recover > talk | after=done_steppe1, pick | delve (kurgan) | 120 salt, [[fittings_storied, 1], [coin, 4]], rep 4 |
| croft1 | The Mainland | solveig @ croft | quests.gd:350 | reach +escort > talk > talk | - | escort Ketil by boat; letter relay | 80 salt, [[oil, 6], [fittings_fine, 1]], rep 2 |
| cove1 | The Wages of the Drowned | nell @ cove | quests.gd:359 | reach > watch(8) > talk | - | night hold at wreck | 70 salt, [[scrap, 20], [cloth, 6], [coin, 3]], rep 2 |
| cove2 | The Olive Ship's Book | gaffer @ cove | quests.gd:367 | recover > choose | after=done_cove1 | CHOICE burn/tell (letter arrives at dawn) | 60 salt, [], rep 2 |
| stilts1 | Old Mossback | osk @ stilts | quests.gd:381 | kill(1 boss) > talk | - | boss from boat (Old Mossback) | 90 salt, [[salve, 4], [fittings_storied, 1]], rep 2 |
| corra1 | The Lamp-Mother's Captain | corra @ lenscamp | quests.gd:389 | reach > kill(1 boss) > recover > talk | lane=quiet | boss (drowned captain); lane-gated | 110 salt, [[lens_glass, 3], [fittings_storied, 1]], rep 3 |
| skald1 | The Burnt Hall | brynja @ hearthholm | quests.gd:398 | reach > kill(8) > recover > talk | , pick | - | 100 salt, [[ice_iron, 3], [fittings_storied, 1]], rep 3 |
| sabri1 | The Mirror-Fire by Night | sabri @ hanging | quests.gd:407 | watch(10) > talk | - | town night watch (no dedicated spawner) | 110 salt, [[sunglass, 3], [fittings_storied, 1]], rep 3 |
| round1 | A Bead Short | hob @ round | quests.gd:418 | recover > talk | fires=3 | turn-in at next station | 50 salt, [[coin, 3], [salve, 2]], rep 0 |
| round2 | The Night at the White Choir | hob @ round | quests.gd:425 | watch(8) > talk | after=done_round1, fires=5 | night hold at rare place | 70 salt, [[salt_crystal, 4], [bandage, 3]], rep 0 |
| round3 | The Last Station | hob @ round | quests.gd:432 | reach > talk | after=done_round2 | carry & leave item | 100 salt, [[fittings_storied, 1], [coin, 6]], rep 0 |
| ronja1 | The Ferry-Horn | ronja @ ferry | quests.gd:443 | reach > recover > talk | - | low-tide timing | 100 salt, [[ronja_chart, 1], [fittings_storied, 1]], rep 2 |
| star1 | The Still Star | corra @ lenscamp | quests.gd:454 | reach > kill(6) > recover > talk | after=done_corra1, fires=6, pick | - | 110 salt, [[lens_glass, 3], [fittings_storied, 1]], rep 3 |
| star2 | Panes for the Lamp Room | teodor @ lenscamp | quests.gd:463 | gather(6) > talk | after=done_star1, fires=6 | gather | 90 salt, [[coin, 5], [salve, 2]], rep 3 |
| star3 | The First Night of the Star | corra @ lenscamp | quests.gd:471 | gather(4) > watch(10) > talk | after=done_star2, fires=8 | gather + night hold; set piece: grey ships at dawn | 160 salt, [[fittings_storied, 1], [lens_glass, 4], [coin, 8]], rep 4 |
| keeper_frost | The Bell-Keeper | brynja @ hearthholm | quests.gd:484 | kill(1 boss) > talk | fires=7 | roaming herald boss; turn-in at Gallowmere | 100 salt, [[ice_iron, 3], [coin, 3]], rep 2 |
| keeper_sun | The Oil-Keeper | brynja @ hearthholm | quests.gd:491 | kill(1 boss) > talk | fires=7 | same | 100 salt, [[sunglass, 3], [coin, 3]], rep 2 |
| keeper_steppe | The Lamplighter of the Ninth | brynja @ hearthholm | quests.gd:498 | kill(1 boss) > talk | fires=7 | same | 100 salt, [[steppe_horn, 3], [coin, 3]], rep 2 |
| lay1 | The Lay of the Ninth | brynja @ hearthholm | quests.gd:505 | talk > choose > kindle | after_all=[done_keeper_frost, done_keeper_sun, done_keeper_steppe] | CHOICE where names hang; set piece: Brynja on lip at 9th vigil | 150 salt, [[fittings_storied, 1], [coin, 8]], rep 4 |
| bowl_frost | The Frost Bowl | halvard @ hearthholm | quests.gd:526 | talk > trial > choose | fires=8 | trial=hold vs warden breath; CHOICE keeper | 120 salt, [], rep 3 |
| bowl_sun | The Sun Bowl | marah @ shadewell | quests.gd:544 | talk > trial > choose | fires=8 | trial=carry coal by day vs dust wall; CHOICE | 120 salt, [], rep 3 |
| bowl_steppe | The Horn Bowl | ileana @ stillwater | quests.gd:562 | talk > trial > choose | fires=8 | trial=chase ghost herd on cat; CHOICE | 120 salt, [], rep 3 |
| lena_ferry | Lena's Ferry | ash_lena @ gallowmere | quests.gd:583 | gather(30) > gather(6) > watch(10) > talk | after=ending | gather 30 wood + 6 tar; night hold | 160 salt, [[fittings_storied, 1], [coin, 6]], rep 4 |
| ketil_home | The Lamp on the Point | maud @ cinderwick | quests.gd:594 | gather(4) > talk > watch(8) > talk | after=ending, after_all=[done_croft1] | gather; night hold | 140 salt, [[fittings_storied, 1], [beacon_oil, 1], [coin, 5]], rep 3 |
| round4 | The Round by Firelight | hob @ round | quests.gd:605 | reach > reach > reach > reach > talk | after=ending, after_all=[done_round3] | 4 walk-to points | 120 salt, [[fittings_storied, 1], [coin, 8]], rep 0 |

Main quest, step by step: (0) reach Cinderwick, (1) Maud gives oil, (2) kindle beacon 0, (3) Maud, (4) Benedek (oilcraft, +1 oil), (5) count 4 beacons, (6) Ione, (7) books (3 keeps), (8) Ione, (9) Corvin at Gallowmere, (10) count 5, (11) Corvin, (12) count 6 (key Deep Oil = Kraken ichor), (13) Ione, (14) count 7 (key Fleet Log = Lamp-Mother captain), (15) Sigrun at Hearthholm across the sea, (16) shores, (17) count 8 (key = a great one's heart from a Far Shore), (18) recover Dren's last order at the Command Dome, (19) Sigrun, (20) Corvin (+2 oil), (21) kindle beacon 8 (key = 3 shrine-bowl coals), (22) Maud. The 3rd and 5th fires are warded and want a great one's trophy (wasteland.gd:3062-3072).

## 3. Repeatable / systemic activities (not in STORIES)

| Activity | What the player does | Defined | Reward | Repeat |
|---|---|---|---|---|
| Errand "gather" (x2 weight) | Bring N of wood/stone 15-30, scrap/meat/cloth 6-12, herb 5-10, bone 8-16. Far towns: land goods (hide 8-14, rifle rounds 60-120 ...) | quests.gd:1684-1697 | value x n x 1.6 + 10 salt (far: x2.5) + bonus item, rep 1 | endless |
| Errand "hunt" | Kill 6-12 at a ruin 120-520 m out, return | quests.gd:1698-1703 | 25 + 3n salt | endless |
| Errand "recover" | Search ruin crate `_0` for a "keepsake", return | quests.gd:1704-1709 | 35 salt | endless |
| Errand "deliver" | Carry a letter/goods to a person in another town (far towns: only to other far towns) | quests.gd:1710-1724 | 20 + dist/20 salt | endless |
| Errand "scout" | Reach a ruin 300-800 m out, return | quests.gd:1725-1731 | 20 + dist/15 salt | endless |
| Errand "nest" | Destroy a nest at a ruin, return | quests.gd:1732-1737 | 45 salt | endless |
| Errand "watch" ("The Wall of X") | Kill 8-14 within sight of the town by night, return | quests.gd:1738-1743 | 30 + 3n salt | endless |
| Errand "find" | Speak to a lost NPC at a ruin, return | quests.gd:1744-1752 | 40 salt | endless |
| Settler favour | Leave an item in the base chest; it is paid at dawn | quests.gd:619-635, settlers.gd | WSettlers.FAVOUR_PAY | once per trade |
| Wanted | Read a notice, go 300-900 m out (keeping: 500-1300), kill a named champion (1.5x hp) + 2-4 escorts, bring its mark back. Ways: stands / walks between 2 ruins / night-only / robber on a cart / the Ninth's man with a herald | wanted.gd:13-46 | 8 + 4 x tier coin, rep 3, every third in a land a fitting | 4 per town, +3 after the page |
| Roaming events | Mostly "kill all foes at a marked spot" (caravan, swarm, convoy, geysers, lightsout, hatches, herd, dustwall, camp). Variants: crew (kill, then escort to Rimefold), mirror (approach, ambush), thieves (stand near the herd to catch them, then fight), star/cache (loot with 1-3 guards). Left alone, they dig in as a raid camp | events.gd:9-24, 139-330 | GIVES table x tier (events.gd:82-101) | endless, every 5-9 min |
| Sea events | Chase a ghost-light before dawn; follow whales for 60 s; pull castaways aboard and land them; haul 5 flotsam vs eels | open_sea.gd:21-49 | open_sea.gd:34-38 | endless at sea |
| Ruin happenings | Squatter (shares a meal), wired cache (open crouched), nest | ruin_events.gd:17-22 | small | daily per ruin |
| Pleas | A town's roads go Dangerous; kill a band 260 m out on the road | wasteland.gd:23039-23070 | 12 coin, rep 2, gift | 1 per land per 7 days |
| Rare places (guard) | Come near, a guard rises, kill it, open the chest for the named find | rares.gd:13-80 | named find (home lands: a ward) | once |
| Rare places (rite) | Lay an item (arm-ring, cloth, oil, 3 herb, 5 salt) or come at the right hour (day/night/low tide) | rares.gd; open_sea.gd:55-69 | named find | once |
| Great ones | Find the lair, fight. Trophy, heart, book. 3rd/5th fires want a trophy | enemy.gd:398-412 | trophy, books, fittings | once (walks abroad in the keeping) |
| Delves | Go down a passage, kill the keepers, open the chest for the named find | wasteland.gd:1066-1074, 5067 | named find | once each |
| Vaults | Rooms wake in turn, gate opens when quiet, keeper at the end, share per pilgrim | vaults.gd:1-5 | loot | 3-day refill |
| Kraken-Bell | Boat into the whirlpool, fight, climb the tower | kraken.gd:1-5 | bell ichor (Deep Oil key) | 3-day respawn |
| Lighthouses | Pour oil, hold two waves. Per-lane twist (trim the fog, strip barge glass, lens lamp by day, eels/drowned, grey horses) | lights.gd:1-10 | sea lane | once each |
| Beacon vigil | Pour oil (plus key), hold 90 s (150 s at the 9th) against waves | wasteland.gd:2407-2461 | fire, safe ground | 9 |
| Festivals | Naming Day (bring 2 seed/food), Long Day games (run 4 posts, best time wins), Lantern Night (light a lantern), Hearth Feast (3 cooked dishes) | festivals.gd:27-40 | standing, a fitting, rest | each season |
| After the page | Shelf sets (lay finds), rebuilding (bring timber/stone/cloth), Night of the Fires (keep a beacon with the lanterns) | afterward.gd:1-20, 76-95 | coin, beacon oil, renown | recurring |

## 4. Same-play clusters (by verb sequence)

**C1. "Go to a place, open its chest, bring the thing back"** (`[reach] > recover > talk(take)`). **18 authored + an endless errand.**
wagon, archive, ferry1, olives, seairon, moss, lens, coal, frost1, frost2, quiet1, domes1, domes2, sun1, steppe1, steppe2, round1, ronja1 (reach buoy > recover > talk), plus the errand "Something Left at X" (quests.gd:1704).
Sub-cluster C1a, the **"isle wreck fetch"**, is 6 near-identical tales: ferry1, olives, seairon, moss, coal (recover from a `wreck_<isle>_N` crate > talk) and lens (the same from a keep crate). Each is one step plus a return. The far-land first tales (frost1, quiet1, domes1, sun1, steppe1) and three of the second tales (frost2, domes2, steppe2) all have the exact same shape; only the place kind differs (a delve for barrow/archive/bunker/kurgan).

**C2. "Go to a ruin, kill N guards, open the chest, bring it back"** (`[reach] > kill(N) > recover > talk`). **8.**
seal (8), ferry2 (8, no reach), ferry3 (10), keep (10), saga (8), skald1 (8), star1 (6), corra1 (boss x1). The errand "hunt" is the same minus the chest. seal and ferry3 add only a "needs a pry bar" chest.

**C3. "Kill N at a place, report"** (`[reach] > kill(N) > talk`). **2 authored + 3 endless systems.**
caravans (10), way2 (8), the errand "hunt" (6-12), **every Wanted notice** (champion + escort, mark back: up to 119), road pleas, and 9 of the 14 roaming event kinds (win = everything near is dead, events.gd:159-162).

**C4. "Hold a spot through one night: kill N, wait for dawn, report"** (`watch(N) > talk`). **7 authored + an endless errand.**
cove1 (8), sabri1 (10), round2 (8), star3 (10), lena_ferry (10), ketil_home (8), the main step's Basalt Keep hold (8), and the errand "The Wall of X" (8-14). Every beacon vigil, lighthouse, Frost Bowl hold and 7th-night raid is the same verb on a timer instead of a count. cove1/round2/star3/lena_ferry/ketil_home all use the same isle_folk wave spawner (isle_folk.gd:458-474).

**C5. "Burn the nest, search, return"** (`reach > nest > recover > talk`). **3 + an endless errand.**
piet, quiet2, sun2, plus the errand "A Nest at X" and the ruin happening "nest".

**C6. "Kill one named creature, return its token"** (`kill(1 boss) > talk(take)`). **4.**
keeper_frost, keeper_sun, keeper_steppe (identical text structure; the turn-in is at Gallowmere, not where the tale was given) and stilts1. The Wanted notices play the same.

**C7. "Bring N of a resource"** (`gather(n) > [talk]`). **5 authored + endless.**
well (10 herb), star2 (6 lens glass), star3 first half (4 ice iron), lena_ferry (30 wood, 6 tar), ketil_home (4 oil), the errand gather (2/9 of all errands), settler favours, Naming Day / Hearth Feast, rebuilding stages.

**C8. Bowl tales** (`talk(get oil) > trial > choose(who feeds it)`). **3.** The wrapper is identical, but the trials themselves differ (hold, carry by day, chase on the cat). This is the best-varied cluster.

**C9. Walk to points** (`reach x k > talk`). round4 (4 stations), round3 (carry + leave), the errand "scout", the main `shores` step.

Size ranking: **C1 (18 + endless) > C4 (7 + endless, + vigils/lighthouses) > C2 (8) > C3 (2 authored, but the largest by instance count through Wanted and events) > C7 (5 + endless)**.

## 5. Filler, forced repeats, travel

### Likely filler (pure fetch or kill-N, no twist)
- **The whole C1a "isle wreck fetch" set** (ferry1, olives, seairon, moss, coal, lens): one crate on a shore, then back. These 6 tales repeat one verb.
- **Far-land tale pairs**: 8 of the 10 are reach > recover > talk. Their text is distinct, but they play the same way in every land.
- **caravans, way2, seal, keep, saga, skald1, ferry2, ferry3**: kill-N + chest, with no twist apart from a pry bar.
- **keeper_frost/sun/steppe**: three copy-paste tales (quests.gd:484-503). The herald fight is the content; the tale is just the turn-in.
- **well**: one step, "bring ten ash-bloom" (quests.gd:168-174).
- **All 8 random errand templates** (quests.gd:1667-1761): no story, randomized text, no twist. With 3 per town x 17 towns rerolled each dawn they are an endless supply.
- Most roaming events are "kill everything at the dot".

### Forced repeats / grind
- **Beacon oil loop**: every fire from the 2nd to the 9th needs beacon oil (2 lamp oil + 10 salt + 4 ash-bloom at a bench, items.gd:367; Benedek also sells it, items.gd:498), and then a 90 s vigil. Main `count(4..8)` steps (quests.gd:50, 58, 61, 64, 68) are this activity repeated about 7 times. Fires 3 and 5 also want a great one's trophy, fires 6/7/8/9 a key.
- **Wanted**: 4 per town x 17 towns, +3 each after the page (wanted.gd:13, 29). The comment calls CAP "not endless filler", but it is still up to 119 identical champion hunts.
- **Kill counts**: errands hunt 6-12, watch 8-14 (quests.gd:1699, 1739); ferryway kill 12 (quests.gd:206); 10 in caravans, ferry3, keep, sabri1, star3, lena_ferry. There is no "kill 15+" in authored data. The largest is 12.
- **Gather amounts**: lena_ferry 30 wood (quests.gd:586); errand wood/stone up to 30; far-town "rifle" 60-120 (quests.gd:647); hide 8-14.
- **Plate grind**: smith1/smith2 need crafting Scrap Plate (18 scrap, 4 cloth, 3 red iron from the Rust Dunes) and Salt-crust Plate (24 scrap, 8 stone, 4 hide, 6 salt crystal from a guarded heap) (quests.gd:137-158, heaps.gd).
- **star3** wants 4 Ice Iron "from the Frostmark" for a Lens Camp tale: a cross-land gather.
- **Surveys** (find every place of a kind in a far land, wasteland.gd:4796-4810) and bestiary/map quarters (wasteland.gd:2720) are completionist checklists.
- A watch's `have` carries across nights (it is not reset when a dawn comes short), so a short night just continues the count. That is forgiving, but it means a "hold one night" can stretch across several.

### Long travel visible in data
- **Turn-in somewhere other than the giver**: keeper_* (given at Hearthholm, turned in at Gallowmere, across the sea), sun2 (Hanging Town to Marah at Shadewell), round1-3 (Hob walks on to the next station), croft1 (Hrafnsey to the pier, Cinderwick, back to Hrafnsey), ketil_home (Cinderwick to Hrafnsey).
- **Main road ping-pong**: Maud, Lantern Well, Maud ... Ione (Mourner's Rest), Corvin (Gallowmere) x3, Sigrun (Hearthholm, over the sea) x2, the Command Dome (Thousand Domes), back to Sigrun, back to Corvin (quests.gd:63-90). Steps 18-20 are a Domes, Frostmark, home-waste triangle that is pure delivery.
- **round4**: 4 stations across 4 home lands, then back to the Glass Forge (quests.gd:605-614).
- **Errand deliver from a far town**: only to *other* far towns, i.e. across the sea (quests.gd:1714-1716). The pay scales with distance, which confirms long trips.
- **Errand scout**: 300-800 m. Errand `_ruin_near` falls back to **any ruin in the world** when none lies 120-520 m from the town (quests.gd:1783-1791). For a town with few ruins nearby, such as the far camps, a hunt/recover/nest/find errand can point to the other side of the map.
- **Wanted**: 300-900 m out, 500-1300 m in the keeping (wanted.gd:16-17, 30-31). "walks" champions move between ruins 150-700 m apart.

## 6. Stuck-state risks (completion conditions that can become unreachable)

1. **No abandon plus a cap of 6.** A stuck side quest holds a slot for good (quests.gd:6, 1823-1829; no abandon or cancel function exists). Six stuck errands would block every later tale, including the Lay, the bowl tales and the after-page tales.
2. **Dropped quest items can be lost for good.** Pack items can be dropped (wui.gd:1361-1368) into a non-grave satchel. Unattended satchels are blown away after 4 days (wasteland.gd:7581-7606). The crate gives a find only once per quest stage (`cached_<stage>`, quests.gd:1935-1937), and `recover` has already advanced. The next `talk` with `take` (quests.gd:1967-1968) then cannot be met. This affects every C1/C2/C5 tale and every recover errand. (Mitigations: quest items cannot be sold (wui.gd:3086, 3277), and death satchels never age (wasteland.gd:7597).)
3. **Herald name-plates.** A felled herald drops its plate in an ordinary satchel (heralds.gd:130) and stays down for good (`tale_felled`). If nobody loots it within 4 days, the plate is gone. keeper_<land> (`talk take plate_*`, quests.gd:489, 496, 503) can then never finish, and lay1 (`after_all` all three) never opens. This is likely: heralds walk from the 7th fire and can be killed before Brynja's tale is taken up. Wanted marks have a LOST_DAYS fallback (wanted.gd:25); plates have none.
4. **Co-op: items live in each pilgrim's own pack, but progress lives in the host's world.** `hands` (deliver letter/goods, Hob's string) go only to the peer who accepted (quests.gd:1838-1839). A recovered find sits with whoever opened the crate. If that pilgrim leaves the session, the host world's quest sits at a `talk(take)` / `deliver` step that no one else can meet, and the crate will not give the item again.
5. **Town `watch` steps have no spawner.** sabri1 (quests.gd:410) and the errand "The Wall of X" (quests.gd:1741) count night kills within 90 m of the town centre (quests.gd:1282-1285). The isle_folk wave spawner only serves `watch` steps with a `ruin` (isle_folk.gd:463). `_night_wave` skips any pilgrim standing in safe ground (wasteland.gd:9362-9363), and a town is safe out to radius + 30 m (about 50-66 m, wasteland.gd:4024, 4043). A player who "stands the wall" inside the town gets nothing. Only someone standing in the roughly 60-90 m ring draws forms that count. Not strictly unreachable, but easy to fail without knowing why.
6. **Errand ruin fallback** (quests.gd:1788-1790): it can pick any ruin in the world, including far isles. Combined with risk 1, this can leave a near-unreachable errand holding a slot.
7. **Shared `keepsake` item**: wagon, archive and every recover errand use the same item id. `_check_recover`'s owed-count logic (quests.gd:1361-1384) lets a keepsake already in the pack satisfy a new recover at once (a skip, not a stall), and a turn-in takes "a keepsake", not the specific one.
8. **Main step 2 (kindle beacon 0)**: Maud's single oil can be poured into another dark beacon (only the 9th is barred, wasteland.gd:2427). The recipe is locked behind `oilcraft`, which comes after that step. **Mitigated**: Benedek (oilwright) sells beacon_oil (items.gd:498), and the seal tale gives one.
9. Absent places are mostly handled: `story()` returns {} for a world without the land or kind, and `tale_ready` and hamlet checks gate the offers (quests.gd:1525-1533). Dren's order, the books step, shores, trial, a beast kill and a tale's kindle all auto-pass when their place is missing or already done (quests.gd:1885-1893). Way2 needs `way_pick` (quests.gd:1583). Errands are not gated this way.
10. Older saves keep their quests' own step lists. Only MAIN and Hob's tales are rewritten on load (quests.gd:675-690), so a changed STORIES entry does not reach saves already mid-tale.

## 7. Tests and the road bot

### tools/test.sh (267 lines, about 200 `check` lines, each a headless `call=debug_*` grepped for a PASS pattern)
Quest-related checks and what they do:
- **debug_fartales** (wasteland.gd:20281): the **only one close to end-to-end**. For each far land, tales 1 and 2 are offered, `rq_accept`ed, and each step is driven: teleport and fire a `move` for reach, `cache_items` + `_check_recover` for recover, `talk_options` for talk. **The nest is skipped with a direct `quests.advance`**, there is no combat, and the player has 100000 hp. It checks done + paid.
- **debug_isles2, debug_late7, debug_late9, debug_road4, debug_sea4, debug_early9, debug_keeps, debug_coals, debug_post9, debug_ending, debug_pace5/6**: these inject quests (`quests.quests["story_x"] = _story_offer(...)`), **set `stage` directly**, and fire synthetic events (e.g. 10 fake `on_event("kill")` and then `dawn` for star3, wasteland.gd:28285-28300). They cover croft1, cove1/2, stilts1, corra1, star1-3, keeper_*, lay1, bowl tales, round1-4, ronja1, smith1/2, way2, the main books step, lena_ferry, ketil_home and ferryway/page step by step, never in one continuous run.
- **debug_tales** (wasteland.gd:20215): a static data check of every STORY (places, crates, people, items, filled placeholders). It plays none.
- **debug_questfoes** (kill spawner), **debug_questmarks** (crate markers), **debug_fouled / debug_warded** (main keys), **debug_guide / debug_firsthour** (first-hour guide toward the first fire), **debug_wanted / debug_wanted11**, **debug_events**, **debug_festivals**, **debug_vault**, **debug_kraken**, **debug_raidcamp**, **debug_surveys**: unit checks of the systems.
- Not covered by any test (beyond the static check): wagon, piet, seal, archive, caravans (only via questfoes), well, ferry1-3 as tales, olives, keep, seairon, saga, moss, lens, coal, skald1, sabri1. **None of the 8 random errand kinds is played**. Only their generation and pay are checked (wasteland.gd:20531-20553). `debug_play` (accepts one errand) is not in test.sh. **The main quest is never played start to finish.** coop_test.sh only checks snapshot/kick, so **no co-op quest test exists**.
- tools/alpha_tests.sh / world/alpha_tests.gd: streaming, save round trip, seams, seeds, edges, smoke. No quests.

### tools/roadbot.sh + tools/roadbot.py
roadbot.sh dumps each fresh world's places and steps from the game (`call=debug_worlddump`, wasteland.gd:26255+), then runs roadbot.py on the dump. **roadbot.py does not drive the game.** It is a Python time simulation: travel at fixed speeds (FOOT 3.6 m/s, cat, boat), with every activity a named minute cost (TALK 2, VIGIL 4.5, GREAT_FIGHT 18, WRECK_SEARCH 6, NIGHT_WATCH 8, FAR_ERRAND 28 ...; roadbot.py:62-391), at paces rush, normal and full. It models the main road and most tales by title (HOME_TALES, ISLE_TALES, FAR_TALES, Hob, Still Star, keepers, Lay, bowls, Ronja, the after-page tales). Errands are a fixed 22 min side cost, and far errands 28 min.

Metrics it prints (roadbot.py:2779-2798): total hours (range over runs), travel / side / gear hours, **longest stretch with no new goal (min, and at which hour)**, gaps over 10 min, milestones, evenings, min milestones per evening, evenings under 3, first great one at hour X, towns, greats, delves, **each beacon's hour vs its target**, ending minutes, keeps, settlers, pleas, isle tales, fleet ships, lights, longboat, wanted, waystones, festivals, level 30/31/42 hours, renown, trials, rares, hamlets, far hunts, parts, build rungs, far errands, "thin_at" (hours where play goes thin), last order hour, home rares, Hob, welcome, sea events/rares/ferry tale, milestones in hours 50-70, wanted ways, ruin events, night themes, and after-page hours/evenings/thin/tales/keeping.
