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

## Fixed in this PR

| # | Where | How bad | What was wrong | What changed |
| --- | --- | --- | --- | --- |
| 1 | `quests.gd` `on_event` "kill" (watch), new `watch_tick`, `watch_reach` (quests.gd:925-980, 1439) | **stuck** | A town's watch step ("The Wall of X" errands, sabri1 at the Hanging Town, the lens tale at Last Light) counted only kills within 90 m of the town's centre. A town is safe ground out to radius + 30 m, and 20 m more with the warden's lamps up. The night's walkers are never sent into safe ground, so only a 10 to 30 m ring outside the safe ground could fill the count. At Saint Hesk's Crossing (radius 110) the safe ground reaches 140 m, so **"The Wall of Hesk" could not be kept at all**. AUDIT 2.5 named this; it was still open. The quest bot did not see it because it fakes the kills. | While a pilgrim stands within the wall's reach by night, the town's watch step brings its own: two of the land's forms come in every 12 s from just past the safe ground, on the side where that pilgrim stands, at most 5 at a time. Kills count out to 40 m past the safe ground (Hesk 200 m, Cinderwick 124 m). The ruin holds (isle wrecks, the White Choir and others) are unchanged. |
| 2 | `wasteland.gd` `_paid_out`, `_pack_kept`, `_w_vigil`, `_w_vigil_end`, `char_data` (wasteland.gd:1785-1810) | **loss** | Vigils are not saved. The beacon oil and the key poured into a vigil leave the pack at once, and come back only if the vigil gutters while the game runs. Close the game mid-vigil, crash, or have the host drop, and they are gone. A key may not come again: a Far Shore heart, the Fleet Log, a great one's trophy (each great one falls once). | Each pilgrim remembers what they poured into a vigil still burning. The pack is saved with those things still in it. When the vigil ends (lit, or guttered and given back) the record goes. An old record for a vigil the host turned down is dropped when someone else's vigil starts there. Trade-off: a joiner who leaves while a vigil they paid for is still burning, which the rest of the fellowship then finish, keeps the key as well (a copy, not a loss). |
| 3 | `events.gd` `host_tick` (events.gd:164-172) | **stuck** (an event) | A fight event (caravan, swarm, convoy and the rest) is won when all its foes are down, and only if it has foes. When none could rise because the waste was at its cap, the event could not be won, and it timed out as a failure. | A fight event with no foes is won by a pilgrim coming within 25 m (thieves only once caught). |
| 4 | `events.gd` `end` (events.gd:732-752) | **co-op** | A convoy saved or a crew walked home added standing only on machines whose pilgrim stood within 120 m. Standing is the fellowship's and is saved in the host's world, so a friend's rescue with the host far away never reached the saved standing, and machines disagreed. | Every machine adds the standing. Only the "families come out" line is still for those near. |
| 5 | `quests.gd` `_ruin_near` (quests.gd:2167) | **rough** | When no ruin lay in an errand's ring (most far camps), the errand picked any ruin in the world, named or rare, so a hunt or nest could point across the sea. | It picks the nearest fit ruin past the ring. |
| 6 | `endings.gd` `put_out_near` (endings.gd:60) | **wrong** | After an ending, the travel screen still offered "Put this fire out, as Ruth asked". Doing it put a beacon out and set the pact for an ending already chosen. | Refused once an ending is chosen. |

`debug_review5` (in `world/wasteland_tests.gd`, check `review5` in `tools/test.sh`) covers 1 to 4.

## Recommendations for Stefan (not changed)

These change how the game plays, or need canon, so they are left for you.

- **R1. Let a told tale be let go too.** Only errands can be dropped (`quests.gd:2197`), and at most 6 side
  quests are held (`MAX_ACTIVE`). If a tale ever sticks, it holds a slot for good. Proposal: a tale let go goes
  back to its teller's offers and can be taken up again from the start. The main road stays.
- **R2. Herald tales hand in where they are given.** keeper_frost, keeper_sun and keeper_steppe are the worst
  walking in the bot (14 to 20 km, 96 to 98% walking): given at Hearthholm, handed in at Gallowmere across the
  sea. Already an open question in the polish log, waiting on the merge decision.
- **R3. The road from the 5th to the 6th fire is long at normal pace.** 35 to 45 hours, against the bible's
  targets (6th by 62 h). The bot fills it with the sea, the isles and Wanted hunts. Options: a nudge toward the
  Kraken-Bell after the turn (the 6th fire's key), or lift the 6th to 9th targets in the Gameplay bible to match
  the content. Rush pace finishes the whole road in about 22 hours, so the gating does not hold back a player
  who goes straight for it. That may be what you want.
- **R4. Names that are already taken.** The bible's rule is "do not invent a name that is taken".
  - Wanted outlaws (`world/wanted.gd:49`): "Iska" (Iska of Saint Hesk's Crossing), "Pell" (Pell of Ember Hollow,
    Brother Pell; the bot hunted "Pell the Cold Forge for Ember Hollow"), "Ebb" (Ebbe the Bell-Keeper), "Dagna"
    (Dagny), "Fenn" (Fen of Last Light).
  - Lost folk of "find" errands (`quests.gd:718`): "Dagny" (canon, Saint Hesk's Crossing) and "Edda" (Edda Mor).
  - Swapping in new names is new canon, so it waits for you. Two lists of fresh names would do.
- **R5. Two players handing in at once.** `_turn_in` (`quests.gd:2509`) takes the thing from the pack before
  the host agrees. If two pilgrims hand in the same step together, or the step moved on a moment before, the
  second one's things are lost. Rare. A fix: the host gives the things back when it refuses. It is a small change
  to the request and needs a co-op test, so it is left for part 1's request rework.
- **R6. A shrine-bowl's oil in a trial or bowl vigil cut short by a save is lost.** `trials.gd:12` says it comes
  back, but nothing does it. It is one lamp oil. The same record as fix 2 would cover it.
- **R7. The bible's register is behind the game.** Canon and index, sections 3 and 4, list Mother Ruth as
  "bible only", but she is in the game (`world/endings.gd`). The next bible pass can move her.

## For other parts

- **Part 1 (network):** `_rq_qadvance` (`wasteland.gd:11584`) moves any quest on by a step for any peer, with no
  check that the step was done. A changed client can skip the main road. `_w_beacon_out` (Ruth's put-out) is a
  shared call any peer can make. The festival run's time (`_rq_fest_do` secs) is the client's word.
- **Part 2 (saves):** fix 2 changes `char_data` to save `_pack_kept()` in place of `inv.to_data()`. Please keep
  it if you touch `char_data`.
- **Part 3 or whoever owns Wanted:** `debug_wanted` is flaky: now and then Cinderwick's champion is placed in
  the marsh and `in_land` fails.
- **Part 6 (assets):** `assets/audio/coins_1.ogg` and `coins_2.ogg` are missing; only their `.import` files are
  in the repository, so every headless run logs "Failed loading resource". This is near the in-flight sound
  work, so it is noted, not touched. `gun_icons.gd:125` logs "Parameter t is null" in every headless run.
