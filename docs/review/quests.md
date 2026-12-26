# Review part 5: quests and the playthrough

Code review of alpha 0.46.0 (`main` @ cb4b11b), part 5 of the full review plan: `world/quests.gd`,
`questbot.gd`, `endings.gd`, `events.gd`, `trials.gd`, `vigils.gd`, `festivals.gd`, `places.gd`, the beacon and
vigil code in `world/wasteland.gd`, and the story chapters in `levels/*.gd`. (There is no `story.gd`; the story
lives in `quests.gd` MAIN and STORIES and in the chapter levels.)

Started from `docs/polish/AUDIT.md` and `docs/polish/inventory/quests.md`. Most of the stuck states listed there
are already fixed (errands can be let go, a lost find comes back to its chest, a satchel holding a wanted thing
never ages out). This pass looked for what is still open, what breaks in co-op, and what the bots cannot see
because they stand in for the player.

How bad: **crash**, **stuck** (a step that cannot finish), **loss** (something the player cannot get back),
**co-op** (one machine disagrees with the host), **wrong**, **rough**.

## Tests

| Run | Before (main @ cb4b11b) | After (this branch, main merged) |
| --- | --- | --- |
| `questbot_test.sh` | 68 played, 1 absent (way2), 0 stuck, 0 desync, budgets ok | 68 played, 1 absent, 0 stuck, 0 desync, budgets ok |
| `qbot_coop.sh` | not run on main | QBOTCOOP ok: 68 played, 0 stuck, 0 desync |
| `fest_coop.sh` | timed out once while four Godots shared the box (load, not a failure of the check) | FESTCOOP ok |
| 28 quest checks in `tools/test.sh` (questfoes, questmarks, review5, ending, endings, tales, fartales, keeps, early9, hometales, road4, isles2, coals, vigils, fouled, warded, keeping, wanted, wanted11, sea4, pace5, pace6, late7, late9, pace10, post9, festivals, events) | not run on main | all pass. `wanted` failed once (a Cinderwick champion placed in the marsh: `in_land=false`) and passed on a re-run, and on main. It depends on the world drawn |
| `roadbot.sh`, 2 worlds | numbers below | unchanged (it models the road, not this code) |
| Chapter levels 0 to 11, 900 frames each | 0 script errors | 0 script errors |
| New `debug_review5` | (new) | pass |
| After the card choices (fixes 7 to 13): ending, tales, fartales, hometales, late7, endings, review5; quest bot; co-op quest bot | | all pass; quest bot 68 played, 0 stuck, 0 desync; QBOTCOOP ok |

On this 4-core box a fresh world takes 100 to 150 s to load, so `tools/test.sh`'s 150 s limit cut several checks
off before they printed. They were re-run with a 420 s limit. The limit was not changed in the repository.

### What the road bot says about the playthrough (2 fresh worlds)

| Pace | Hours to the page | Beacons late against the bible's targets |
| --- | --- | --- |
| rush | 21.4 / 22.3 | none: the whole road in about a sixth of the 128 hours the targets allow |
| normal | 149 / 145 | 6th fire at 79 / 74 h (target 62), 7th 90 / 86 (75), 8th 111 / 103 (92), 9th 148 / 144 (128) |
| full | 211 / 212 | 3rd and 5th late by a little in world 2; 6th to 9th late by 7 to 25 h |

At normal pace the bot does the sea, the isles and about 39 Wanted hunts between the 5th and 6th fires (34 to
79 h). Its "thin" hours cluster there too (47 to 75 h). This is a time model, so these are estimates. See
recommendation R3.

After fixes 7 to 13 (1 world, normal pace): 6th fire at 71 h, 7th 81, 8th 100, 9th 144; the page at 146 h. The
bot now walks to Brynja at Hearthholm for each plate. It does not model the Kraken note, so the nudge's effect
on a player is not in these numbers.

## Fixed in this PR

