# Review part 4: crafting, building and the economy

Alpha 0.46.0 (`main` @ cb4b11b). Files: `world/items.gd`, `alchemy.gd`, `build.gd`, `build_tiers.gd`,
`build_styles.gd`, `furnace_art.gd`, `trades.gd`, `heaps.gd`, `growth.gd`, `lamp_horse.gd`, and the craft, trade
and furnace screens in `world/wui.gd`, with the furnace's host side in `world/wasteland.gd`. Line numbers are on
this branch.

How bad: **exploit** (salt or goods from nothing), **bug** (wrong, or something lost), **rough** (works, but
uneven), **gap** (the bible promises it and the game does not do it yet).

## What was checked

- Every recipe ingredient, building cost and tier cost has a source in the world (loot tables, stock, nodes,
  beasts, quests, heaps or another recipe). Nothing is unreachable, and every material has a use.
- Every piece in `Items.PIECES` sits on a building rung, and the build order and the piece list agree.
- Buying, making and selling: a new check (`debug_saltwell`) tries every loop at the very best prices a pilgrim can
  ever get, in every trade, with every making skill. More under finding 1.
- Breaking down (`Items.break_yield`): never gives back more than was paid, with or without Thrift, at a bench or a
  furnace.
- `tools/recipe_check.sh` still passes: where one thing has several recipes, the bigger batch always costs more
  in all and less for each piece.

## Findings

