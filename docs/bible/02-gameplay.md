# Gameplay bible

Nov 16, 2026 · How Brelm should play, built from the research in [What makes games fun](https://claude.ai/artifact/NEZsTJgsbskPjKptbHtPSb) and [Making the waste fun and guided](https://claude.ai/artifact/CGabhSaEQofVpRfFz9urzZ). The story tabs say what the waste *is*; this tab says what players *do* there and why it is fun. The release plan lives in the [roadmap](https://claude.ai/artifact/56WaxpLNVDapxRSovy9uE2).

## 1. The promise

**Brelm in one sentence:** a fellowship of up to eight walks into a dying, haunted waste, relights nine beacons one hard-won night at a time, and decides at the end what the blank page should say.

Brelm already has more systems than most survival games (twelve releases in three days, through 0.11). What playtests miss is not content but a **road**: a goal in view, a reason to want it, and a payoff that changes how you play. Every rule below serves that.

**The four pillars.** A feature that serves none of them waits.

| Pillar | What players feel | What it asks of the design |
| --- | --- | --- |
| **Keep the fires** | Purpose. Every evening pushes the light a little further. | Every beacon is a milestone that pays: new making, new land, a boon, a big moment. The next one is always visible. |
| **Walk together** | Belonging. Friends need each other. | Trades, two-person tasks, boat roles, revives and shared nights. No one plays a solo game beside the others. |
| **Learn the waste** | Mastery and discovery. Each land is a puzzle you get better at. | Every form has a tell and a weakness. Every land has a danger, a ward, a material and a secret. Curiosity is always paid. |
| **Every night is a story** | Tension and relief. Nights are remembered. | Nights have names, rise and fall, and end with a dawn reward. A director reads the fellowship and paces the threat. |

*"Speeb does not lead. Speeb lights the hill, and waits to see who walks."* (Book of Speeb, Lanterns 2:9)

## 2. Design rules

Twelve rules, each from research, that every new feature and every change must pass. If a feature breaks a rule, fix the feature or cut it.

| # | Rule | Why (source) | Test |
| --- | --- | --- | --- |
| 1 | **Universals before differentiators.** Clear goals, progress feedback and an easy UI come before new content. | Every player type wants these; they drive retention ([Quantic Foundry](https://quanticfoundry.com/wp-content/uploads/2021/07/GDC-2021-Slides-Universals-vs-Differentiators-Quantic-Foundry.pdf)) | At any moment a player can say what they are doing next and why. |
| 2 | **The ten-second act feels good alone.** | Juice turns a working game into a satisfying one ([Vlambeer](https://www.gamedeveloper.com/design/vlambeer-co-founder-shares-advice-on-building-better-action-games)) | Five minutes of fighting or chopping in an empty field is fun. |
| 3 | **Something in view always pulls.** | Nintendo's "gravity" spread players evenly; one route made it linear ([GMTK](https://gmtk.substack.com/p/how-nintendo-solved-zeldas-open-world)) | From any hilltop, three things worth walking to. |
| 4 | **Every 200 to 300 m holds something.** | Density, not distance, makes worlds feel full | Walk a straight line; count the gaps. |
| 5 | **Every milestone pays with a new verb.** | New tools change play; bigger numbers don't ([Cook](https://www.gamedeveloper.com/design/the-chemistry-of-game-design)) | Each beacon and great one unlocks a thing you *do*, not only a stat. |
| 6 | **Show the next step before it can be taken.** | Players plan only a couple of steps ahead ([Cook](https://www.gamedeveloper.com/design/the-chemistry-of-game-design)) | Locked recipes show what they need; dead beacons show on the horizon. |
| 7 | **Many mid-way milestones, not one long chain.** | Under 1% of Valheim owners beat every boss ([Brelm doc](https://claude.ai/artifact/CGabhSaEQofVpRfFz9urzZ)) | Something worth telling friends about every 20 to 40 minutes. |
| 8 | **Failure still pays.** | Hades "takes the pain out of dying" ([Game Developer](https://gamedeveloper.com/design/how-supergiant-weaves-narrative-rewards-into-i-hades-i-cycle-of-perpetual-death)) | A death or lost night always gives lore, a map mark or a currency. |
| 9 | **Friends need each other, in groups of two to four.** | Interdependence predicts relatedness, and fades in large groups ([Reer & Krämer](https://selfdeterminationtheory.org/wp-content/uploads/2021/10/2020_ReerKramer_SDTbasedLaboratoryExperiment.pdf)); Sea of Thieves caps a crew at four | Each task can be split; some cannot be done alone. |
| 10 | **Tension rises and falls.** | Left 4 Dead's Director and RimWorld's storyteller pace threat ([Wikipedia](https://en.wikipedia.org/wiki/Left_4_Dead)) | Nights differ; quiet stretches follow hard ones. |
| 11 | **Teach by doing, in the world.** | Mario's 1-1; tutorials help most in complex games ([Andersen et al.](https://grail.cs.washington.edu/projects/game-abtesting/chi2012/)) | No wall of text; each system is met in play first. |
| 12 | **Loops carry hours; arcs carry meaning.** | Arcs burn out after one use ([Lost Garden](https://lostgarden.com/2012/04/30/loops-and-arcs/)) | Each new story beat sits on top of a loop that repeats well. |

## 3. The loops

Brelm runs on five nested loops. Each inner loop feeds the one outside it, and each needs its own payoff.

| Loop | Length | What players do | Payoff | Fails when |
| --- | --- | --- | --- | --- |
| **The act** | Seconds | Shoot, swing, dodge, chop, mine, steer | A hit that lands hard; a tree that falls | Hits feel weightless; foes don't react |
| **The errand** | 5 to 15 min | Clear a camp, chase an event, loot a ruin, make an upgrade | Loot, a map mark, a ruin's story, a new part | Nothing on the compass; errands come only from menus |
| **The day and night** | One in-game day | Push out by day, get back or dig in by dusk, hold the night | Dawn reward; a named night survived | Every night is the same; the night is a tax |
| **The fire** | 1 to 3 evenings | Prepare, reach a dead beacon, hold its vigil, light it | New making tier, new land, a boon, a big moment | The beacon only shows a line of text |
| **The world** | 100+ hours | Nine beacons across the waste, the sea and the Far Shores, twelve great ones, an ending, the Second Vow | An ending you chose; a harder world to carry on in | Players run out of next steps before the ninth beacon |

**The rule between loops:** whatever a loop gives must be spent in the loop above it. Wood and red iron (errand) go into walls and arms (night). A boon and a new tier (fire) open the next land (world). If a reward has nowhere to go, cut it or give it a use.

## 4. The road through the waste

The beacons are the spine, and since 19 November the spine runs across the whole world. Fires one to five are lit in the waste; after the turn the Mouth's breath fouls the remaining bowls, and each needs a key from beyond the shore. Each fire opens a land, a tier and a new way to play, like Valheim's bosses. The tables below are the agreed plan from the [fun and polish review](https://claude.ai/artifact/YYqB16M1dZPE8QiuHLQyFv); the roadmap says which release builds each part.

**The lands, in order of danger**

| Danger | Land | Its hardship | Ward | Material | Great one |
| --- | --- | --- | --- | --- | --- |
| 1 | Ash Plains (where you wake) | None to speak of | None | Wood, stone, scrap | The Cinder Matron; the first vigil is the real test |
| 2 | Rust Dunes and Dead Forest | Heat; spores | Dust Veil; Spore Mask | Red iron; heartwood | One per land, lair placed per world |
| 3 | Salt Flats and Tar Marsh | Glare; tar | Salt Goggles; Tar Boots | Salt crystal; tar | One per land; the Tar Mother holds the marsh |
| 4 | Basalt | Burning stone | Ember Cloak | Obsidian | The hardest of the waste's six |
| 4 | The Grey Sea isles: Hrafnsey, Sunk Fen, Kalaja, Cogwright | Drowning, the deep, storms | Warm clothes, a lamp you can douse | Each isle's lost book | The Bell-Wound at the Kraken-Bell (its ichor makes Deep Oil) |
| 4 | The far sea: Quietglass and the Thousand Domes | The deep, the Kelp Forest | Lit sea lanes | Lens glass; dome steel | The Archivist; the Lantern-Breaker |
| 5 (after the turn) | The Far Shores: the Frostmark, the Sunward Reach, the Pale Steppe | Cold; thirst by day; getting lost | Frostfolk Sheepskin; Water Gourd; Rider's Bone Compass | Ice iron; sunglass; steppe horn | The Glacier Mother; the Dry River; the Spine-King |

Danger 5 exists only after the turn, and only on the Far Shores. It is set by place, never by distance alone, so no corner of the waste reaches it. Every ward is made from the lands before the one it guards, so you prepare at home before you sail.

**The nine beacons as milestones (proposal)**

Players light the beacons in any order, so each beacon keeps its canon effect, while the verb and the key go by **how many fires burn**.

| Fires lit | What it needs | New verb it gives | Opens |
| --- | --- | --- | --- |
| 1 | Beacon oil (Maud gives the first) | **Ride:** the cat saddle; strays can be tamed and ridden | Oilcraft from Benedek; the roads out of the Ash Plains |
| 2 | Beacon oil | **Survey:** the spyglass marks ruins and lairs from high points | The Survey; the dunes and the forest |
| 3 | Beacon oil | **Grow:** planters and settlers' fields | Settlers stay and teach; the cook's best meals |
| 4 | Beacon oil | **Travel:** the waystone network | The salt and the marsh |
| 5 | Beacon oil | **Sail:** the sloop (the Sloop-wright's book) | **The turn:** the sea opens; the Mouth's breath fouls the dark bowls |
| 6 | Deep Oil: lamp oil and the Bell-Wound's ichor | **Voyage:** the longboat (the Longboat-wright's book), eight seats | The far sea and the Lighthouse chain |
| 7 | The Fleet Log, from Quietglass, reached by a lit sea lane | **Discern:** hidden things and the unseen show | The Far Shores (danger 5) |
| 8 | The heart of any far great one | **Bulwark:** a lit beacon's blessing takes one blow a night | The deepest vaults; the lip of the Mouth |
| 9 (Stillness) | Three far coals, one from a shrine-bowl on each Far Shore | **Choose:** the Ferryman's Way | The four endings, then the Second Vow |

The raft stays free from the start, so the near isles and Lena's ferry tales stay open before the turn. The bigger boats, the far sea and the Far Shores wait for the road.

**Boat building (0.53, Stefan's choice on 31 December 2026).** The sloop and the longboat are built on the shore, not made whole at a bench. Each book teaches a keel, made at a workbench and laid down on dry ground near deep water, where it rests on a cradle. Anyone in the fellowship then adds the next stage from their own pack: the ribs, the planking, the mast and rigging (the longboat's oars go on with its mast), and the sail. The boat grows as each stage goes on. Once whole it is launched, and slides off the cradle into the water. A boat on the stocks cannot be boarded and shows no lamp. Each boat costs what it did made whole (the sloop 30 wood, 6 heartwood, 10 cloth and 6 scrap; the longboat 50 wood, 12 heartwood, 14 cloth, 10 scrap and 2 salt crystal), so the road's pace is kept, but the cost is split over hands, which fits *Walk together*. The raft stays a quick bench make. Boats made whole before 0.53 and still carried in a pack launch as before. The Wrights' Yards and the galleon (Wider world) are still for later and would build on the same stocks.

**The Lamp-Horse (canon, approved 25 December 2026).** The waste's last engine: a two-wheeled iron horse that burns lamp oil. It was built by **Wendel Brand**, the younger brother of Cogwright's Engine-Master Ottilie Brand. When the Wrights sailed for the waste, Wendel jumped ship on the salt coast. He had no faith, like every Wright, but he had watched the dark take the oil carriers on foot. So he built a shed on the hard white salt flats and set out to make a horse of iron that could carry beacon oil faster than any cat. He finished the engine and one wheel. He lies under a cairn of salt blocks behind the shed, with a lamp on top that someone still fills. He was already gone when his sister locked the Engine Vault without looking back.

- **When and where.** It opens at **four fires**, with the salt and the marsh. **Wendel's Shed** is a ruin story on the salt flats. It holds *The Ledger of the Iron Horse*, Wendel's crate of engine blocks, and the half-built frame, which can be seen from the road. Wendel found the blocks together before the fall, bored alike for one great piston: each pilgrim who opens his strongbox takes one, so every pilgrim of a fellowship can build a Lamp-Horse of their own (0.52, Stefan's choice on 30 December).
- **Built piece by piece.** The ledger teaches five parts made at the workbench:
  - the frame (red iron, scrap iron);
  - two wheels (heartwood rims, iron spokes, hide tyres that wear and are remade);
  - the tank (scrap iron sheet sealed with tar, holding three flasks of lamp oil);
  - the engine (one of Wendel's engine blocks, which are found and never made, plus clockwork and lamp oil);
  - the seat and bags (hide and cloth, carrying a few stacks).

  The machine stands in the shed, or at the camp once the frame is carried home, and grows as each part goes on.
- **How it rides.**
  - Fast on hard ground: roads, salt and ash. Slow in sand, marsh and forest, where it can bog down and must be pushed out.
  - A flask of lamp oil lasts a few kilometres. Running dry leaves it where it stands.
  - It is loud. Foes hear it from far off, and at night the engine drowns out the road's warnings, so the quiet cat stays the better ride in the dark.
  - It never goes through waystones, on boats or into deep water. It is a land machine for the home lands.
  - Each pilgrim rides their own. (A seat for one behind is for later.)
  - It is good for several hours of riding and cheap to keep (0.52, Stefan's choice on 30 December). The hide tyres last about six hours of riding; worn through, it rolls on its rims at a little over half its pace. Only a great one's blows hurt the iron, and enough of them wreck it. Both are mended where it stands, from the pack: 2 hide for new tyres, at most 8 scrap and a hide for a wreck. Nothing is lost for good.
- **Its name.** Wendel's ledger calls it the Iron Horse. The road calls it the Lamp-Horse. A line from the ledger: "Ottilie says an engine needs a stoker. Mine needs a fool to hold on. I am the fool. Day nine: the wheel holds."

**The Rag-Bag (canon, approved 26 December 2026).** A makeshift airship: a small boat's hull hung under a bag of patched grey sailcloth, lifted by a lamp-oil burner. Nobody who sees it believes it will fly.

- **Where it comes from.** Castellan Dren of Kalaja believed the enemy would come by air as well as by sea. He paid the Wrights of Cogwright to build him a watch-bag: a hot-air bag on a long rope over the keep, so a lookout could see what was coming before it came. The garrison laughed at it, and a winter gale took it out to sea. The Wrights' drawings for it, *The Wrights' Lift-Book*, show how to make a free one from a boat's hull, sailcloth and a burner. Gaffer Brine of Brine Cove found the book folded in an olive dome, with what was left of the bag.
- **When.** Gaffer has the book for you once you have finished your first near isle (Hrafnsey, the Sunk Fen, Kalaja or Cogwright, in any order): once its heart has been searched and its lost book found. Older worlds that have done so already get the tale at once. He says: "You saw one isle through. See the rest from above."
- **Built piece by piece.** The Lift-Book teaches five parts made at the workbench:
  - the hull (wood, heartwood, cloth), set down on open ground or at the shore, where the craft grows as each part goes on;
  - the bag (cloth, hide for patches, tar to seal the seams);
  - the rigging (cloth rope and scrap iron rings);
  - the burner (scrap iron, clockwork, lamp oil);
  - the ballast and propeller (wood, clockwork, scrap iron, sandbags).
- **One to a world.** The fellowship shares it, as it shares a boat.
- **How it flies.**
  - Four seats and four stations, as on the sloop. The **helm** steers, cranks the propeller and sets the height. The **stoker** feeds the burner, so it climbs twice as fast and burns less. The **lookout** sees what moves on the ground and the water far off and calls it. The **gunner** holds a swivel gun, shots a third harder.
  - It goes with the wind, about as fast as a sloop before it. Against the wind the propeller gives slow headway.
  - It flies low: up to about 80 m over the ground or the sea.
  - Lamp oil: a flask lasts about two kilometres aloft, and the burner holds four. A lone pilot can fly it, but it sinks unless the helm keeps the burner going, and it burns more. Running dry brings it down slowly where it is.
  - It sets down on open ground or on the water, and is stepped off only once it is down.
- **What it costs to fly.**
  - Storms push it down and toward the nearest shore, as they push boats.
  - Shots and blows that strike those aboard hole the bag. It is mended where it lies with cloth and tar. A burnt-out bag brings it down; it stays where it fell, and nothing is lost for good.
  - The burner is a lamp. At night it is seen from far off, and far out over the sea it draws what a lit lamp draws.
  - It carries people, not cargo: cargo is heavy. Nobody may board with beacon oil, an ember, a key, ore or far materials in the pack, as at the waystones. Cargo still goes by road and sea.
  - It may go only where the road has opened the sea: short of the far sea before the fifth fire, and never over the Far Shores before the seventh. Past that, the wind drives it back.
  - It never goes through waystones. The Grey Wyrm cannot reach it in the air.
- **Its name.** The book calls it the Lift-Barge. The road calls it the Rag-Bag, and so does the game. A line from the book: "Dren asks how high it goes. High enough to see what is coming. He did not like that answer."

**The city's attractions (canon, approved 30 December 2026).** Saint Hesk's Crossing is the one place where effort on the road turns into things nowhere else has: the Guild Exchange's weekly slate, the pit's ten-rung ladder and Crispin's book, Dagny's bounty board, the Pilgrims' House a fellowship can buy at standing 8, Cloth-day's far goods and Percival's grille, and the Sluice, a 2-salt water-race down to the river pool. Each pays into the road or the night, shows in the world, and can be shared by friends. The rules and numbers are in the Day books tab, Saint Hesk's Crossing, "The city's attractions".

**The Guild Post (canon, approved 27 December 2026).** Riders of Saint Hesk's Crossing on lamp-horses, who carry wares from the city to a pilgrim's camp. Each wears a cube-shaped bag of dune-blue cloth on their back.

- **Where the engines come from.** The Lamp-Horse is the waste's last engine until the Engine Vault is opened. Tibbe the Stoker, alone in the vault for sixty years, cast spare engine blocks to keep his hands busy, for engines nobody would build. Orla buys three for the Crossing. In the game, until Tibbe's tale (*The Last Stoker*) is built, the blocks wait crated in the vault's iron chest, where Lena's key was.
- **Who rides.** The post is Orla's. She spent her life keeping three slow wagons on the road, and the riders are what she would build if she had engines. The Guild pays, because a price is a promise. Riders wear the Road Wardens' grey road-coat without the red crest, so they read as the Crossing's but not as its soldiers. Their lamp-horses are painted Guild indigo with brass.
- **When.** *The Guild Post* is Orla's tale, offered once Lena's *What the Ferryman Saw* is done (the Engine Vault opened). Bring the crated blocks from Cogwright to Orla by sea and road, never by waystone. The post opens when she has them.
- **Ordering.** At Orla's yard, by day, Orla offers three of the day's bundles: a few stacks of market goods each (camp stores, lamp stores, road iron, salt-pan goods, or Guild trade goods to sell on elsewhere). A bundle costs the market's price and a fifth more for the carriage. Each pilgrim has one order on the road at a time.
- **Where it goes.** To the campfire by the pilgrim's bedroll. The camp must be in the home lands, within about a kilometre of an old road, with no water to cross.
- **The ride.**
  - Riders ride by day only. An order taken before two in the afternoon leaves at once; a later one leaves when the gate opens next morning.
  - The rider takes the old roads, then goes off the road to the camp, and is marked on the compass when near.
  - The engine is loud. Past halfway, with a pilgrim near, a rider is set upon as the caravan is, and stands until the foes are down. Those who hold the road with the rider are paid a little coin and standing at the Crossing.
  - With nobody near, a rider is sometimes driven back. The goods come next morning at no charge. Nothing paid for is lost.
- **The drop.** The rider swings the bag down and sets a blue post-crate by the fire. It is a chest of sixteen places until it is emptied, then it folds away.
- **Between camps (approved 28 December).** Once the post is open, a **post box** can be built at camp (wood, cloth and a bar of iron). Leave up to eight stacks in it and choose another of the fellowship's camps, your own or a friend's: any campfire with a chest or a bed by it, at least 150 paces away. The rider takes the goods into the bag at once and carries them, straight over open ground when the camps are near or by the old roads when they are not, to a post-crate by that camp's fire. The carriage is 6 salt and 1 more for each hundred paces of the way. The same rules hold as for an order: by day only, one ride on the road for each pilgrim, set upon past halfway, now and then driven back, nothing lost.
- **The bag.** A cube about half a metre on each side: oiled canvas over a light ash frame, dyed a light, deep dune blue (`#5EB4F5`, the Rust Dunes' "bluest cloth in the waste"), with a brass Guild buckle and a strap-down lid. Worn corners and salt-stain, in the painted style. No lettering and no mark but the buckle.
- **Wendel's lamp.** The first rider to bring a pilgrim's post says she fills the lamp on Wendel's cairn when she passes the salt. Somebody should.
- **Lines.** Orla, taking an order: "Name the goods. The rider leaves from my yard. A fifth for the carriage, and it is fair." Too late in the day: "Too late for today. It leaves at first light." At the drop: "Post from the Crossing. It is paid. Mind the crate, it folds." Set upon: "They heard the engine. Hold them, and I will wait." Driven back: "I turned back. Your goods come tomorrow. No charge."

**The Sweetwater Mariachi (written 29 December 2026 at Stefan's request).** A travelling band of six from the Sunward Reach, who walk the old roads from one town to the next and play at its hearth each evening. Every song they play is made by code and never played twice. Their story is in the road ledger (band 25) and their lines in Road lines (section 13).

- **Where they are.** Worked out from the clock and the world's seed, never simulated, as the day's caravan is, so every machine sees them in the same place. Each evening's town is joined to the last by an old road, chosen by the seed, and never straight back the way they came unless the road ends there. On the first day they are at Saint Hesk's Crossing, where Orla's caravan left them.
- **By day.** They leave an hour and a half after first light, after the caravan, at an easy walk. On a long road they walk faster, so they are in an hour before dusk. They walk in file with their instruments slung, and are not marked on the compass: ask a town's folk ("Seen the band?") and they say where the band is and which way (0.51.1, at Stefan's request). Walk beside them and one of them says a line, once a day. Nothing sets on them on the road (the ledger says why).
- **In the evening.** From a little after dusk until about half past eleven they stand in an arc on the gate side of the town's fire, facing it, and play. A song starts every hour and a quarter of the clock (about two minutes of play), so an evening holds two to four songs, each a minute to a minute and fifty seconds long. Between songs they bow while the townsfolk by the fire clap, check their tuning if there is time before the next, and stand with their instruments ready, talking among themselves.
- **Waiting.** Before the evening (and in the morning, before they leave) they wait at the fire: Chayo with a cup, Benito warming his hands, the other four sat on the ground with their instruments beside them, talking one at a time while the rest turn to listen. Come up to the fire and one of them says a line, once an evening. Twenty minutes of the clock before the first song they get up, take their places in the arc and tune, and are heard: the violins draw their open strings, flat and then true, the guitarrón tries its low string, the trumpets warm a long note and run up to it, the vihuela strums, and all of them hold the song's home chord softly, ready.
- **The clapping.** When a song ends, the townsfolk within about 26 paces of the fire stop where they are and clap for a few seconds, and the clapping is heard from the fire.
- **The songs.** Each song is made from the world's seed, the day and its place in the evening, so every machine hears the same song at the same moment and no song comes twice. It is one of four kinds: a son (6/8 against 3/4, quick and stamping), a ranchera waltz, a ranchera polka, or a slow bolero, mostly in a major key and now and then a minor one. Its shape is the band's own: the trumpets call it in, the two violins sing a verse in thirds, the trumpets answer where the violins hold, a chorus, and the ending everyone knows (the home chord held, a breath, two short hits). The guitarrón plays root and fifth; the vihuela strums. Its name comes from the town, one of its people, the next town on the road or the Reach ("Salt and Sweetwater", "The Ballad of Maud", "The Road to the Lantern Well").
- **Hearing it.** A song is heard from about 140 paces, fading with distance, on the Music slider. The waste's own gentle music keeps quiet under it; the fight, vigil and night pieces do not. Before each song Ramiro says a line, and the song's name and kind are shown.
- **What it gives.** Stand within about 28 paces of the fire through most of a song and, when it ends, the dread lifts and the nerves are steady for 90 seconds: "The last note goes up with the smoke. The night feels further off."
- **Nothing is saved.** Where they are and what they play come from the clock and the seed alone.
- **Not yet built.** Talking to them; asking for a song; the band at a pilgrim's own camp or a settler town; Luz's book as something to read; a tale of their own (the ledger's open turn).

**Rules for the fouled bowls and their keys** (from the impact review against the code):

- **A key cleans a bowl for good.** Once its key has gone in, that bowl stays clean even if the fire later goes out (Mother Ruth's bargain, the Second Vow's guttering). Keys go by the most fires that have ever burned in the world, so nothing is paid twice.
- **A key is spent only when the vigil holds.** If the vigil fails, or the host leaves mid-vigil, the key and the oil go back to whoever kindled it. Nothing on the road can be lost for good.
- **Ember runs need the key too.** An ember carried to a fouled bowl takes only once its key is in.
- **Keys are ordinary items.** Deep Oil, the Fleet Log, a far heart and the far coals sit in a pack like anything else, so a lone pilgrim can carry them. They cannot go through waystones; they travel by sea.
- **Keys can always be had again.** The Bell-Wound and the far great ones return to their lairs after three days, and their hearts and ichor drop for each player. The ichor is also left in the Kraken-Bell's tower chest, so a player who was not close when it fell still gets it.
- **The road points at what is needed.** What now, the compass and the beacon sightline say "needs Deep Oil" (or the Log, a heart, the coals) instead of sending players to a bowl they cannot yet light.

Each lighting gives the fellowship a big moment (a pillar of light, the music swelling, the sky brightening), the verb above, and each player a boon chosen from three. Half the boons are now verbs, not percentages (section 7). **Credit:** the boon and the full gift go to everyone who stood within 250 m when it caught and to everyone who fought at its second front; nobody who helped is told they were not there. Second fronts only rise with five or more, so in smaller groups standing near is all it takes. A player who missed it can still keep a vigil at the lit beacon later for its boon and the rest of its gift.

**The Hardmode moment.** In Terraria, beating one boss permanently rewrites the world: new ores, new foes, old gear outgrown ([Terraria wiki](https://terraria.wiki.gg/wiki/Hardmode)). Brelm's version is **the fifth fire**. When it burns, the sea opens, the seventh-night raids come up out of the water, champions walk every land past the first ring, the whirlpool shows on the horizon, and the Mouth breathes on the dark bowls so that the rest of the road must be won beyond the shore. A fifth danger tier, five far materials and a fifth work step for arms wait there. Players should feel a second game begin around hour 30.

**Distance and travel.** Distance is what gives an open world its stakes, so travel is earned in steps and cargo stays physical, as Valheim keeps ore out of its portals ([Gamepressure](https://www.gamepressure.com/newsroom/valheim-devs-said-no-to-metal-teleportation/z02f3e)).

| Stage | How you move | What it costs or limits |
| --- | --- | --- |
| Start | On foot; the raft for the near isles | Night and dread make every trip a choice |
| Fire 1 | The riding cat: a little faster, a sprint on its own breath, comes when whistled | Food and the cat's breath; cats tamed in older worlds are kept |
| Fire 4 | Waystones: two of one name link | One end must stand within a lit beacon's ground or a town. Both on the same land: the waste and its near isles count as separate lands. Never with beacon oil, an ember, a key, ore (red ore, ice ore, red iron, salt crystal, obsidian) or far materials in the pack, and never while riding |
| Fire 5 | The sloop, four seats | The deep, the Grey Wyrm, the Lamp-Eater; danger rises with distance from shore |
| Lit lighthouses | Sea lanes: safe roads over the water. A far isle's waystone links to the waste only when both lighthouses on its lane burn | Each lighthouse needs lamp oil and a hold against the sea |
| Fire 6 | The longboat: eight seats, rowers, long voyages | Needs a crew; the way to haul far materials home |

The rule behind it: **people travel fast, cargo travels by road and sea.** Hauling, caravans, escorts and the ember run all stay real jobs. A waystone whose anchor beacon goes dark dims and says why; it is never deleted.

## 5. The hundred-hour arc

A world should last 100+ hours for a fellowship of four, and no stretch should run longer than an evening without a milestone. Hours are targets for a group playing together at normal pace.

| Hours | Stretch | Story act | What fills it | The milestone that ends it |
| --- | --- | --- | --- | --- |
| 0 to 1 | **Cast out** | Act I | Storm arrival, Cinderwick, the first walls, the first night, the first vigil | Fire 1 within about 30 to 40 minutes; the cat saddle |
| 1 to 13 | **The ash and its edges** | Act I to II | Town work, the first ruins, the dunes and the forest, wards, red iron, the first great ones | Fires 2 and 3; the spyglass and planters |
| 13 to 35 | **The six lands** | Act II to III | Salt, marsh and basalt, settlers, trades, safe roads, seventh nights, the near isles by raft | Fires 4 and 5; waystones and the sloop; **the turn** |
| 35 to 68 | **The Grey Sea** | Act III | The four isles, lost books, the Drowned Fleet, the Kraken-Bell | The Bell-Wound falls; Deep Oil; fire 6; the longboat |
| 68 to 79 | **The far sea** | Act III to IV | The Lighthouse chain, sea lanes, the Kelp Forest, Quietglass and the Thousand Domes | The Fleet Log; fire 7; the Far Shores open |
| 79 to 99 | **The Far Shores** | Act IV | The Frostmark, the Sunward Reach, the Pale Steppe; danger 5; far materials; Far-forged arms | A far great one's heart; fire 8 |
| 99 to 143 | **The three coals** | Act IV to V | A shrine-bowl on each Far Shore, a far coal from each carried home across the sea | Fire 9: Stillness |
| 143 to 146 | **The lip** | Act V | The Ferryman's Way, the Tenth Hall, the vote at the page | An ending |
| 146+ | **The keeping** | After | The trophy hall, bestiary and map completion, roaming great ones, bounties, festivals, renown, the Second Vow | Self-set goals; a world with new rules |

*Hours updated 2026-12-06 (0.35) to what the road bot measures at normal pace on fresh worlds. That pace includes the side work a normal fellowship takes on, and comes to about 130 hours to the ending. Steve chose to keep the road this long rather than trim it. On 30 December (the systems review) the late fires' hours were moved again to the road bot's normal pace on two fresh worlds (fire 6 at 66 and 70 h, 9 at 144 and 142 h), at Stefan's choice: the road there is long but never empty (no stretch without a new goal past 17 minutes).*

* A group that skips the side work (wanted hunts, festivals, far places) ends sooner, and a rush still ends in about 17 hours.*

These are targets, to be checked with the playtest log. If fires 1 to 5 go much faster than 30 hours in play, slow the waste (keys for fires 3 to 5 from its own great ones) rather than lengthen the sea.

**Why the middle matters most.** Valheim's Steam stats show about 13% of owners built a house and under 1% beat every boss. Most players live in hours 1 to 30, so that is where the most milestones, events and polish should go.

**The far lands filled (0.31).** Every far land now has its own places in place of generic ruins, a delve whose keepers rise inside, a second place of the living (Rimefold, Shadewell, Hornring, Lens Camp, Hatch Post) and an event of its own. Hours 55 to 100 are now spent in lands that each feel different to search, not in one ruin kit repeated.

**Births (0.31).** Births are a slow arc laid on loops the fellowship already runs: safe roads, the cat and the base fire. They pay in meaning, not materials (rule 12). The first kit can come within the first ten hours, once beacon 1 gives the cat. The first town children arrive in hours 5 to 15, as the home towns' roads turn Safe. Through the six lands and the Grey Sea (hours 12 to 55), a town you keep gains about one child per five good days, none in the Salt Frost, up to four, so its "Born here" record becomes a visible score of where you held the roads. By the far lands and the keeping (55 to 100+), the first children greet you by the names you gave them. Nothing needs daily care: the cat is fed three days ahead, and towns need only their roads kept. A player's base can have up to two children too, once two or more settlers live at a snug, lit fire with food in its chests. Each good dawn eats one food, so a base that keeps a stocked chest grows a family of its own. In co-op, friends see your kit at your heel.

**Road keys and far milestones (0.32, measured by bots).** The road bot found the home stretch too quick (beacon 5 near hour 10) and evenings in the far lands thin on milestones. So the Order warded the third and fifth bowls: each takes oil only after a home great one's trophy goes in first, a different great one each time, which ties the home lairs to the beacon road. In the far lands, finding every place of one kind (every barrow, every kurgan) is a **survey** paid in coin and skill, and the whole land surveyed pays more and gives a storied fitting. Each delve's chest holds one **named find** of its own. These give the far-land evenings goals worth naming. In worlds begun from 0.32 the beacons are spread out: the first two stand in the old middle, six round the rim of the wide waste (one every sixth of the way round, 1.1 to 1.5 km out) and the ninth beyond Gallowmere. The road now crosses every land, and since danger rises with distance from the start, the later home beacons sit in harder country. Older worlds keep their beacons.

**Far tales and known lands (0.33, measured by bots).** Each far land's people now tell two tales, the second opening when the first is done, sending the fellowship to that land's own places; which barrow or tree changes per world. On the way to a whole survey, a far land also pays in steps: a quarter, half and three quarters of its places found each give some of its own stuff, fittings at the later steps, and standing in its towns (toward a free bed, a gift and a warden's name). On two bot worlds this lifts a normal playthrough from about 70 to about 85 milestones. Evenings under 3 milestones fall a little (to 13 to 15 of 29); the thinnest stretch left is the home waste between beacons 2 and 5 (hours 5 to 12).

**Known home lands (0.33).** The six lands of the waste grow known in the same steps as the far lands: a quarter, half and three quarters of a land's ruins found each pay its own stuff (lamp oil on the Ash Plains, red iron, heartwood, salt crystal, tar, obsidian), fittings at the later steps, and standing in its towns. The road bot now also plays the home towns' tales, which it had skipped. With both, a normal playthrough on two bot worlds runs about 75 hours with about 94 milestones, and evenings under 3 milestones drop to 10 to 12 of 30 (from 15 to 18).

**The Order's day-books (0.34).** After the fourth fire, Ione the gravekeeper asks why the beacons went out. The dead remember the Order's three keeps on the edges of the hard lands (the Salt Flats, the Tar Marsh and the Basalt Heights), where the keepers wrote in a day-book every night, and the night each fire was put out, and who carried the sand. She marks the keeps, which stand far out at danger 3 to 4, held by each land's own forms, and asks for the three books; anyone in the fellowship can hand one in. When all three are in, she reads out that the fires were put out by hand by people from Gallowmere, and the road goes on to Corvin. This puts a trip across all three hard lands before the fifth fire. The road bot now also plays the isle tales, rafts, the base and its settlers, town pleas and the Tenth Hall ending: a normal playthrough on two fresh worlds runs about 99 to 100 hours, with beacon 5 at hour 24 to 26 and the page at hour 99.

**Wanted (0.34).** From the second fire on, every town puts a price on a named champion of its own land ("Sull the Soot-Handed", "Mother Kell the Bog-Fed"). A town posts one notice at a time, four in all, and the next comes a day after the last is paid. Each named one waits 300 to 900 m from its town at danger 2 or worse, and rises with two to four escorts when the fellowship comes near. It leaves a mark that pays coin and standing when brought back, and every third one hunted in a land also pays a fitting. The town writes the name in its record. The far reaches and the Far Shore towns post once the fellowship has reached them. This gives the home middle and the far lands short hunts that each end in something.

**The Drowned Fleet by name (0.34).** The grey ships that sail the Grey Sea on quiet nights are now six named ships of the old Lamp Fleet. They are met far out, away from any lit sea lane, and the first one not yet found comes first. The first time a ship's hold is opened, it gives up that ship's keepsake, a named find counted in the journal ("Ships of the Drowned Fleet: n of 6"). They are the Grey Sea's night-time moment between the isles and the Bell-Wound, and they keep coming on the long crossings to the Far Shores.

**Measured (0.34, two fresh bot worlds).** The bot now also lights lighthouses, builds the longboat, boards grey ships and takes up wanted notices on the way. A normal playthrough runs about 117 to 122 hours with about 142 milestones. Beacon 5 comes at hour 32 to 34, and the ninth at hour 115 to 121. About 2 in 5 evenings still bring fewer than 3 milestones. Wanted adds hours and milestones at about the same rate, so it lengthens the road more than it thickens thin evenings.

**Festivals (0.35).** On the first day of every season, one town keeps a festival: Naming Day in the Thaw, the Long Day games in High Ember, Lantern Night in Ashfall and the Hearth Feast in Salt Frost. The host picks a town the fellowship knows whose roads are Safe, never the same one twice running, and the season's warning names it the day before. From dawn to dusk the town hangs bunting round a bigger fire and its folk gather there. Each pilgrim does one short thing: bring a gift, run the posts, light a lantern or bring food. It pays standing and a reward that fits the festival, and it is a moment of its own, with a title, experience, and a line in the journal and in the town's record. It is a milestone within reach of home, and it rewards keeping the roads safe. On the road bot a normal fellowship keeps 8 or 9 festivals in a playthrough.

**The shrine-bowl trials (0.35).** Once eight fires burn, one of each Far Shore's people tells of their shrine-bowl, and another hands over its oil: Halvard and Orm on the Frostmark, Marah and Ennis on the Sunward Reach, and Mother Ileana and Yeva on the Pale Steppe. At the bowl you pour the oil and keep the flame for nearly two minutes while the shore's own forms come at it in waves. Last comes the bowl's warden, a named champion who kept the bowl after the Order stopped coming: Hrimkell, the Glass Abbess or Old Tarkhan. Kept, the bowl gives one coal and pays standing, experience and the teller's gifts. After dark, that shore's forms trail the coal until it is carried off the shore. This fills the three-coals stretch (hours 92 to 128), which before was three one-oil stops.

**Vigils of their land, and the Voice Below (0.35).** Every beacon vigil now draws on the forms of the land it stands in and that ground's danger. The first stays gentle, salt vigils bring Salt-Bones and riflemen, and forest vigils bring Weavers and Haulers. Once the Mouth has fouled the dark bowls, the drowned climb up out of the dark at those vigils every third wave. The ninth vigil is the climax. The Voice Below rises at the lip and tries to smother the flame, and the fellowship must break each smother by striking it hard; three that land put the fire out. Gallowmere's people hold the line behind the bowl. The flame holds only when the Voice falls, with a title card, the battle music, and the Keeper's Lamp for the trophy hall.

**The Far Shores, each its own (0.35).** The Far Shores no longer run on four copies of the same place. Every far kind of place has nine or ten stories, and some point the way to the next place or a rare one. Far chests roll their own land's table: its stuff, plenty of rifle rounds, shells and rockets, salve, the land's trinkets and now and then a fitting. Each far land has one or two rare places with a named find, opened either by beating a guard or by a small rite (lay a ring, tie a rag, light a lamp, turn a mirror by day): the Ice-Bound Longship and the Law-Rock, the Mirror Tower and the Stranded Barge, the Horse-King's Cairn and the Stone Herd, the Glass Garden, and the Command Dome. The Domes gain the pillbox, so they cycle three kinds. Each shore has herds to hunt and one hunter that hunts you (Rime Lynx, Dune Cat, Steppe Wolf packs), and their pelts are wanted in the far towns. Far errands ask for the land's own goods and pay as danger 5 should, and roaming events pay more the higher the danger.

**The road keeps paying (0.35).** Each far land teaches its own gun-work through a gun-book found in its ruins or bought in its towns, and every far part buys one thing at the price of another (whale-bone stock, ice-iron barrel, sunglass scope, sun-bronze receiver, horn grip, rider's stock, lens-glass sight, hushed barrel, dome-steel receiver and rounds). The seventh fire brings the Far Lights home (lens lamps, dome-steel barricades, dome-steel walls), and the eighth brings the Long-Hearth (a fire that never goes out, pelt beds, ice-iron walls). Levels run to 50 (42 until 0.43), with one late skill in each tree from level 31; on the road bot's normal pace level 30 lands near hour 61, level 42 near hour 109 and level 50 near hour 138, at the end of the road. Half of what you earn out there also builds renown, and the far towns repay it with the Far-Walker name (about hour 77), a fifth off (92), hearth-right in every far town (107), and at last the Far-Walker's Mantle (120), near the end of the road.

**Folk of the near isles, the fen's own foes, the Lamp-Mother (0.35).** The near isles now have people, but no towns: three lone dwellings (Keeper's Croft on Hrafnsey, Brine Cove on Kalaja, the Stilt House on the Sunk Fen) whose folk trade a little and each give a tale. Each tale is a different kind of job: ferry Ketil across to the mainland, hold Nell's wreck through a night, choose who gets the olive ship's book, or hunt Old Mossback in a fen channel. The Sunk Fen has its own two foes: the Mire-Grabber, which rises at your feet and roots you, and the Bog-Light, which walks you toward it while you look at it. Watch the water, and look away from the light. The seventh key, the Fleet Log, is won by boarding the Lamp-Mother on Quietglass and beating her drowned captain. The eighth bowl now wants a heart from a Far Shore great one (Glacier Mother, Dry River or Spine-King), so the shores lie on the main road. Three late-comers in the far towns, Corra Hale at Lens Camp, Brynja the skald at Hearthholm and Sabri the mirror-tender at the Hanging Town, add tales past hour 62.

**The Round, the open sea and the Last Order (0.35).** Between the third fire and the fourth, the home waste gets its own rare places: the six stations of the Round, one in each land, at danger 1 to 3 (the Lamplighter's Grave, the Sunk Caravanserai, the Sleepers' Oak, the White Choir, the Causeway of Doors, the Glass Forge). Each is a short scene with a guard or a small rite, and a named find that does one small lasting thing while carried; five keep off their land's hardship the way its ward does, and the Ash one makes new places teach more. Nearby ruins carry a pilgrim's mark that points the way. Hob, an old pedlar who walks the Round, gives three tales that send you from station to station, and he moves on after each. On the open Grey Sea toward the Bell-Wound (hours 50 to 70), a crewed boat meets sea events every 20 to 30 minutes from the fifth fire: a ghost-light to run down before dawn, a whale pod to follow, a sinking boat whose folk you pull aboard (one may settle at your fire), and storm flotsam to haul in while weed eels come. Three sea rare places (the Drowned Bell-Buoy, the Sea-Stack Eyrie, the Ebb Chapel at low water) and Ronja Greywake on the Grey Ferry, whose tale pays a vane and a chart, fill that water. The eighth fire now leads to the Thousand Domes: Dren's last order, sealed in the Command Dome, tells Sigrun how the ninth flame is held against the Mouth. Renown comes with the first far trip, because the first far town has watched your fires, and the Far-Walker's Mantle arrives around hour 110. The olive ship's book now goes to Nell at the cove, and Solveig's thanks come by letter.

**Last beasts, the waste's ruins, and the pace of the road (0.35).** Quietglass and the Thousand Domes have beasts now: pale hares, glass-back beetles and the lens-eyed stalker on the glass; shelter goats, grey crabs and packs of shelter dogs on the bunker coast. Their pale pelts and crab shells are wanted by the far errands. The old waste ruin kinds each have ten stories (some pointing to the nearest ruin) and three looks, picked so near neighbours differ, and when a ruin's guard rises something may be happening there: a squatter, a wired cache, a nest. To keep the road near 130 hours without cutting anything, lit beacons now keep the roads of towns within about 700 m (they slip 1 a day instead of 3, so a lit land asks for fewer pleas); Hob walks on ahead as each of his tales is taken up, so the Round is walked once and never back; and Sigrun sends the fellowship to Halvard in the same hall after reading Dren's order, so the Frost Bowl trial is taken before sailing back. On the road bot, a normal-pace playthrough now runs about 129 to 135 hours.

**Beacon 5 on time, pleas as moments (0.36).** Beacons 4 and 5 (to about hour 35) are the road's own: the keeps' day-books and the two fires. Hob tells his first tale of the Round after the third fire; the rest of the Round waits until five fires burn, so it fills the Grey Sea stretch instead of holding up the sea opening. Home towns' tales are done as the road passes their places, not as detours. Pleas are moments rather than upkeep: a land sends at most one a week, no two come within three days, and a town in reach of a lit beacon does not plead unless a raid camp stands near. Each plea is one of eight short tales with a marked trouble out on the town's roads and a gift when answered; expect about 12 to 17 over the arc.

**The Still Star and the Ninth's Keepers (0.36).** Between the sixth and ninth fires the late road gets two linked strands. Lens Camp raises the Still Star over three tales: the Order's lens blank from a lens works and panes of lens glass from the sixth fire, then an ice-iron cage and a night-long hold against the drowned from the eighth. The tower visibly grows at the camp's edge, and its beam shows far out at sea. From the seventh fire the Mouth's three heralds, the lost keepers of the ninth beacon (Ebbe the Bell-Keeper, Mother Saltire the Oil-Keeper, Ottilie the Lamp-Keeper), roam the Far Shores round their bowls and move every second dawn. Each one beaten gives up a brass name-plate, handed in to Brynja at Hearthholm. With all three she goes south to Gallowmere and makes the Lay of the Ninth and stands on the lip at the last vigil, and the flame can bear one more smother. On the road bot a normal-pace playthrough now runs about 131 hours, with beacon 5 near hour 34 and the ninth near hour 130.

**Named goals early, three kinds of keep (0.36).** The first hours have named goals of their own. From the first fire, Old Hal at the Kiln teaches the pilgrim to make iron one piece at a time: scrap plate, a ward, then salt-crust plate, each shown to him a step and a milestone. Where the next fire stands in hard ground, Wren sends the fellowship to break a camp on the way first. After the fourth fire the three day-books no longer repeat one errand: the Salt Keep is a fight with its last keeper, Brother Aske; the Marsh Keep is a riddle answered at Ione's; the Basalt Keep is a night spent keeping its fire. A wanted notice never takes a tale's place in What Now, and Sell all trinkets never sells keepsakes, named finds or Order Coin.

**Three bowls, three kinds of night (0.36).** The coals are no longer one loop played three times. The Frostmark is a stand: hold the bowl and stand in its light when Hrimkell breathes. The Reach is a run by daylight with the dust wall behind you and the Glass Abbess in the road. The Steppe is a hunt on the cat after Old Tarkhan's ghost herd, faster than any runner. Sigrun's word at seven fires puts the fellowship on all three shores before the eighth, so the coal trips are returns to known places. Each bowl tale, and the Lay, ends with a choice that pays differently and leaves a mark: a bowl that needs no oil, or a name-post at Gallowmere or Hearthholm. The ten lighthouses are five kinds of night at sea: fog that gutters the lamp, a wreck to strip for glass, a lamp of oil and a lamp of glass, eels by day and the drowned by night, and the grey horses.

**After the page (0.36).** The waste is kept, not finished. Three epilogue tales open at once (Lena's Ferry, the Lamp on the Point, the Round by Firelight). Every second dawn a known town raises a stage of a new house and asks for timber, stone or cloth; every sixth night the towns go up to the beacons with lanterns (the Night of the Fires); each town posts a harder round of wanted notices for the keeping. Named finds become a collection on a keepsake shelf, set by set, with a step of renown for them all, and the Drowned Fleet's six keepsakes laid at the Still Star's foot bring the grey ships home to anchor. Renown past the mantle gives the Keeper's Hearthstone, the Cat's Torc and a sixth trophy place, then a repeatable gift from the towns.

**Sigrun's shores and the eighth on time (0.36).** At seven fires Sigrun asks the fellowship to look on all three Far Shores before choosing a heart. Looking can be a landing or a pass under the shore by ship, where each herald's white light shows from the deck. Once a heart is in the pack the choice is made: the shores not yet seen stay as goals, and the eighth can be lit at once (about hour 92). A fellowship heading home with a heart takes in only what lies near the great one's lair; the shores' long first sweeps (towns' tales, delves, hunts, rares, heralds) come with the three bowl trials after the eighth, so the far content fills 8 to 9 rather than piling into 7 to 8 (the ninth near hour 128, total about 130).

### In game (0.37): the third review's fixes

- **Wanted notices go by a way.** A named one stands its ground, walks between two ruins (a day at each), comes out only at night, sits on a cart it robbed (the town names what was taken), or is the Ninth's man of a Far Shore with a bowl (a town's fourth notice). A town's first notice always stands.
- **From the seventh fire,** home towns post harder notices, further out and always paid with a fitting, so a trip home still pays at level 40.
- **The far ruins have happenings too.** Nests hold the land's own forms, caches hold the land's own stuff, and squatters speak of their land. After eight fires, the waste's squatters talk of the sea and the bowls.
- **Each Far Shore with a bowl has a second event.** On the Frostmark, a crew walks home to Rimefold. On the Sunward Reach, a mirror flash is bait for striders. On the Pale Steppe, horse thieves run a stolen herd until they are ridden down.
- **A named night can belong to a land.** It comes only when the camp is on that land and sends only that land's forms (Rime Night, Red Noon Night, Riders' Night). The two home nights (the Pilgrims' Night and the Bell Night) belong to nights 7-30 and never to the gentle ground near the start.
- **Eight fires is the turn toward the end.** The seventh night brings the Far Host, and the dark shores' forms walk the waste by night. Each bowl lit sends its shore's forms home, so the player sees the bowls working. A great one may leave its lair at dawn.
- **A smith's lesson says where the stuff is as well as what to make.** Each early plate has a named, guarded heap that gives once (salt crystal on the Salt Flats, obsidian on the Basalt Heights).
- **A new settler asks one small favour,** once per trade per world, and it points at a place the player already needs.
- **Rebuilding begins with the bowls.** When a shore's bowl burns, its two towns raise a house from that shore's goods.

## 6. An evening in Brelm

Most fellowships play in evenings of two to three hours. Each one should have a shape, like a good film: a plan, a push, a crisis, a payoff, and a reason to come back.

1. **Gather (5 min).** Everyone wakes at the base. The "What now" panel shows three goals; settlers' gifts wait in the chest; the night ahead is named ("Two nights to the seventh").
2. **Plan and split (5 min).** The group picks a goal. Trades make the split natural: the smith tempers steel, the cook makes travel meals, two scouts ride ahead.
3. **The push (45 to 75 min).** Out toward a dead beacon or a lair. On the way, a roaming event or two, a ruin with a story, a new form with a new tell.
4. **Dusk (10 min).** A choice with stakes: dig in where you are, or race home. The sky and the music warn you.
5. **The night (20 to 30 min).** A named night, paced by the director. A vigil, a raid, or the dread out in the open.
6. **Dawn and payoff (5 min).** The dawn reward, loot sorted, something made that changes tomorrow.
7. **The hook (2 min).** Before people log off, something new shows on the horizon: a red glow, a broadcast on the ash-radio, a rumour at the inn. That is the reason to play next week.

If a playtest evening is missing a step, that is the thing to fix.

## 7. Systems

Brelm has the systems; each needs a clear job and a link to the road. One row per system: what it is for, the rule it must follow, where it stands in 0.16 (read from the code on 19 November), and what comes next.

| System | Its job | Rule | In 0.16 | Next |
| --- | --- | --- | --- | --- |
| **Guns and blades** | Mastery; the ten-second act | Every hit lands hard; every form has a tell and a weakness | Poise, perfect guard, visible rounds, hit reactions, practice ranks | A fifth work step (Far-forged) and three far arms |
| **Forms and great ones** | Learn the waste | Learn a tell, use a weakness; great ones have 2 to 3 patterns | Mixed packs, champions, heavies with three moves, 12 great ones with patterns | Each great one also drops something lasting (below) |
| **Danger tiers** | Challenge that keeps pace with skill | Danger comes from the land, never from your gear | Four tiers by distance and land | A fifth tier on the Far Shores, only after the turn |
| **Gathering** | The errand's fuel | Every material has a visible use | 17 materials, the last from the basalt | Five far materials; show on pickup what each makes |
| **Making** | Turn effort into power | Locked recipes show what they need; tiers open by deeds | Open from the start but for books and oilcraft | Far-forged step and far gear; trade goods makeable by anyone at 3x |
| **Building and the base** | A home; something to protect | Grows with the fellowship; tested by the seventh night | Snug bases, settlers, raids at 7% a night | The trophy hall |
| **Meals and rest** | Prepare for the push | Food is power, never upkeep | A belly lasts 50 minutes, rest 60; running out slows, never kills | Keep it so |
| **Nights** | Tension and relief | Named, paced, rewarded at dawn | Rounds with breaks, named nights, night pace setting | Keep; add music for night and dawn |
| **The seventh night** | A date to prepare for | Announced, survivable with preparation, pays well | Hosts change with lands lit; sea-borne after the turn | Far forms join in the Second Vow |
| **Dread** | Fear of the open dark | A fire, a town or a lantern ends it | In | The lantern-bearer boon; teach it on the first night |
| **Seasons and weather** | Change what is safe | Each season changes one plan, announced a day ahead | In | Arrive after day 5 (staging) |
| **The sea** | The Hardmode turn | Danger rises with distance; boats need a crew | Stations, lighthouses, sea lanes, the Kelp Forest | Sloop at fire 5, longboat at fire 6 |
| **Cats** | Travel and a companion | Faster than running; always summonable | Tamed by feeding a stray, any time | Riding opens with fire 1; the pack-cat boon |
| **Waystones** | Go back, quickly | People fast, cargo slow | Any two of one name, carrying anything | Open at fire 4, anchored to a beacon or town, no cargo |
| **Trades** | Friends need each other | Better or cheaper, never possible only by one trade | Tempered steel and clockwork locked to one trade | Anyone makes them at three times the cost |
| **Settlers** | A living base | A snug base draws them; each gives at dawn | Teach recipes, ask for goods | Keep |
| **Safe roads and standing** | The world remembers | Every deed near a town moves its roads | In (0.15) | Keep; standing arrives with the first plea |
| **Brewing and spirit-cats** | Discovery; a trump card | Taste to learn; relics recharge at a fire | In | Hint which herbs grow where |
| **Lore and the Survey** | Curiosity paid | Every ruin tells a story; every high point reveals | Ruin stories, Brelm's leaves | The spyglass at fire 2 |
| **Endings and the Second Vow** | A reason to finish and to start again | Each ending changes the world that goes on | Four endings, one player chooses; the Vow is +30% health, +25% harm | A vote at the page; the Vow adds rules; the Writer's world stays alive |
| **Levels and skills** | Steady growth | Choices, not only percentages | 50 levels, 30 skills in five trees (Gun-work since 0.43), a hand for each kind of gun | Renown past 50 |

### Arms and gear after the turn

The second game needs its own gear, or skill outgrows challenge and the last 70 hours go flat (flow research). Each far land gives one material, and they feed a fifth step of work and a small set of far gear.

| Far land | Material | Found in | Feeds |
| --- | --- | --- | --- |
| Quietglass | Lens glass | Its towers and ruins | Far-forged step; far sights |
| The Thousand Domes | Dome steel | Bunker caches | The dome-steel hand cannon; far plate |
| The Frostmark | Ice iron | Seams under the snow and by the vents | Far-forged step; the ice-iron war-pick |
| The Sunward Reach | Sunglass | Fused sand in the canyons | The sunglass carbine; far sights |
| The Pale Steppe | Steppe horn | Its herd beasts and the Spine-King's land | Far plate; the cat's far barding |

- **Danger 5:** foe health x3.6 and harm x2.1 (danger 4 is x3.0 and x1.9). The impact review checked x4.0 and x2.2: it made each kill about 20% slower and cost a new player a blow, and the new gear could not win that back. At x3.6 and x2.1, Far-forged arms keep danger 4's sniper breakpoint and a fresh arrival keeps their fifth blow. Great ones already tuned for their land do not take the tier again. Kills at danger 5 give more experience (scaled by tier), and danger 5 foes are champions more often, so the land pays for its danger.
- **Far-forged**: a fifth step of work for every gun and blade, +15% again (x1.60 over Worn), costing two far materials. The work steps keep their names (Worn, Cleaned, Tempered, Master-worked, Far-forged); "Tempered" the step is not tempered steel the material, and the menus say so.
- **Far plate**: the best body armour, from dome steel and steppe horn. Guard is already capped at 45% and the best waste gear reaches it, so far plate's job is different: the most plate points (it soaks the most before it breaks), warmth for the Frostmark, and no tiring or slowing penalty. It is the armour you can live in on a long voyage.
- **Three far arms**, each the best answer to one problem, not a bigger copy: the sunglass carbine (long, precise, little drop), the ice-iron war-pick (blunt, breaks plate, freezes lesser forms for a moment), the dome-steel hand cannon (a side arm that staggers heavies). They use the ammunition that exists; no new kind of round crowds the pack.
- Ammunition and wards stay made from the waste's materials, so nobody is stuck far from home for a lack of rounds. The far materials stack to 40, and every new item gets its own drawn picture.

### The armoury

The armoury is the camp piece where guns, blades and gun parts are made. It can be built from the start, before the first beacon, because beating the first beacon takes better arms. What it can make grows with each beacon lit.

- **The piece:** Armoury, in the Camp group of the build menu next to the workbench. It costs 10 wood, 8 scrap and 4 stone and has 400 health. It is a bench with a vice and a rack of guns, and it works as a workbench too.
- **What moves there:** making guns, blades and gun parts, and reworking parts with fittings. The workbench keeps ammunition, tools, wear and relics, cleaning guns and mending plate. Thrown things and kits are still made at a workbench.
- **Trying before fitting:** in the arms menu a player picks a part and sees the gun with it fitted and each measure beside the gun as it is now, before they fit it, make it or take a part off. Fitting and taking off parts works anywhere; making a part or reworking it needs the armoury.

| Opens | Guns and blades | Parts |
| --- | --- | --- |
| From the start | Pump Shotgun, Pistol, Revolver, Knife, Hatchet, Machete | Red Dot, Foregrip, Long Magazine, Slim Grip, Sawn Barrel, Light Stock, Padded Stock |
| First beacon lit | Auto Pistol, SMG, Sword, Sledge | Suppressor, Flash Hider, Angled Grip, Compensator, Long Barrel, Scope, Reflex Sight, Hollow Rounds, Grip-pod, Gun Light |
| Second beacon lit | Autoshotgun, Machine Gun, Sniper Rifle | Holo Sight, Short Scope, Muzzle Brake, Heavy Suppressor, Heavy Barrel, Heavy Stock, Rapid Receiver, Smooth Action, Piercing Rounds |
| Third beacon lit | Belt Gun, Flamethrower, Rocket Launcher, Obsidian Glaive, Battle Axe | Heavy Receiver |
| Fourth beacon lit | Minigun | |

Far arms and far parts keep their own needs (a book, far materials) on top of the armoury. A locked row in the menu says which beacon opens it.

### Ways of building

A town teaches the fellowship its way of building the first time the roads about it are Safe, and the way is kept however the roads go after (Stefan, 25 December; in game since PR 108). A camp builds in rough timber; each of the 16 kit towns adds its own look, made from its town kit's walls, roofs and trim.

- **What takes a look:** floors, walls, windows, doorways, doors, flat and pitched roofs, gable ends, low walls, railings and posts. X while building picks the look; E on a built piece gives it the chosen look for a quarter of its makings.
- **A look is only a look.** Strength still comes from building up (timber to ice iron); a styled wall shows its step as a plinth along its foot.
- **New frame pieces:** pitched roof (two back to back make a gabled roof), gable end, low wall, railing, post, and the iron fence in Defence.
- **Fittings:** candle stand, Pawprint Stone (Speeb's pawprint in gold, makes a place snug), hanging lantern, chimney (smokes while a fire burns below), bell frame (rings at night when foes come within 40 paces), gargoyle, fountain and awning.
- **Fittings learned from towns:** Cinderwick's chimney, the Lantern Well's hanging lantern, Mourner's Rest's bell frame, Gallowmere's gargoyle and Shadewell's awning come with that town's way. The rest open with the fires.
- **Storeys:** floors, walls and roofs stack up to three storeys on a square (five from 0.53). A floor may reach one square out from an upper storey as a balcony (on posts), and a roof may reach over a square beside a floor as a porch. The floor above a fire is its roof for snugness. The Yard Gate (first fire) opens a way through a yard's fence or palisade (Stefan, 25 December).
- **Moving and built ground:** G while building, or Move a piece in the build menu, takes up a built piece and sets it down elsewhere for nothing; a chest keeps what is in it. Nothing rises on a base's floors or in its yard, and deadwood, stone and trees under a building are gone while it stands and come back if it is taken down.

### Great houses: rows, balance, plans and grandeur (0.53, awaiting Stefan's approval)

As the road goes on the fellowship should be able to raise a marvellous place for themselves and their friends, not only a snug camp (Stefan, 31 December: "a marvellous palace or village for himself and friends"). Drawn from what works elsewhere: Satisfactory's row placing, Enshrouded's and Minecraft's copied buildings, Valheim's and Enshrouded's comfort, and Speeb himself, who "adores symmetry".

- **Rows (Z while building):** two clicks lay a block of floors, roofs or paving (up to 8 by 8, level with the first, stepping up a rising hillside) or a run of walls, fences, hedges or columns (up to 12), paid at once; short of makings, as many as can be paid for, nearest the start.
- **Balance (T):** a line set where the pilgrim aims; every piece set is set again mirrored across it, and paid for again.
- **Plans (H):** a building is copied whole into a plan and set down anywhere, turned, for the makings of all its pieces. Plans are kept with the world for the fellowship and in each pilgrim's own book, so they go to every world. A plan copies looks, not steps.
- **Five storeys** (three before), for towers and halls.
- **Grandeur:** every piece within a fire's ground counts, more for fine stone, built-up steps, a town's look, upper storeys and many kinds of fine thing. A place mostly mirrored about one line (seven in ten) **stands in balance** and is a quarter grander. Words: bare, kept (30), handsome (90, snugger by one), grand (200, settlers bring a quarter more), marvellous (400, half again). Food is power, never upkeep: grandeur only adds.
- **Past the village:** a grand village of ten with a High Seat is a **hold** (fourteen settlers); a marvellous hold of fourteen in balance, crowned with a dome or a tower roof, is a **palace** (eighteen).
- **The grand pieces,** in pale smooth stone as the old temples were built, with Speeb's pawprint in gold where a piece is his and no image of him (the temples have none): Paving (start), Stone Column, Stone Archway, Carpet Runner, Hedge and Flower Bed (first fire), Tower Roof, Battlement and Chandelier (second fire), White Dome and High Seat (fifth fire, with the Watch-fire).

### Smelting (0.43)

Iron that comes out of the ground must be smelted before it can be worked, and what is forged is forged from smelted iron. Worked salvage that people left behind is used as it is (Stefan, 25 December; in game since PR 114, timed smelting and bar iron since the follow-up).

- **What is smelted:** red ore into red iron, ice ore into ice iron, and scrap into **bar iron**. The scrap heaps of the Rust Dunes give red ore, and the Frostmark's ground gives ice ore. Chests, caravans, traders, wanted notices, tales and land steps still give worked red and ice iron.
- **Forged from bar iron:** blades (knife, machete, sword, sledge, glaive, battle axe, war-pick), plate and helms (iron helm, salt-crust plate, obsidian plate), iron barding, tool heads (pick, hatchet, pry bar), and heavy ironwork (anvil, iron stove, brazier, strongbox, bell frame, iron fence, iron walls). Tempered steel is folded at a furnace from bar iron, red iron and charcoal.
- **Kept on scrap:** things put together from salvage: guns and gun parts, ammunition, grenades, gadgets, fittings, lamps, scrap plate ("iron from before the fall, hammered to fit") and the small iron in doors, pots and boots. So the first hours run as before.
- **Charcoal:** deadwood burned down slow in a furnace. 3 deadwood make 2 charcoal. Smiths sell charcoal and bar iron.
- **The furnace:** a camp piece (12 stone, 4 deadwood, 450 health), open from the first rung. It has its own screen: what it smelts down the left, and for the one chosen, the makings, the furnace drawn burning, and what comes out.
- **Smelting takes time.** The makings are paid when the fire is lit, and the pieces come out one by one: charcoal about 100 seconds a batch, red iron and bar iron about 50, ice iron about 75, tempered steel about 100. The work stays in the furnace, goes on while the pilgrim is away or asleep, is kept in the save, and anyone may take out what is done. Raking it out early gives back the makings not yet smelted. A furnace glows while it works.
- **Chests:** a furnace, a workbench or a cooking station draws on the chests within 12 paces of it, campfire or none, as a lit campfire draws on its base's chests.
- **The smith:** each smelt of iron gives a smith one more (not charcoal or tempered steel).
- **Cargo:** ore is cargo, like red iron, and does not pass a waystone.
- **Older saves:** iron, steel and arms already carried or stored stay as they are and spend as before.

### Old gear: breaking down and throwing away (0.43)

Old or unused things need not be carried forever (Stefan, 25 December).

- **Breaking down:** made gear (tools, clothing, gun fittings, boats, lighters, cigarette cases and clockwork) can be taken apart at a workbench for half of what it was made from, rounded down, and never nothing. Food, medicine, smokes, materials and found things do not break down: they are sold or thrown away.
- **Melting down:** at a furnace the same gear melts down, and its bar iron, red iron, ice iron and tempered steel come back as they went in. At a workbench each piece of smelted iron comes back as one scrap.
- **Throwing away:** anything in the pack but an errand can be thrown away for good. The pack asks for a second click first. Dropping still leaves a satchel on the ground.

### Mending and stowing (0.50)

What a raid knocks down a little stays knocked until it is mended, and hauling home should not be a chore (Stefan, 28 December).

- **Mending:** E while building, on a hurt piece, makes it whole. From nothing to whole costs a quarter of its makings (and of its step's, if it is built up), in proportion to the harm. A hurt piece is mended before it can be built up or given a look.
- **The Mallet:** a wooden maul with an iron band (3 deadwood, 1 bar iron, at a workbench; smiths sell it). Carried, it halves what mending costs.
- **The fire-keeper** mends a tenth of every piece within its fire's ground each dawn, so a kept base heals itself slowly after a raid.
- **Stow all:** in a base chest, every material in the pack goes into that chest, onto its stacks first, and what does not fit into the base's other chests. Arms, gear, food, books and errands stay in the pack.
- **Older saves:** a piece saved before 0.50 reckons its whole strength from its kind and its step.

### Settler towns (0.50)

A base grows into a place of the fellowship's own, as the wider world's 0.10 plan has it, with three calls made (Stefan, 28 December): needs slow the gifts and nobody leaves; the village's beacon is the Watch-fire, after the fifth fire; guards are knocked down, never killed.

- **Camp** (as before): up to three settlers. At three they ask the place's name; sit by the fire to give it. The name hangs over the fire and shows on the map and the compass.
- **Hamlet:** named, three settlers, a Well and a cooking station within the fire's ground. Up to six settlers, a spare bed for each.
- **Village:** named, six settlers, a Watch-fire, a gate and a wall ring (twelve lengths of wall, palisade, barricade or fence) within the fire's ground, with the hamlet's well and cooking station. Up to ten settlers, a spare bed for each.
- **Watch-fire** (Camp, fifth fire; 20 stone, 4 bar iron, 4 oil, 1 salt crystal): a village's own small beacon, oil in an iron bowl on a stone column. Not one of the nine. No foe rises within 60 paces and the night does not come into its ground, as in a town's watch; a raid still comes.
- **A town's own trades:** a hamlet draws farmers, a village also guards and traders. A farmer takes in ripe planters about the fire at dawn and sows them again. A guard shoots at foes within 40 paces of the fire at night; worn down by foes at the fire, a guard is knocked down until dawn, never killed. A trader's caravan comes every seventh dawn and leaves its goods in the chest.
- **Needs, never upkeep:** a hamlet wants food in its chests (one for each settler), wood for its fires (twelve hours, or ten deadwood) and a snug fire. Nothing is eaten. Each thing short halves what every settler brings at dawn, and the Ledger Board names it. Only a cold fire sends settlers away.

### The tinker's sentry, the cook's table, the trench (0.50)

The last pieces from the base plan. The sentry and the Long Table open now, before trade mastery: a tinker and a cook build them at the normal cost, anyone else at three times, as the trade rule has it for trade goods (Stefan, 28 December).

- **Clockwork Sentry** (Defence, fourth fire; 2 clockwork, 4 bar iron, 6 scrap): a wound-spring gun on an iron post. At night it fires at foes within 30 paces, a pistol round a shot from the chests within 12 paces, and stops when they run out. Weak on its own: it will not hold a raid alone. Two to a base.
- **Long Table** (Home, second fire; 12 deadwood, 2 cloth, 1 bar iron): lay one cooked meal on it and everyone who sits down gets that meal, once each, for four hours. The one who laid it pays; the base is where an evening starts.
- **Oil Trench** (Defence, third fire; 4 stone, 2 oil): a stone-lined ditch of lamp oil. A shot, a torch or a fire bottle lights it; it burns 30 seconds, burning what stands in it. Filling it again takes 2 oil.

### Cooking by hand (0.51, approved by Stefan on 30 December)

Food is power, never upkeep, and now a cook's hand shows in it. At a base kitchen a dish is cooked, not made: the pilgrim keeps the fire in its band, puts the food on, stirs the pot or turns the meat, judges when it is done through, and seasons it. Nothing else in play changes: food bought, found, smoked, given or saved before is Plain.

- **Grades:** Burnt, Rough, Plain, Good, Fine. A Fine dish heals 40% more, fills 20% more, and its meal gives 40% more for 30% longer; Good is half that; Rough a quarter less; Burnt less than half. A better cooking of a meal eaten takes its place. Left to cook itself, a lot comes out Rough.
- **Four ways:** in the pot (keep a simmer and stir before it catches), over the coals and in the pan (two sides; turn each when it is done; too hot burns the outside before the inside is done, too cool leaves it pale), and in the oven (one crust; the oven heats slowly and holds its heat).
- **Kitchens:** the Cooking Station stews to Fine, roasts and fries to Good, bakes in the coals to Plain; the Iron Stove stews and fries to Fine and bakes to Good; the **Grill** (Camp, second fire; 6 stone, 2 bar iron, 2 scrap) roasts to Fine and fries to Good; the **Bake Oven** (Camp, third fire; 14 stone, 4 deadwood, 1 bar iron) bakes to Fine and roasts to Good; the Long-Hearth does all but fry and bake to Fine. A town's fire is a cooking station.
- **New dishes:** Ash Skewers (grill only), Hearth Bread and Oven Roast (oven only; the roast also at a Long-Hearth), Tuber Hash (any pan).
- **Trades:** a cook has more room for error (a wider band, a wider seasoning mark) and makes one more of each, as before: better, never possible.

### Five base pieces (0.50)

The first pieces from the base plan, each a small verb at home (Stefan, 28 December).

- **Well** (Camp, second fire; 16 stone, 4 deadwood, 2 scrap): drink from it to get your breath back. It makes a place snug, as a table does.
- **Smokehouse** (Camp, third fire; 10 deadwood, 6 stone, 2 cloth): hang four raw meat a day and they come down as smoked meat, which keeps you fed half again as long as a roast (food is power, never upkeep). Its own roof keeps the rain off.
- **Ledger Board** (Home, from the start; 4 deadwood, 2 cloth): the last dawn's tally at the fires, in plain lines: who came, what each settler brought, what they were paid, what the fire-keeper mended, and what each still wants.
- **Cat Basket** (Home, first fire; 4 deadwood, 3 cloth, 1 hide): send your cat to it. A cat at its basket mends from its hurts, gets its breath back twice as fast, and is over a fall in half the time.
- **Cat Wheel** (Home, second fire; 12 deadwood, 2 bar iron, 2 hide; Stefan, 28 December): a great slatted drum on a timber frame. Set your cat running in it. A fed cat runs until it is winded, rests until its breath is full, and runs again, and the drum turns under it. Running deepens its breath for good, up to half again what it was born with (about twenty hours of the world's running). A hungry cat only sits in it. It stays in until you whistle for it or ride it. Left out of the wheel for two days of the world, the trained breath fades, back to 100 over about another day (Stefan, 28 December): a cat kept fit has to keep running.
- **Tripwire Flare** (Defence, first fire; 2 scrap, 1 oil, 2 deadwood): a wire between two stakes. At night a foe that crosses it sends up a flare that lights the ground and shows every foe within 40 paces for twenty seconds. It is set again a minute later.

### Great ones and the trophy hall

In Monster Hunter, every hunt changes your kit. In Brelm, every great one now leaves something lasting as well as its trophy:

- **A lasting drop for each player:** each great one already drops fine or storied fittings and its trophy. It now also drops one thing of its own: a named arms part each time, and a recipe or book the first time it falls in a world (so recipes cannot be farmed from a lair that returns every three days).
- **The trophy hall:** a built piece at a base where up to three trophies hang, one of each kind (five with renown). Each hung trophy gives a third-strength version of its power to anyone at that base. Powers that are all-or-nothing today get a written third-strength form: the Ember Heart halves the cold's bite instead of ending it, Tar Lungs slow drowning instead of stopping it, the Lens shows forms nearer than 20 m, and so on.
- **Never the sum:** a player who takes up a trophy's 30-minute power uses the stronger of that and the hall's, never both. The harm-cutting and harm-adding powers (Gilded Skin, the Watcher's Eye) are weaker in the hall still, so armour, skills, boons and the hall together cannot make a player untouchable.
- **The Bell-Wound gets a power** of its own, the only great one whose trophy has none today.
- **A prayer does not end a great one (0.52, Stefan's ask on 30 December).** The Praying Hands make a great one reel a moment and take 4% of its life; lesser forms are undone as before. Each great one is struck where its body is, a capsule about each of its bones that follows its pose, not one upright post. A great one that still falls too fast can be given more health of its own (hp_k).
- **Each great one asks for its own way in (0.52, Stefan's ask).** Shells turn rounds, shot and edges (blasts, fire and heavy blows are not turned; piercing rounds get through more), and each has gaps and kinds of harm it fears. Cinder Matron: crusted back, glowing belly; blasts; fire feeds her. Sand Choir, Dry River, Voice Below: plated rings, shoot into the mouth; blasts (the Dry River does not burn). White Disc: buckshot scatters before reaching it; rifles. Long Watcher: hard to hit from far; shotgun or blade when it is close. Basalt Idol and Glacier Mother: stone or ice over the bulk, bare joints; heavy blows and blasts, and fire melts the Mother. Tar Mother: rounds sink in her tar; tar burns. Archivist: a round passes through glass; shot and heavy blows shatter it. Lantern-Breaker: iron under oilskins (plate); over it at the head, or wear it down. Spine-King: spined back, soft belly; meet its charge with a shotgun. The bestiary page says each. Great ones have insides too (the one shooting model): a round meets organs and limbs, wounds bleed life away, and a strike to the skull or spine makes one reel (not again for six seconds). What would fell a lesser form at once (a brain, a heart, every leg of a spider, the Disc's eye) costs a great one 12% of its life instead; none falls to one wound.

### Boons that are verbs

Twelve boons stay, but half become new things to do:

| Boon | Kind | What it does |
| --- | --- | --- |
| Rallying cry | Verb | Call out to rally your squad: breath back and a short burst of speed for those near |
| Second relic | Verb | Carry and call two relics |
| Lantern-bearer | Verb | Your lantern keeps dread off the squad around you |
| Pack-cat | Verb | Your cat carries 8 places of your pack |
| Quick camp | Verb | Once a night, lay a campfire in a breath |
| Deep diver | Verb | Hold your breath twice as long under water |
| Fleet Foot, Deep Breath, Iron Skin, Beacon Heart, Sure Aim, Salvager | Number | As now |

### Levels and renown

Levels stop at 50 (they stopped at 30, then 42). From level 26 each level costs only a little more than the last, so the late levels come at an even beat, about one every three to four hours, rather than ever further apart. There are 69 ranks of skill and only 49 points, so no one learns everything: a pilgrim chooses, and a re-spec from renown lets them choose again. Past the last level, experience fills a **renown** bar instead of being thrown away, about 9,000 experience a step, shown as "Renown 3" beside the name in the fellowship list ("rank" is already the profile's word). Each step gives one of: a skill re-spec (built first, since none exists today), a cosmetic (a cat's barding, a cloak), or a trophy-hall place (up to five). Renown is kept on the character, so it travels to other worlds.

### Endings and the world after

Minecraft's lesson: one optional goal, then the sandbox goes on. An ending in Brelm adds to the world that continues; it never empties it.

| Ending | The world after (today) | What keeps it alive (planned) |
| --- | --- | --- |
| The Keeper | The nine fires burn; the Mouth is held while they are kept | The Keeping: trophy hall, bestiary and map completion, roaming great ones, festivals, bounties |
| The Unlit | The forms stop coming at night; the fellowship is gone below | A new character, or the Second Vow |
| The Writer | The Mouth closes; no great raids; night waves are halved and the stars are gone. Bounties and named nights already go on | Keep the halved nights and starless sky (that is the Writer's peace), but add roaming great ones and festivals, and rewrite "safe, and very empty" so the world is quiet, not dead |
| The Pilgrim | The Second Vow: the same world goes on, foes x1.3 health and x1.25 harm | The rules below |

**The Second Vow adds rules, not only numbers.** A small bump stays (foes a little tougher), but the point is a different game:

- **The fires must be tended.** Lit beacons slowly burn down and must be fed lamp oil. Feeding is a quick tend at the bowl, with no vigil, no gift and no key, and a flame never falls below a third on its own, so nothing can be farmed and nothing is lost while the fellowship is away.
- **Far forms walk the waste,** but never in the gentle ground where new pilgrims wake, in towns or in the Tenth Hall.
- **Great ones roam** from lair to lair on their own land (they do not cross the sea).
- **A new seventh-night host,** the Unwritten, comes for the fires rather than the base.
- The vow's tier on the Far Shores is gentler (x1.15) so stacked numbers stay fair for a full fellowship.

## 8. Walking together

Brelm now takes eight, but the research says interdependence works best in groups of two to four. Sea of Thieves caps a crew at four for that reason and shares every reward equally ([Wikipedia](https://en.wikipedia.org/wiki/Sea_of_Thieves)). So Brelm should feel like **squads of two to four inside a fellowship**.

**Roles without classes, trades without locks.** Trades (Smith, Cook, Alchemist, Tinker) make friends lean on each other, but they make things better or cheaper, never possible. Anyone can make tempered steel or clockwork at three times the cost; the Smith and the Tinker make it at the normal cost and keep their bonus. A lone pilgrim or a pair can always finish the road, while a full fellowship still feels the trades. Deep Rock Galactic works the same way: four classes whose tools combine, but every class can mine and fight. Soft field roles come from gear and choice, not a class screen:

| Role | Gear that makes it | What they do for the group |
| --- | --- | --- |
| Scout | A fast cat, the spyglass | Marks ruins, foes and events for everyone |
| Gunner | Long guns, armour | Holds the line at vigils |
| Hauler | A pack cat, a cart | Carries the loot and the beacon oil home |
| Keeper | Lamps, wards, smelling salts | Revives, keeps dread down, lights the way |

**Moments that need two or more:**

- Carrying a beacon ember: one carries and cannot fight, others escort.
- Heavy gates and vault doors that take two at the winch.
- Boats: a helm, a sail, a lookout and a gun. The Longboat needs rowers.
- Revives, and dragging a fallen friend to a fire.
- Great ones with two weak points at once.

**Credit and loot.** Beacons advance the world; each player keeps their own credit, and credit follows the work, not the spot. Everyone who stood near the beacon when it caught and everyone who fought at its second front gets the boon and the full gift. Loot from great ones and events drops for each player, so no one argues over one chest. Sea of Thieves shares every reward across the crew for the same reason.

**Eight at once.** At five or more, events and vigils offer **two fronts** (a raid at the base while the vigil burns), so the fellowship splits into squads naturally. A vigil with a second front lasts until the front is held, and never less than four minutes, so the defenders have time to ride back and both halves earn the beacon. A front is held when its raid has fully come and no raider is left alive within the camp's ground, or after eight minutes at most, so a stuck raider can never hold the vigil open forever. At least one keeper must stay at the bowl: while one does, the oil does not burn down faster for the others being away.

**Drop-in.** A friend who joins late should be useful in ten minutes: start with the fellowship's lowest unlocked tier of kit and a quick ride to wherever the group is.

**A shared ending.** The page in the Tenth Hall is answered by a vote. Everyone in the hall chooses; the most votes win and the host breaks a tie. The hall waits about a minute for anyone still on the stair. A lone pilgrim chooses alone. A hundred hours walked together should end on a choice made together.

## 9. Guidance

The waste should guide like Breath of the Wild, through what players can see, with the HUD as the last resort. From lightest to heaviest touch:

1. **The horizon.** Dead beacons are black towers with a faint red glow, seen from a kilometre. Lit ones are white pillars. Lairs show smoke and circling birds. Each lit beacon reveals the silhouette of the next (agreed 0.12 plan).
2. **Points of interest every 200 to 300 m.** Ruins, wrecks, camps, shrines, caches. Each one visible from afar by smoke, light, a flag or an odd shape.
3. **The land itself.** Roads run between towns and beacons; towns sit low; lairs sit where the land funnels toward them. Hills hide the next view so each ridge reveals something.
4. **Needs that push.** A missing material, a ward you lack, a cold night coming. The red line already tells players what a land is doing to them.
5. **Voices.** The ash-radio's broadcasts, inn rumours and settlers' requests: short, plain, optional.
6. **The "What now" panel.** Three goals: the next story step, the nearest open thing, and something to build toward.
7. **Embers that drift** toward the tracked goal, in the world, not on the HUD.
8. **A map marker**, only for what the player has chosen to track.

**The first hour, minute by minute (target).** Arrive in a storm, chased (0 to 2). Cinderwick's smoke in view, a road toward it (2 to 8). Maud, a first wall, a first meal (8 to 20). A form with a clear tell; the first kill (by 10). The first beacon's red glow on a near ridge (by 15). The first vigil (25 to 30). Beacon 1 burns with the full payoff: light, music, a boon, the cat saddle (by 30 to 40). The next beacon's glow appears on the horizon (by 40).

**Each system arrives when its land needs it.** A new player is asked to track health, stamina, food, rest, dread, hardships and wards, armour wear, ammunition, relics, trades, standing, squads and seasons. Each is mild alone; all at once they bury the first hour's lesson (read the bite, reach the fire, light the beacon). So they are introduced in play, one at a time:

| System | Shown first when | Today |
| --- | --- | --- |
| Food and rest | The first meal at Cinderwick | Shown from the start |
| Dread | The first night out in the dark | In from the first night |
| Trades | The first talk in a town | Can be chosen anywhere: move it to the town |
| Hardships and wards | The first step across a land's border, with the ward to make named | Already off within 500 m of the start; keep, and name the ward at the border |
| Standing and safe roads | The first plea from a town | Shown from the start |
| Seasons | The first turn of the season, on day 5 (announced the day before) | Already every 5 days; keep |
| Squads | Only with two or more players | Runs whenever the game is online; change to two or more |
| Vows | At world creation only | As now |

What has been shown is kept in the host's world save, and a friend who joins late sees every system the world has already reached.

**Plain words on screen.** Prompts, the HUD and menus say kill, enemy, attack and player. The waste's own voice (forms, ways, pilgrims, undoing) lives in lore, rumours, dialogue and the Book of Speeb, where players read at leisure.

## 10. Feel

A starting spec for the ten-second act. The principle is from research: [juice](https://www.gamedeveloper.com/design/squeezing-more-juice-out-of-your-game-design-) is layers of animation and sound on a game that already works. The numbers are starting points to tune by hand. The tone is weight and dread, not confetti.

| Moment | Sight | Sound | Touch |
| --- | --- | --- | --- |
| Bullet hits a form | Blood or dust burst on the spot; the form flinches back | A wet or hard thud, louder than the gun's tail | Hit marker; 1 to 2 frames of hit-stop on heavy guns |
| Heavy blade blow | Swing trail cut on impact; the form staggers | A deep crunch | 3 to 5 frames of hit-stop; a small camera nudge toward the blow |
| A kill | The form falls with weight, not a pop; a final light fades from the face | A last sound particular to the form | A short pause in the music's beat |
| Great one's tell | It glows, rears or sings before the blow | A rising sound unique to each attack | The camera does nothing; the player must read it |
| Chopping, mining | Chips fly; the tree sways; the rock cracks before it breaks | A rising pitch on each strike, a big final crack | Each strike a small shake; the last a bigger one |
| Making something | The item is shown turning in the light | A satisfying click or clang per tier | The new thing is put in the hand at once |
| Lighting a beacon | A pillar of light, the sky brightening across the land | The music swells; the town bells ring | A slow camera pull back to show the light spread |

**The empty-field test.** Put a player in an empty field with one gun, one blade, a tree and three forms. If five minutes there isn't fun, fix this before anything else.

**Music.** A score raises enjoyment through the emotions it brings, and the right music deepens horror ([Media Psychology](https://informahealthcare.com/doi/abs/10.1080/15213269.2018.1507827)). Brelm has only the title prologue and a combat loop, so its peaks are silent. The plan is a small score, sparse and mostly quiet, with free music only (CC0, or CC-BY credited in CREDITS.md):

| Moment | Music |
| --- | --- |
| Dawn | A short, warm phrase as the light comes |
| Night | A low bed under the night sounds, rising with each round |
| The seventh night | Its own piece, announced at dusk |
| A beacon catches | The swell: the one loud moment, with the bells |
| Towns | A hearth tune near the inn |
| The sea and the far lands | A theme for each, played rarely, on arrival |
| Great ones | A piece for the fight, on top of the combat loop |

Silence is part of the score: most of the waste should have none, so that music always means something.

The music gets its own Music channel and slider in Settings, and one music director that picks the most important cue, crossfades and waits a few seconds before it switches, so a passing foe does not cut the night bed in half. The existing combat loop needs its licence found and credited before more music is added.

## 11. Proving it

Fun is checked in playtests, not argued. The frame rate needs Steve's PC; these checks need a few friends and a quiet log.

**The playtest method**

1. Watch without helping. Note every pause, every "what do we do?" and every laugh.
2. Ask players to think aloud.
3. Afterwards, ask three questions: What were you trying to do? What was the best moment? When were you bored?

**What the game should log** (a local file, never sent anywhere): position every few seconds for a heat map, and the time of each first: first kill, first make, first wall, first night survived, first beacon, first great one, first boat, plus the time between goals and where each session ended.

**Targets**

| Measure | Target |
| --- | --- |
| Time to a visible goal | Under 2 minutes |
| Time to first kill | Under 10 minutes |
| Time to beacon 1 | 30 to 40 minutes |
| Longest stretch with no new goal | Under 10 minutes |
| Milestones per evening (2 to 3 hours) | At least 3 |
| Players who can name their next goal when asked | All of them |
| Heat map | Spread across the land, not one line |

**Long-road targets** (added 19 November, read from the playtest log over several evenings):

| Measure | Target |
| --- | --- |
| Hour of the turn (fifth fire) | About 30 |
| Hour of the first sea voyage by sloop | 30 to 35 |
| Hours from fire 6 to fire 9 | 50 to 65 |
| Hour of the ending | 95 to 100 |
| Players who get the boon at a beacon with a second front | All who took part |
| Answer to "where do you want to go next?" after the turn | Somewhere across the sea |

If the turn comes much before hour 20, slow the waste (keys from its own great ones for fires 3 to 5) rather than stretch the sea.

## 12. What Brelm does not do

The roadmap's earlier cuts stand (no player against player, no daily chores, no voiced dialogue, no endless random dungeons). The research adds four:

- **No new land before the old one is full.** A bigger map with the same number of things in it feels emptier. Each new land must pass rule 4 (something every 200 to 300 m) before the map grows further.
- **No progress that is all chance.** Rare drops add spice; the road itself (tiers, lands, verbs) is earned by deeds.
- **No goals only in menus.** Every quest, event and bounty shows something in the world: smoke, a flag, a sound, a figure.
- **No feature without a home in the loops.** If it gives nothing the next loop up can spend, it waits.

The fun and polish review (19 November) adds four more:

- **No trade that locks.** A trade makes something better or cheaper; anyone can make anything, at a price.
- **No cargo through waystones.** People travel fast; oil, embers, ore and far materials go by road and sea.
- **No reward that only fades.** Every great one leaves something lasting, and no ending empties the world.
- **No credit by distance alone.** Whoever helped earns the beacon, wherever they fought.

*"Brelm counted his steps on the road and found the number did not matter. What mattered was what he saw between them."* (Book of Speeb, The Road 7:3)

## 13. Building it without breaking it

Two impact reviews were run against the code on main (0.16.0-alpha, 19 November) before this tab was revised: one for the world, quests and co-op, one for combat, gear and economy. These are the guardrails the game thread should follow when it builds the long road. Steve has said old saves may break for this version.

| Area | Guardrail |
| --- | --- |
| Danger 5 | Set it by place after the turn; never widen the distance clamp, or corners of the waste reach it. Every list indexed by danger (night counts, dread, spirits, spirit-cats) gets a fifth entry; one crashes without it. "Danger N of 4" becomes "of 5" only after the turn |
| Work steps | The save clamp and the menus that stop at Master-worked must read the number of steps, not a fixed 3 |
| Keys and vigils | Keys are taken on success, given back on failure, and clean a bowl for good. Vigils are not saved today, so a lost vigil refunds its oil |
| Credit | The host decides who fought at a front and sends the list with the vigil's end; clients do not judge it from their own position |
| Ending vote | The host keeps the votes and a 60-second timer, sent to everyone like the sleep vote; on a dedicated server the tie goes to the first to arrive |
| Verbs | World things (boats, waystones, planters, the saddle) go by the world's most fires ever lit; personal things (boons) by the player's own. Cats already tamed are kept. The ship book splits into a sloop book and a longboat book, and settlers and loot respect the fire count |
| Waystones | Checked on the client and again on the host; refused while carrying an ember, a key, ore, oil or far materials, or while riding |
| Trades | One shared function works out what a recipe costs a player (three times without the trade), used by every menu |
| Trophy hall | One of each trophy; the stronger of hall or timed power, never the sum |
| Text | Code compares keys, never the words on screen, so wording can change freely |
| Tests and wiki | Expected lines change in the cat, books, settlers, crowd, boat, credit, front, ending, endings, great raid, home and trade checks; the Combat, Making, Skills, Ashen Waste and Grey Sea wiki pages change with them |

The full review notes are kept with the design draft in the asset library (long-road-design-draft.md).

## Alpha polish rules (10 December 2026)

These rules came from the alpha polish pass (branch claude/project-thread-f9ar84; docs/polish/LOG.md). They spell out what the Feel and co-op sections above already implied.

- **Every spring is gathered.** A wind-up comes before every charge, leap and spit, not only bites. The Bone Hauler stops and roars for about 0.7 s, and a lane is marked on the ground; its direction is fixed, so a sidestep dodges it. Leapers crouch for about 0.3 s. The Bile Choir hums its three notes over about half a second (0.65 s for an elite) and spits at where its prey stood. Harder settings shorten each wind-up, and a stagger cancels it.
- **Heavy guns have weight.** When a heavy gun's round lands in a body, play stops for 17 to 34 ms, 1.5 times as long on a kill. Light and automatic guns never stop play. A held burst climbs only so far, and lighter guns climb less.
- **Hits show on every body.** Foes built with their own bodies (the Unlit, the hollow, knights) flash over the whole body. Plate throws sparks. With blood off, a hit raises dust. Each kind dies with its own cry.
- **Brelm speaks sparingly.** He never says a kill line within 20 s of the last. Within a minute he speaks only on every fifth kill, and no line repeats within eight.
- **The waste counts those near.** Common foes and roadside events are sized for the players near them, not the whole fellowship. Night waves serve each player in turn. Great ones still count everyone.
- **Your compass is your own.** A tale a friend takes up moves your compass only if you follow nothing else.
- **The road waits for those away.** Step gifts and end rewards from the main road and the told tales are paid to a character on their next visit if they were away. The people's errands are not. A character new to a world starts from that point, with nothing owed.
- **No tale is lost for good.** If you lose an item a tale wants, ask the person ("I've lost it."): the crate you found it in is marked and gives it again, once a day. A satchel holding something a live tale wants never decays. Errands can be dropped from the journal; the main road and told tales cannot.
- **Foes don't vanish mid-fight.** A foe walled off from its prey comes back behind that player, out of their sight. A hunting foe follows to 300 m before it is let go; a calm one goes at 250 m, for fights begin farther off: raids 80 to 140 m away, beacon waves 90 to 180 m from the bowl, roaming forms 90 to 230 m by day and 60 to 90 m by night.
- **Met unawares (0.51).** A stray by day rises out of every player's sight (behind a hill, a ruin's wall, a rock), mostly ahead of where they are going, and a ruin's or a keep's guard rises behind its walls where it can. Like the Unlit and the dead, these lesser forms keep to their own business (wandering about where they rose, standing, nosing at the ground) until they notice a player. Noticing takes time: about a third of a second within 12 m, a second or two at the edge of sight, and halfway there the form stops and comes to look ("?"). Out of its sight it settles again. Sure ("!"), it hunts and calls those within 22 m. A near shot or a wound wakes it at once. The fight music waits until something has noticed you. Night rounds, prowlers that see you, raids, beacon waves and great ones always hunt.
- **Squatters tell of salvage.** Fed, a squatter names a salvage heap at the nearest other ruin. It shows in What Now, and its chest gives 8 to 12 scrap, once, to the first player who opens it.

## 14. The game as it stands (0.38 to 0.42, 22 December 2026)

What the last five releases put in the game, read from the release notes and the code on `main`. Everything after this section builds on it.

| Release | Name | What it changed in play |
| --- | --- | --- |
| 0.38 | A fair fight | Wind-ups before every charge, leap and spit; a charge marks its lane. Each foe dies with its own cry. Heavy guns hold for a breath on a hit. A walled-off foe comes back behind its prey. Nothing stays stuck (“I’ve lost it.”, satchels that never rot, errands that can be dropped). Co-op: foes sized to those near, night waves in turn, a compass of your own, rewards kept for those away. |
| 0.39 | Heard and unheard | Gunshots sound as they would: louder and ringing indoors, a dull thud through walls, a far boom in the open. Suppressed guns draw foes only from close. Real recordings for the shotgun, hit tick and cases. Wind that rises and falls. |
| 0.40 | A green hand | **Weapon mastery:** you start new to guns, and each gun gets better through your hits and kills with it, never fading. Heavy guns kick until fitted or braced. Fire modes, leaning, a round in the chamber, the gun-butt strike, feeling the rounds left. **Guns wear and jam** below 60% condition; clean them at a bench. Loud guns ring your ears; plugs and muffs. Darker nights; a lack of rest blurs the eyes and shows things that are not there. |
| 0.41 | Walls against the night | Three mastery moves per gun (Seasoned, Veteran, Legend). **Saint Hesk’s Crossing is a walled city** whose gates shut at dusk and whose quarters do not serve the cast-out until the little towns speak for them. New worlds laid out a quarter wider (about 5 km across). More colour: a blue sky, rose and violet dusk, a blue hour, a shade per land. **Nights grow worse the further from a town**; a bare campfire keeps a few paces, a roofed and walled fire keeps the night off the camp. Light, broken sleep in the open; an inn’s bed rests best. Towns serve: smith, healer, coffer, weekly needs, caravans to walk with, gates to hold. |
| 0.42 | Death matters | **A fall costs.** Waking at 40% health with the rounds you fell with, food and rest as they were. A **wound** for 30 hours of world time (cracked ribs, shaky hands or a cracked skull; a second of a kind is worse), treated by a healer for 12 salt. The gun in hand and worn plate lose 15% condition, and the gun goes **rusty** for 24 hours, working one mastery rank lower. Falling by night makes the next night’s dread rise half again as fast. **Graves are not safe:** by night a heavy form may come to sit on one, and scavengers take a quarter of a grave left out eight hours past dusk. Co-op: a second fall in a night bleeds out in 20 s; raising a friend costs rest, and the raised get up wounded. |

### What these mean for the design rules

- **Rule 8, “failure still pays”, now has a cost beside it.** A fall in 0.42 hurts for a day, but it still pays: the wound teaches what killed you, the grave is a goal with a guard, and the healer and the inn are reasons to go to town. The guardrail: a fall must never cost the road (keys, tale items and named finds are never lost), only time, condition and comfort.
- **Towns are the answer to the night.** Since 0.41, distance from a town is what makes a night dangerous. That gives the living-town work (section 15) its job in play: a town is where the night cannot reach, so its life is what the player is fighting to get back to.
- **Mastery is a slow arc on the fastest loop.** The act (seconds) now carries a 100-hour arc of its own, gun by gun. A rusty gun after a fall touches that arc for a day and never takes it away.
- **Each kind of gun has its own hand (0.43).** Until 0.43 one gun skill grew from every gun at once and was full within a few evenings, and a gun reached Legend in three or four hours of use. Now the hand is split by kind: pistols, shotguns, rifles, automatics (the SMG and machine gun), heavy guns (the belt gun and minigun), and rockets and flame. Shooting a kind steadies every gun of that kind, and a quarter of all other shooting carries over. Each kind climbs through twenty ranks (from Unsteady to Unerring): the tenth comes after about 16 hours with that kind and the twentieth after about 85, and every fifth rank brings a small gift (loading 5% quicker at 5, coming up to the eye 8% quicker at 10, 6% less kick at 15 and 5% harder blows at 20). A gun's first move (Seasoned) comes in the first hour or two with it, its second (Veteran) near hour 10, and Legend after about 30 hours with that one gun. The fifth skill tree, **Gun-work**, has one skill for each kind (Sidearm, Scattergun, Marksman, Steady Bursts, Strong Back, Sapper), so points follow the guns a pilgrim carries. Saves from before 0.43 keep every gun's rank and its moves; each kind's rank is counted again on the twenty-rank climb from the practice already had, so an old save can read a lower rank than it did.
- **The hand is a real hand (0.45).** Stefan asked that shooting follow real life: a pilgrim is cast out with little shooting behind them and must learn it. The twenty ranks of each kind's hand now match real people, from never fired (Unsteady) through an Army Marksman (Firm, 7), an Army Expert (Trained, 11), a sniper-school graduate (True, 15) and a tier-one operator (Cold-eyed, 17) to an Olympic shooter (Unerring, 20). A new hand wanders about twelve times as far as the best, and at every rank a handgun hand wanders about 2.3 times as far as a long-gun hand, because a stock steadies the gun. How true a shot goes is the gun's own accuracy (a sniper rifle in a vice groups about thirty times tighter than a pistol) and the hand's, by how the body holds it (kneeling, rested, walking, running, leaning), the nerves (foes near, a blow just taken) and the hands that day (a smoke, a craving, drink, a fall's shaking). Down the sights the hand is seen as sway: a drift, a figure-of-eight, the breath with its pause, the heartbeat and a tremor. The hand also shows in the trigger (a green hand jerks shots low and left), in flinching (about one shot in three at first, almost none at the top), and in how fast and how fully it brings the sights back after a kick. Each gun kicks by its real recoil. Technique grows with the hand: a practised grip and stance soak more of the kick, kneeling and resting help a practised hand fully and a green one by half, and on full auto a green hand's shots scatter far wider than a practised one's, while a burst, braced for, scatters less than full auto and single fire not at all. Long guns now reach far further than pistols, as they do in life. The figures and their sources are in docs/firearm_accuracy.md and in Marksman (scripts/marksman.gd).

## 15. The living world (rules for the overhaul)

The overhaul plan adds four pillars to the four above: *one hand*, *every face has a day*, *every band has a reason*, and *nothing unfinished*. These are the play rules for the last three. The Art bible tab holds the first.

### Every face has a day

- **Computed, not simulated.** A townsperson’s place at any hour comes from the seed, the town and the clock (Day books tab). Nothing new goes into the save; co-op shares only what players change.
- **Seen to live.** At any hour, 90% of the folk in view are doing something that fits the hour and the weather. Test: the town check counts this at six hours of the day.
- **The night shows on the town.** Lamps lit, doors shut, the watch on the wall. A pilgrim coming home at dusk sees the town closing up and hurries; that is the feeling 0.41’s night was built for.
- **A tale never sends you to an empty spot.** The journal shows where a named person is likely to be now and next.
- **Towns remember.** Standing shows in greetings (Voices and barks tab), in children who follow, in prices, and in who steps aside. A named person remembers the last thing you did for or against them.
- **The town’s fortune is visible.** A need left unfilled is an empty stall; a town that lost people has dark windows. Nothing is told in a menu that cannot be seen in the street.

### Every band has a reason

- **The road ledger** (its own tab) holds every band: leader, members, camp, want, route, past, mood, fate. It ticks once per world hour on the host and is saved with the world.
- **The hail is the first verb.** Most human bands hail before they fire, except the Ninth’s men and any band that knows you as its enemy. Five answers: pay, show your standing, offer food, take a job, fight. A hail gives about eight seconds; doing nothing is fighting.
- **Talking must pay as well as fighting.** A band ended by talk gives standing, a future (a friend, a rival, a settler) and often a better gift than its loot would have. Otherwise players shoot, and the pillar fails.
- **Sparing is a choice that comes back.** A beaten band can be spared. The ledger decides what the leader becomes; the town hears about it in a day.
- **Bands obey the night.** Raiders camp before dusk; the night does not care who they are. Only the Ninth’s men and the Unlit move in the dark.
- **Wanted and events draw from the ledger.** A wanted notice can name a band’s leader and say why; a caravan under attack is a ledger caravan and a ledger band. No band is spawned only for a fight and forgotten.
- **Every written band has three beats and two endings,** and the endings change something a player can see: a town gains hands, a road stays lit, a price falls.

### Nothing unfinished

- No placeholder text, no grey boxes, no door that is only a picture.
- No system without a way to see it in the journal: every stat, skill, wound, band and person met.
- The first hour gets a polish pass at the end of every phase.

### Where it sits in the loops

| Loop | What the living world adds | What it pays into |
| --- | --- | --- |
| The act | Hails and parley; sparing | The errand (a job taken), the world (a band’s ending) |
| The errand | Band jobs, letters found, rumours followed | The night (fewer raiders on the road), the town (standing) |
| The day and night | Towns closing at dusk; bands camping | The fire (safe roads to the next beacon) |
| The fire | Pilgrims walking to lit beacons; feasts at lit beacons | The world (the Lamp-Walk, the road-hermits) |
| The world | Towns that grow, bands that settle, the Blink each year | The ending (who stands on the lip with you) |

### Guardrails

| Area | Guardrail |
| --- | --- |
| Frame rate | Folk in three tiers (near under 40 m, middle 40 to 150 m, far with no body). If Saint Hesk’s at 150 folk drops below 60 fps, cut the middle tier to 60 m and the crowd by a third before cutting anything else. |
| Co-op | Days come only from seed and clock. The ledger is the host’s; clients get bodies and moods, never decide them. |
| Saves | The ledger needs a save format bump. Older worlds get a fresh ledger; the old-save test is extended. |
| Tests | A town check (folk doing something at six hours), a ledger soak (30 world days, no band stuck or doubled), and a frame-time bench in the release script. |
| Text | Every bark and band line follows the writing rule, and code compares keys, never words. |
| Canon | The bible tab for a phase is written and approved by Stefan before code builds on it. |

*“Speeb does not count the houses. Speeb counts the lamps that are lit in them.”* (Book of Speeb, Hearths 3:4)

## 16. Wounds and anatomy (approved 26 December)

Stefan approved these rules on 26 December. The numbers are starting points to tune in play. The full reasoning is in the evaluation, *Wound care and foe anatomy*.

### Foes

- **Three systems in every body:** nerves, circulation and breath (the forms’ own are in the Foes tab). A brain hit drops a body at once, dead. A heart hit leaves 10 to 15 seconds of full action. Lungs take a minute or two, a liver a few minutes, a gut far longer. A leg hit cripples.
- **The brain is a place, not the whole head.** It fills the skull from the brow up. A hit below it, in the face, the jaw or the throat, does not kill at once. The great arteries of the neck and along the spine disable: the foe reels, clutching the wound, is down within seconds and bleeds to death. The spine in the neck drops it where it stands, alive for a short while and able to do nothing. Cut at the neck's base (C7), it takes the legs and leaves the arms all but useless: it cannot raise a gun and barely crawls or strikes. Below that the spine takes the legs alone: it drops limp, lies a moment, then hauls itself on by its arms. The spine is slim from the hips to the skull, so few rounds from the front meet it.
- **A shot to the belly does not kill at once,** whatever the rifle. A hard round drops the foe senseless for some seconds, and it may come round, bleeding and weakening. It dies later, unless the round also met the spine's great artery or the liver, which is sooner.
- **Wounds kill, not a health number.** Shots to an arm or a leg that miss the artery cripple a foe, however many they are, and never slay it. Harm to the trunk tears it until it gives out. The great ones keep their health. A rocket that strikes before its fuze arms does not burst: it crushes what it hits, which is death through the head or trunk and a broken limb elsewhere, which may bleed out.
- **No health bars on foes,** except the great ones, whose large bar stays at the top of the screen. Posture, blood, breath and voice show the rest: hurt, bleeding, failing, down, dead.
- **Rounds have their purpose.** Hollow points for flesh, piercing rounds for plate, bone and deep organs, ball for everything. Both special loads can be had from the second fire on. (Hollow points already from the first.)
- **Hunting.** A clean kill gives the best meat and hide. A gut shot taints the meat. A wounded beast runs, and leaves a trail to follow.
- **The dead fall as weight falls:** every slain body goes limp and drops by its own joints, and lies before it is gone. Struck in the brain, it does so at once, with no last blow. The great ones keep their own falls.
- **Blood stains what it lands on:** ground, walls and things, from where a round goes in and where it comes out. Tar and bile lie in the ground too, never on top of it as a plate.

### Under fire: people and their wounded

Asked for by Stefan on 28 December; the numbers are to be tuned in play. For the living people among the foes, never for forms, and never in a raid.

- **People feel all of it.** Lost blood, failing breath or a ruined arm or leg makes the Unlit and the Hearthless fall back, keep to cover or run, as a torn body does. Forms do not care.
- **The order is that of real care under fire:** fight back first, then get to cover, then treat yourself. The one thing done under fire is a strap round an arm or a leg that is bleeding out. All else waits for a lull.
- **A friend comes only in a break in the fighting.** One of the band, never two, runs out, drags the fallen man to cover by his collar and binds him there. Shot at, he lets go and fights. Nobody goes out to one who is past help.
- **One who has been bound is done with fighting,** and limps off. A band that has lost half its people may lose heart, and each of them may run for good.
- **A downed Hearthless can be spared.** He asks for help. A pilgrim who treats him gets his thanks, such as they are, and what he carries. It is worth as much as slaying him.
- **One who was spared comes back, once.** Some days later, by day, he stands by a road with empty hands and waves. He tells the pilgrim where a Hearthless band camps, which marks it on the map, and walks on. He will not come in to a fire. His lines are in Road lines, section 3.

### One shooting model (30 December, the systems review, approved by Stefan)

Every gun in the waste is fired by the same rules, the pilgrim's and the foes'. The numbers are starting points to tune in play.

- **Foes aim through the pilgrim's cone.** A gunman has a Marksman rank of its own: the Hearthless 2 to 4 (guns badly kept, and badly held), the Unlit and the Salt Riflemen 4 to 7 (drilled), the Unlit Marksman 10 to 12, the Man in the Coat 9. Its miss is the cone of that rank with its gun, as a pilgrim's is: aimed when it stands, from the hip when it moves. A pilgrim on the move is harder to hold (up to twice as hard at a run), and one it has not yet turned to harder still.
- **Nerves for both sides.** A foe's nerves rise a step for a round cracking past it within 2 m, a step for a wound and a step for one of its band falling near it, up to 3. A pilgrim's rise half a step for each round that comes past within 2 m or strikes beside them, up to 3, on top of foes near and a blow taken.
- **Frightened, a shooter points the gun.** The more frightened and the greener, the more a shot is pointed, not aimed (a Hearthless under fire all but stops using his sights; a trained hand keeps them). This is why real gunfights miss so much, and why fire sent back at a gunman, close past it, spoils its aim: suppressing fire works. No gunman in a fight is calm: being fired on by an armed pilgrim is itself one step and a half of nerves, so a drilled gunman lands about a third of its rounds on a still pilgrim at 45 m, fewer on one who runs, and a frightened or green one far fewer. Its glint is the warning.
- **A round hurts as the same round does.** A foe's round hurts a pilgrim as the same round from a pilgrim's gun hurts a foe, times 0.45 (a pilgrim is harder to drop than a foe of the waste, and the land and the night still weigh it). A Hearthless pistol round does about 8 where it lands, a rifle round about 22, a load of buckshot about 43 if it all lands. Fewer rounds land than before, and those that land wound more often.
- **Foes lead a moving pilgrim,** by most of the time their round takes to arrive (an Unlit Marksman nearly all of it). A pilgrim who turns or stops as it fires still slips the round.
- **A shotgun is a shotgun in any hands.** Nine pellets of 00 buck, the same pattern from a foe's gun as from the pilgrim's.
- **Harm comes from the round, not the gun.** A round's harm is the square root of its energy as it leaves the barrel (the 9 mm at 18), so the same 7.62 hurts alike from the Sunglass Carbine, the Belt Gun and the Minigun. The guns that fire many pay as real ones do: the Minigun feeds only on Linked Belts, linked by hand at a bench from rifle rounds, bar iron and a good fitting, and never sold.
- **Nobody steps out of a bullet's way.** A dodge lets a bite, a blade, a thrown spear, an arrow or a gob go by; a round it can only take the body out of the line of, if it is not there yet.
- **Cover is cover for both sides.** A foe's round goes through planks, tin and straw as a pilgrim's does, and stops in stone and earth.
- **A round strikes a place.** Head, trunk, arm or leg, by where it struck; only what is worn over that place guards it. Blows that carry no point (a bite, a blast) land by the dice, on all one wears.
- **A dodge steps out of the air, not the ground.** What a pilgrim stands in (a fire, a bile pool, a scalding vent) burns through a dodge.
- **What is called in grows with the land; what is thrown grows with the work.** An airstrike, the Gun Run, the gunship and the Hellfire do as much more to foes as the land's foes have more health. A frag and a salt mine take the five steps of work as guns do. Both tell on foes only: what reaches a pilgrim is the burst as it is.
- **The range is honest.** The range desk sets the hand the guns are tried in, from Green (a new pilgrim's 3) to Master (18).

### The pilgrim

- **Five wounds:** a light bleed, a heavy bleed, a broken bone, a chest wound, a knock to the head. Light bleeds and knocks pass by themselves.
- **One key treats the worst wound** with the right thing: a bandage, a tourniquet, *ash-moss* (packing for a wound in the body, a moss that grows in ash and stops blood), a splint, or a *wax patch* (a waxed cloth that seals a chest wound). A first aid kit holds them.
- **A friend treats you faster** than you treat yourself.
- **A night in a bed halves the time a lasting hurt has left:** cracked ribs, a cracked skull or shaky hands after a fall. The pilgrim’s own bed or an inn’s will do. A plain bedroll or a nap will not.

### Townsfolk

- The player can never hurt a townsperson. A raid can.
- People of the story, of a tale or of a live quest, and every named trader, healer and leader, go down but never die. Children are never hurt.
- Helping a wounded townsperson earns standing with that town, up to three people a night. Nothing is lost for failing to reach someone.
- They say what hurts and ask for help (Voices and barks, section 20; Road lines, section 12).

## 17. The foes' spread and the danger curve (0.51, approved by Stefan on 29 December)

Asked for by Stefan on 29 December, after a playtest in which half the bestiary was known within a few hours. Each form now has a home land or isle, new kinds come with the fires, the isles are where the armour is, and a check in the tests (`debug_foecurve`) models every stage of the road and fails if one becomes a wall or the bestiary fills too fast.

### What other open worlds do

| Game | How danger rises | What Brelm takes from it |
| --- | --- | --- |
| Valheim | Each biome has its own creatures and a fixed danger; a boss's trophy opens the gear (and the ward) the next biome asks for. Few creatures cross biomes, so each biome is new to learn ([PC Gamer's biome order](https://www.pcgamer.com/games/survival-crafting/valheim-biome-order/)) | A form belongs to one or two lands. The ward and the arms are made before the land that needs them |
| Elden Ring | No level scaling: a region's foes are as strong as the region, and the player chooses where to go. Being free to go elsewhere is what makes a hard region fair ([Game Developer](https://www.gamedeveloper.com/blogs/how-elden-ring-succeeds-by-ignoring-20-years-of-open-world-design)) | Danger stays set by place (distance and land), never by the pilgrim's level. A hard isle can be visited early and left |
| Oblivion, then Skyrim | Oblivion levelled the world with the player, which made levelling feel pointless; its own designer called it a mistake and Skyrim fixed it with a better system ([GamesRadar](https://www.gamesradar.com/games/the-elder-scrolls/as-oblivion-remastered-introduces-new-fans-to-bethesdas-iconic-2006-rpg-ex-elder-scrolls-dev-admits-the-level-scaling-system-was-a-mistake-eventually-fixed-in-skyrim)) | Nothing in Brelm grows with the pilgrim's level or gear |
| Terraria | Beating one boss rewrites the world (Hardmode): new foes everywhere | The fires already do this at five; now every fire widens what the mainland sends |
| Open worlds in general | If every zone must be possible first, the late game goes flat; if it is tuned for the late game, the early spike drives players off ([Game Developer](https://gamedeveloper.com/design/doing-difficulty-right-the-problem-of-open-world-games)) | Measure the curve per stage and keep both ends inside limits |

### The rules

- **Six commons, then homes.** The Ash Stalker, Bile Choir, Cinder Mote, Tar Crawler, the Hollowed and the Howler walk every land from the first night. Every other form has one home land, two at most, and comes in there one danger at a time (the table in the Foes tab, "Where the forms walk").
- **The fires set the kinds, distance sets the strength.** How many fires have burned sets the highest danger of form the mainland sends: danger 2 with none or one, 3 from two fires, 4 from four. Distance and land still set each form's health, harm and plate, as before.
- **The answer comes before the problem.** No plated form rises anywhere before two fires burn, when the armoury makes piercing rounds (the Sledge comes with the first, frag grenades from the start).
- **The isles are where the armour is.** The isles keep their own forms at danger 4 from the first crossing, so a raft trip at two fires is a dare: land, gather, and run. From three fires (rockets, the Glaive and the Battle Axe), every fleshly foe on an isle, near or far or a Far Shore, wears plate of 40% of its health (at most 240) and strikes 20% harder. A form whose own plate is thicker keeps its own.
- **The first fight is at pistol range (0.52, approved by Stefan on 30 December, from the systems review).** Until the first fire burns, the Hearthless carry pistols, sawn-offs and bows, and no gunman of the people opens fire beyond 55 m or keeps further off than 22 m. Rifles and the Unlit Marksman's long shots come with the first fire, with the armoury's long guns. The pilgrim sets out having fired the pump gun and the pistol: those two kinds of hand begin at rank 3, Learning. Wren's tale *Notches on the Step*, open from the start, teaches standing, kneeling, resting with a held breath, the glint and cover by doing them.
- **Six armoured forms** fill the deep end of the lands that had none of their own: the Wagon-Back (dunes), the Salt-Crusted Hauler (salt), the Scalded Penitent (Hrafnsey), the Stone-Carrier (the Sunk Fen), the Muster Sergeant (Kalaja) and the Unlit Stoker (Cogwright). The Foes tab has their stories.

### The curve, as measured (29 December)

`debug_foecurve` walks the whole map at each stage of the road, takes what rises there, and gives the pilgrim the kit the road has opened by then (the arms the armoury makes at that many fires, the step of work, the guard of their armour, their health). For every form it finds the best answer and the seconds it takes; for a typical pack (a lead and three of the rest, the lead weighted as often as the land sends it) it adds up the harm done before the pack is down, as a share of the pilgrim's health. A slow form is kited and reaches less; a lurker or a stampede strikes in passing.

| Stage | Danger | Fires | Typical pack | Worst pack |
| --- | --- | --- | --- | --- |
| The Ash Plains, first nights | 1 | 0 | 0.34 | 0.34 |
| The dunes and the forest | 2 | 1 | 0.41 | 0.41 |
| The salt and the marsh | 3 | 2 | 0.48 | 0.65 |
| The basalt, the far rim | 4 | 4 | 0.67 | 0.83 |
| The near isles by raft (Hrafnsey, Fen, Kalaja, Cogwright) | 4 | 2 | 0.81 to 1.10 | 1.01 to 1.83 |
| The near isles, armed | 4 | 4 | 0.60 to 0.89 | 0.75 to 1.37 |
| Quietglass, the Thousand Domes | 4 | 6 | 0.68, 0.77 | 0.68, 0.77 |
| The Far Shores | 5 | 7 | 0.77 to 0.93 | 0.83 to 1.20 |

The check fails if a typical pack passes 0.95 (1.4 for the raft trip), a worst pack passes 1.6 (2.4), one foe takes more than 16 seconds of its best answer (20), a stage of the waste is more than a quarter easier than the one before it, a late isle or shore is under 0.6 of the basalt, a form other than the commons is sent by more than two lands, or the bestiary shows more than 32% of itself with no fire lit, 52% at two fires, or 85% at four with the near isles. It stood at 27%, 45% and 81%. Before this change, 50% of the bestiary walked the mainland at danger 3, which the hard lands reach 750 m from where you wake.

**Since 30 December (the systems review, approved by Stefan):** the share of a gun's rounds that land is no longer a flat 0.6. It is the Marksman cone of the hand the road has given by that stage (about 1, 8, 18, 40, 62 and 75 hours of play at 0, 1, 2, 4, 6 and 7 fires, half of it with the kind in hand, never under the start hand), stood up, with the nerves of a foe close (L 1, or 1.5 against gunmen) and half the sway not caught, at the range the form is fought at (12 m for one that comes in, 25 m for a spitter, its own keep for a gunman); automatic fire scatters as a string does. A blade against one that keeps off first crosses the ground to it. Gunmen strike with their own rounds (the gun's cadence and the same spread their rounds fly with), for half the fight; a third of packs carry one, as `pack_at` sends them. Each written band of the home lands is fought too, as many as it is: its guns shoot while they stand, its knives and spears come once the guns are down. A band fails the check if its mean passes 1.6 of the pilgrim's health, or the worst one in ten passes 2.4. A bot fight (`debug_gunfight`) fights the first land's Hearthless with the start kit and the real cone and rounds, kneeling in the open, and must win both fights with less than the pilgrim's health lost.

The numbers are a model, not a playtest: they leave out head shots, grenades, cover, friends and skills, so they are read against each other, not as a promise. The playtest log now notes the land, the danger and the fires at each first kill and each fall, and `tools/playlog_pace.py` turns the logs into the bestiary's pace by the hour and the falls by stage, to set beside the model.