| # | Where | How bad | What was wrong | What changed |
| --- | --- | --- | --- | --- |
| 1 | `quests.gd` `on_event` "kill" (watch), new `watch_tick`, `watch_reach` (quests.gd:925-980, 1439) | **stuck** | A town's watch step ("The Wall of X" errands, sabri1 at the Hanging Town, the lens tale at Last Light) counted only kills within 90 m of the town's centre. A town is safe ground out to radius + 30 m, and 20 m more with the warden's lamps up. The night's walkers are never sent into safe ground, so only a 10 to 30 m ring outside the safe ground could fill the count. At Saint Hesk's Crossing (radius 110) the safe ground reaches 140 m, so **"The Wall of Hesk" could not be kept at all**. AUDIT 2.5 named this; it was still open. The quest bot did not see it because it fakes the kills. | While a pilgrim stands within the wall's reach by night, the town's watch step brings its own: two of the land's forms come in every 12 s from just past the safe ground, on the side where that pilgrim stands, at most 5 at a time. Kills count out to 40 m past the safe ground (Hesk 200 m, Cinderwick 124 m). The ruin holds (isle wrecks, the White Choir and others) are unchanged. |
| 2 | `wasteland.gd` `_paid_out`, `_pack_kept`, `_w_vigil`, `_w_vigil_end`, `char_data` (wasteland.gd:1785-1810) | **loss** | Vigils are not saved. The beacon oil and the key poured into a vigil leave the pack at once, and come back only if the vigil gutters while the game runs. Close the game mid-vigil, crash, or have the host drop, and they are gone. A key may not come again: a Far Shore heart, the Fleet Log, a great one's trophy (each great one falls once). | Each pilgrim remembers what they poured into a vigil still burning. The pack is saved with those things still in it. When the vigil ends (lit, or guttered and given back) the record goes. An old record for a vigil the host turned down is dropped when someone else's vigil starts there. Trade-off: a joiner who leaves while a vigil they paid for is still burning, which the rest of the fellowship then finish, keeps the key as well (a copy, not a loss). |
| 3 | `events.gd` `host_tick` (events.gd:164-172) | **stuck** (an event) | A fight event (caravan, swarm, convoy and the rest) is won when all its foes are down, and only if it has foes. When none could rise because the waste was at its cap, the event could not be won, and it timed out as a failure. | A fight event with no foes is won by a pilgrim coming within 25 m (thieves only once caught). |
| 4 | `events.gd` `end` (events.gd:732-752) | **co-op** | A convoy saved or a crew walked home added standing only on machines whose pilgrim stood within 120 m. Standing is the fellowship's and is saved in the host's world, so a friend's rescue with the host far away never reached the saved standing, and machines disagreed. | Every machine adds the standing. Only the "families come out" line is still for those near. |
| 5 | `quests.gd` `_ruin_near` (quests.gd:2167) | **rough** | When no ruin lay in an errand's ring (most far camps), the errand picked any ruin in the world, named or rare, so a hunt or nest could point across the sea. | It picks the nearest fit ruin past the ring. |
| 6 | `endings.gd` `put_out_near` (endings.gd:60) | **wrong** | After an ending, the travel screen still offered "Put this fire out, as Ruth asked". Doing it put a beacon out and set the pact for an ending already chosen. | Refused once an ending is chosen. |
| 7 | `quests.gd` `can_drop`, `rq_drop`, `KEEP_HELD`, `step_done` (quests.gd:1766, 2230-2250) | **stuck** | Only errands could be let go. A tale that stuck held one of the 6 side-quest slots for good. | A told tale can be let go and goes back to its teller's offers, to be taken up from the start. The main road and the round and ferry tales stay held. A tale's gifts come only the first time a step is done (flag `tale_gave_<story>`), so letting go and taking up again gives nothing twice. Your choice on the card. |
| 8 | `quests.gd` herald tales, `heralds.gd` `south()` (heralds.gd:207), `tools/roadbot.py` | **rough** | keeper_frost, keeper_sun and keeper_steppe were given at Hearthholm and handed in at Gallowmere, across the sea: 14 to 20 km of walking each in the bot. | Each plate is handed in to Brynja at Hearthholm. She hangs them on her post and goes south to Gallowmere only when all three are home. The Lay of the Ninth is as before. Your choice on the card. |
| 9 | `quests.gd` `_bell_nudge` (quests.gd:1493) | **rough** | The road from the 5th to the 6th fire ran 35 to 45 h at normal pace, with nothing pointing at the Kraken-Bell. | While the main road waits on the deep oil and the fellowship holds no bell ichor or deep oil, every second dawn a note says the bell is heard off the coast. The first dawn of that stretch is quiet. Your choice on the card. |
| 10 | `quests.gd` `_turn_in`, `turn_items`, `rq_turn`; `wasteland.gd` `_rq_qturn` (quests.gd:2550-2610) | **loss** (co-op) | A hand-in took the things from the pack before the host agreed. Two pilgrims handing in the same step together, or a step that moved on a moment before, lost the second one's things. | The host gives the things back when it refuses a hand-in for a step that moved on within the last 10 s, once per pilgrim and step, with a note. The items given back are worked out on the host, not taken from the request. |
| 11 | `wasteland.gd` `_my_bowl`, `_pack_kept` (wasteland.gd:1789-1815) | **loss** | `trials.gd` said a shrine-bowl's oil comes back if a trial or bowl vigil is cut short, but a save mid-trial lost it. | The same record as fix 2: the oil stays in the saved pack while the bowl vigil or trial is under way. |
| 12 | Bible: Canon and index, Gameplay | **wrong** | The register listed Mother Ruth as bible only, and the Gameplay bible said Brynja hangs the plates at Gallowmere. | Mother Ruth moved to "in the game" (the road and sea row). The plates line now says they go to Brynja at Hearthholm. Both changed in the Doc and in `docs/bible/`. |
| 13 | `wanted.gd` FIRST (wanted.gd:49), `quests.gd` LOST | **wrong** | Outlaw and lost-folk names clashed with canon people: Iska, Pell, Ebb (Ebbe), Dagna and Dagny, Fenn (Fen), Edda (Edda Mor). | New names, none used in the bible or the code: outlaws Skarn, Rusk, Scathe, Nettle, Crake; lost folk Dermot, Elspeth, Frida. Outlaws already named in a save keep their names. Your choice on the card. |