| # | Where | How bad | What | Done |
|---|---|---|---|---|
| 1 | `wui.gd:3894` `_made_cap` | exploit | Selling was capped below the cost of buying the makings, but the cap left out four things. (a) Draughts and ales: they are not in `Items.RECIPES`, so nothing held them down. An alchemist bought ash-bloom (6 salt) and a tuber (4), added 2 salt, brewed two Draughts of Long Breath and sold them for 9 each: 6 salt profit a brew at full price, with no skills. (b) The trade's and the skills' extra: a cook gets two stews for one, but the cap counted one. With three ranks of Haggler a cook made 6 salt a stew from bought tubers and salted meat. (c) Far Friend: the cheapest price left out its fifth off, so a Haggler 3 friend of the far towns could buy a far gun-book (or any dear thing) at a far feast and sell it back for more. (d) Thrift, makings of makings (scrap and charcoal smelted into bar iron, then a prybar), the far towns' gun-books, the pilgrims' own brands, and ammunition, which had no cap at all (a tinker with every skill made 37 shells for about 9 salt and sold them for 11). | Fixed. `_cheapest()` now works out the least each thing could ever cost this pilgrim: bought at `floor_price()` (full standing, a feast day, Far Friend at a far town, their Haggler) or made from things had that cheaply, however many makings deep, with their Thrift, trade and skills. `makings_all()` lists every making, draughts and ales included. Sales are held under that. New check `saltwell`. |
| 2 | `wasteland.gd:5454` `_rq_smelt_stop` | exploit | Raking out a furnace gave back the recipe's full makings, not what was paid. With Thrift 3, charcoal costs 2 wood a time, not 3: set 100 going, rake it out at once, and 300 wood comes back for 200. It went the other way for a non-smith's tempered steel (paid three times over, given back once). | Fixed. What one time cost is kept on the furnace with the job (a fifth field in its crop, read by `smelt_job`), and given back. Older saves' jobs give back the recipe's measure, as before. |
| 3 | `wasteland.gd:5401` `_rq_smelt` | exploit (co-op) | The host took the sender's word for how many pieces each time makes (`per`). A changed client could ask for 1000 bar iron a time. | Fixed. `per` is held to the recipe plus two (a skill's one more and a smith's one more), `times` to 999, and the paid makings to the recipe's own goods, at no more than three times their measure. |
| 4 | `alchemy.gd:118`, `:173` | bug | Brewing a draught or an ale into a full pack took the makings and then lost the draught (`inv.add`'s leftover was dropped). | Fixed. It goes through `give()`, which leaves what does not fit on the ground. |
| 5 | `wasteland.gd:4034` `rolled` | bug | The same for a cigarette rolled by hand into a full pack. | Fixed, the same way. |
| 6 | `build.gd:933` `_rq_unbuild` | bug | Taking down a doorway took its door down with it, but gave back only the doorway's half. | Fixed. The door's half comes back too. |
| 7 | `build.gd:933`, `:962` | bug | Taking down a furnace at work, or having it broken by the night, lost everything in it. | Fixed. Taken down, what is done and the makings of the rest go to the one who took it down. Broken, they are left on the ground in a satchel, as a broken chest's goods are. |
| 8 | `items.gd:241` | bug | Wendel's engine block, the one in the world and never made, could be sold (36 salt) or thrown away, and then no Lamp-Horse could ever be finished. | Fixed. It is a quest item now: not sold, not thrown away, and kept when you fall. |
| 9 | `wasteland.gd:6818`, `heaps.gd:120`, `:153` | bug (rare) | Wendel's strongbox, a heap's chest and a squatter's salvage put their finds into the chest; if it was already full, what did not fit was lost (and the flag set, so it never came again). | Fixed. What does not fit goes to the one who opened it. The same pattern is in the other rare, delve and sea finds of `_rq_open`: see "For other parts". |
| 10 | `wui.gd:3881` | rough | Ammunition sells for at least 1 salt a lot, so a tinker with every making skill still edges about 1 salt in 90 on rounds and rifle rounds, and only with whole lots. | Left. Not worth a lower floor. |
| 11 | `wui.gd:3946` | rough (co-op) | The cap goes by the seller's own trade and skills. A cook can still hand stews to a non-cook friend who sells them for more than the cook paid. Two players, a few salt a stew. | Recommendation R4. |
| 12 | `lamp_horse.gd:30` | gap | The bible says a great one can wreck the Lamp-Horse and the bench repairs it, and that its hide tyres wear and are remade. `hp` is kept and saved but nothing ever lowers it. | Recommendation R1. |
| 13 | `lamp_horse.gd:488`, `rares.gd:84` | gap (co-op) | Each pilgrim keeps their own Lamp-Horse, but the world has one ledger and one engine block, so in co-op only one is ever built. The bible's "a rider and one behind" is not in yet ("for later" in the code). | Recommendation R2. |
| 14 | `build.gd:872` `_cost_items` | rough | Taking a piece down gives back half its first cost, but nothing of what building it up cost (stone, iron, blackglass, dome steel, ice iron). An ice-iron wall taken down gives back 3 wood. | Recommendation R3. |
| 15 | `growth.gd:198` `relay` | rough | Ground cover is worked out once for each square and kept while you stay near, so grass and ferns stand through a floor built there until you walk away and back. | Left (looks only, and it clears). |
| 16 | `build.gd:641` | rough | Quick Camp's free campfire, taken down, still gives back 1 wood and 1 stone. Once a night. | Left. |

### Prices that change (before → after)

Only where a real loop was found. A plain pilgrim, then by trade, with no Haggler unless it says so.

| Thing | Who | Before | After | Why |
|---|---|---|---|---|
| Draught of Long Breath | anyone not an alchemist | 9 | 7 | ash-bloom and tubers are both sold |
| Draught of Long Breath | alchemist | 9 | 3 | two draughts a brew |
| Draught of Long Breath | Haggler 3 | 11 | 6 | |
| Tuber Stew | cook | 5 | 3 | two stews a pot |
| Tuber Stew | cook, Haggler 3 | 7 | 2 | |
| Bloom Tea | cook | 3 | 2 | |
| Salted Meat | cook, Haggler 3 | 3 | 1 | salted from bought tubers at the fire |
| Prybar | anyone | 18 | 17 | bought scrap and charcoal smelted to bar iron |
| Prybar | smith / Haggler 3 | 18 | 11 / 14 | the smith's extra bar iron |
| Bar Iron | smith | 3 | 2 | |
| Far gun-books, brands | Haggler 3 friend of the far towns | at or over the cheapest buy | under it | |
| Wendel's Engine Block | anyone | 36 (46 with Haggler 3) | not sold | finding 8 |

Every other sale is unchanged (checked against `main`, all 293 things, for seven trade and Haggler mixes).

## Recommendations for Stefan

- **R1. Lamp-Horse wear and repair.** Let a great one's blows (and only theirs) wreck it, with the bench repairing
  it for some scrap and hide, and let the tyres wear down with distance, as the bible says. Needs a choice of how
  fast, and where the wreck is left.
- **R2. A Lamp-Horse for each pilgrim in co-op, or a rider behind.** Either give each pilgrim their own engine block
  from Wendel's strongbox (a world flag per pilgrim), or build the rider-behind seat the bible promises. The second
  is the canon one.
- **R3. Give back half of a piece's building-up too.** Taking down a stone or iron wall would give back half its
  stone or iron as well. Small, and makes moving a base fairer.
- **R4. Cap sales by the best trade, not the seller's.** Closes the co-op hand-off in finding 11, but lowers a few
  sales for everyone (stew 5 → 3, tea 3 → 2, Long Breath 7 → 3). I would leave it as it is.

## For other parts

- **Part 1 (network):** `_rq_unbuild` (`build.gd:933`) takes down any piece for any peer, with no check of reach
  or whose base it is. `_rq_open`'s rare, delve and sea finds (`wasteland.gd:6745` `_rq_open`) add to a 14-place bag and
  drop what does not fit, as finding 9 was. `stock_pay` on a joiner makes the thing at once and asks the host to
  take from chests; if a friend took the goods meanwhile, the joiner has it anyway.
- **Part 3 (combat):** the "unrob" event (`wasteland.gd:4869`) gives the stolen rounds back with `inv.add` and
  drops whatever a full pack cannot hold.

## Tests

New in `tools/test.sh`: `saltwell` (finding 1) and `econfix` (findings 2, 3, 4, 6, 7, 8). The PR lists every check
run before and after.