`debug_review5` (in `world/wasteland_tests.gd`, check `review5` in `tools/test.sh`) covers 1 to 4 and 7 to 11 (the REVIEW5B line). `debug_late7` checks Brynja staying at Hearthholm while a plate is out, and going south once all three are home.

## Recommendations for Stefan (not changed)

R1, R2, R3, R4, R5, R6 and R7 of the first draft are done above (fixes 7 to 13), as you chose on the cards.

- **R3, what is left. The 6th to 9th fire targets.** The Kraken nudge shortens the wait but does not add
  content. If normal pace still runs past the Gameplay bible's targets (6th by 62 h), the targets could be
  lifted to match. The road bot numbers after this PR are under Tests.
## For other parts

- **Part 1 (network):** `_rq_qadvance` (`wasteland.gd:11584`) moves any quest on by a step for any peer, with no
  check that the step was done. A changed client can skip the main road. `_w_beacon_out` (Ruth's put-out) is a
  shared call any peer can make. The festival run's time (`_rq_fest_do` secs) is the client's word.
- **Part 2 (saves):** fix 2 changes `char_data` to save `_pack_kept()` in place of `inv.to_data()`. Please keep
  it if you touch `char_data`.
- **Part 3 or whoever owns Wanted:** `debug_wanted` is flaky: now and then Cinderwick's champion is placed in
  the marsh and `in_land` fails.
- **Part 6 (assets):** `gun_icons.gd:125` logs "Parameter t is null" in every headless run. (The missing
  `coins_1.ogg` / `coins_2.ogg` imports noted earlier were removed on main in #204.)
