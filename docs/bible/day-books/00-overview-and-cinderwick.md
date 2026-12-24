# Brelm day books: every townsperson, town by town

Dec 24, 2026 · @Stefan Hjorleifsson

**Status: approved by Stefan on 24 December 2026, with the life stories and the larger Crossing cast.** This doc is canon and part of the bible: the bible’s Day books tab points here, and a copy of every tab is in `docs/bible/day-books/`. Phase 2 builds on it.

This doc names everyone who lives in each town, not only the people you can talk to. For each town it gives the places a day can name, who lives in which house, the full roll of residents, what the town looks like hour by hour, and how the week, the feasts and the weather change it. It builds on the approved [Day books tab](https://claude.ai/artifact/QY4jQifWfqW8Tn5PsZ8YT5#993ae7e8-bd46) and keeps everything already there: its trade patterns, its named people and their hours.

**Cinderwick sets the standard.** Every other town follows its shape. Code wins where the bible and the game disagree, so each town starts from what the game already builds (its gates, its inn, its smithy, its stalls and its watchtower).

**Two kinds of resident.**

- **Named people** have a talk menu, tales and a full day book. They are the people in `world/places.gd` and the bible’s register.
- **Roll folk** are everyone else. Each has a first name, a home, a trade, a haunt and one tell (something they do that you can see from 20 m). They get the light townsfolk prompt and barks, never tales. The journal names them once you have spoken to them (“Bette, digger”).

**New names.** Every new name was checked against the bible and the game’s code (`places.gd`, `settlers.gd`, `births.gd`, `mount.gd`) so no written name is used twice. The Crossing and Hearthholm are too big to write out, so most of their people are drawn from name pools and told apart by house or hearth.

## Every town at a glance

The plan’s targets are 18 to 30 in view in a home town, 10 to 18 in a far town and 6 to 10 in a camp. Every town meets its approved “in view” figure.

| Town | Lives there | In view by day | Named | Tab |
| --- | --- | --- | --- | --- |
| Cinderwick | 29 | 20 to 26 | 6 | This tab, below |
| The Lantern Well | 28 | 18 to 24 | 6 | The Lantern Well |
| Saint Hesk’s Crossing | About 700 (14 named, 107 written, the rest drawn) | 120 to 180 | 14 | Saint Hesk's Crossing |
| The Quiet Kiln | 25 | 18 to 22 | 5 | The Quiet Kiln |
| Mourner’s Rest | 22 | 16 to 20 (30 or more on Bone-day) | 5 | Mourner's Rest |
| Gallowmere | 29 | 18 to 22 | 7 | Gallowmere |
| Saltreach | 13 | 10 to 13 | 3 | The far reaches |
| Ember Hollow | 14 | 10 to 14 | 3 | The far reaches |
| Last Light | 7 | 5 to 7 | 3 | The far reaches |
| Hearthholm | 44 (11 written, the rest drawn) | 14 to 18 | 5 | The Far Shores |
| Rimefold | 13 | 10 to 13 | 3 | The Far Shores |
| The Hanging Town | 17 | 14 to 17 (2 in the hot hours) | 5 | The Far Shores |
| Shadewell | 12 | 10 to 12 | 3 | The Far Shores |
| Stillwater | 16 | 14 to 16 | 4 | The Far Shores |
| Hornring | 12 | 9 to 11 | 3 | The Far Shores |
| Lens Camp | 7 | 5 to 7 | 3 | The Far Shores |
| Hatch Post | 8 | 6 to 8 | 2 | The Far Shores |

## Decisions approved with the day books

Stefan approved all of these on 24 December 2026, with the rest of the doc. These are the calls that change something already written, or set a rule for every town.

1. **People for the game’s buildings.** The game raises an inn, a smithy, stalls and a watchtower in every town, and the approved tab had nobody to work some of them. I added innkeepers, smiths (a pick-mender at Cinderwick, a cooper at the Well), and small watches. Is that the right fix, rather than removing the buildings?
2. **Roll folk get names.** Every resident has a first name, shown in the journal once you have spoken to them, but only named people get tales and a talk menu.
3. **Drawn rolls for the two big towns.** The Crossing (about 700) and Hearthholm (44) are filled from name pools and household tables, not written one by one.
4. **Two gates everywhere.** The game builds a north and a south gate in every town. The approved tab named only Cinderwick’s south gate; this doc uses both.
5. **The Kiln at the Blink.** The calendar puts out every fire at the Blink, but the kiln “has not been cold in forty years”. Proposed: its doors are shut so no light shows, and Hal sits up with it.
6. **Aldo Kross is named in Gallowmere** as well as in the road ledger, since he lives there.
7. **Small new customs:** Mourner’s Rest keeps a house for the dead with a lamp lit each dusk; the Rest keeps its winter dead in a cold room until the Thaw; Gallowmere buries its own at night with no bell; the Lantern Well does not bury its own, and its cart takes the dead to the Rest on Bone-day.
8. **Dark houses.** Most towns keep one dark house with a reason (the Pike house at Cinderwick, Annet’s at the Well, the apprentices’ at the Kiln). The Cinderwick rebuild needs nine houses to hold them.

## Cinderwick, the salt camp

Twenty-nine people live in Cinderwick: six named people and twenty-three roll folk, in thirteen homes. By day 20 to 26 of them are in view, by evening about 18, and after 23:00 only the night watch and the camp’s one drinker. It is the town every player starts in, so it is the model for the rest.

**At a glance.** A walled camp of salt-diggers, the first to take in the cast-out. Salt-block walls that never fell, low salt-block houses with white-crusted roofs and red doors, and one tall smoking chimney over the boiling house. The talk is dry and counts things. It has no temple and never has (the salt was holy enough).

| Trade | People | Of whom named |
| --- | --- | --- |
| Salt-diggers | 8 | Tobin |
| Salt-boilers | 3 | Jessa Coldpan |
| Watch by day | 4 |  |
| Watch by night | 3 | Wren |
| Carters | 2 | Abram |
| Innkeeper and cook | 1 |  |
| Pick-mender (the smithy) | 1 |  |
| The old | 1 |  |
| Children | 5 | Pim |
| Elder | 1 | Maud |

The approved tab’s trade counts stand. Two places the game already builds had nobody to work them, so two roll folk are added: the innkeeper (the approved tab’s “cook” keeps the inn, which is the cook-house) and a pick-mender for the smithy.

### Places

Every place a day can name. Keys are for the code. “In game” means `_town_plan` already raises it; “new” means the Phase 1 rebuild of Cinderwick must add it.

| Key | Place | In game | What happens there |
| --- | --- | --- | --- |
| `gate_s` | The south gate | Yes | The main gate. Garth unbars it at first light and bars it at dusk. The cast-out come in here. |
| `gate_n` | The north gate | Yes | The road gate, toward the Crossing and the Well. Carters leave and come back here. |
| `wall` | The wall walk | Yes (the palisade) | Day watch by day, night watch from dusk. Salt-block in the rebuild. |
| `tower` | The watchtower | Yes | Edric calls the hours from it at night. The watch-house stands at its foot. |
| `fire` | The fire in the square | Yes | Maud’s court in the morning, lessons, the evening crowd. |
| `inn` | The inn (the cook-house) | Yes | Joss cooks from 3:00. Meals, beds for travellers, the inn yard where Colm drinks late. Its sign name is the one the game gives it. |
| `well` | The well | Yes | Water at dawn and dusk. Washing on Cloth-day. The children race round it on the Long Day. |
| `stall_t` | Tobin’s stall | Yes (stall 1) | Salt, salted meat and bandages, from noon to dusk. |
| `weigh` | The weigh stall | Yes (stall 2) | Old Marl weighs and sacks salt in the afternoon. The salt market on Salt-day. |
| `smithy` | The smithy | Yes | Hugh mends picks and shovels. The hammer is heard from 50 m. |
| `store` | The salt store | New | The strongest house, salt-block, with one iron door. Maud holds the only key. The children and the old shelter here in a raid. |
| `boil` | The boiling house and its chimney | New | The pans boil from dawn. The chimney is Cinderwick’s skyline. Cold only in an ash storm. |
| `racks` | The drying racks | New | Beside the boiling house. Salt raked out in the afternoon; covered before rain. |
| `gatehouse` | The gate-house and mule stall | New | By the north gate. Abram and Kip sleep in the loft over the mule. |
| `pans` | The pans | New | Outside the east wall: dig pits, sack heaps, a hand-cart track to the south gate. |
| `graves_e` | The east graves | New | Under the east wall. Jory lies here. Most of the 312 dead. |
| `graves_w` | The west graves | New | Under the west wall. Elsbeth’s grave (empty, a writers’ secret). Jessa leaves a sack of salt here every Salt-day. |

### Homes

Thirteen homes. Every door in Cinderwick is madder red. A lit window means someone is home and awake.

| Home | Who lives there | Kind of building | Notes |
| --- | --- | --- | --- |
| The elder’s house | Maud, Pim | House, by the store | Maud’s sealed jar of the Order’s oil is under the floor (a writers’ secret until Act I). |
| Tobin’s hut | Tobin | House, small, by the east wall | His lamp is the last lit in the camp most nights. |
| Jessa’s lean-to | Jessa Coldpan | Lean-to on the boiling house | Warm all year from the pans. |
| The watch-house | Wren, Clem, Edric | At the tower’s foot | Shutters closed by day while the night watch sleeps. |
| The gate-house loft | Abram, Kip | Over the mule stall | Dark on nights both carters are away. |
| The inn | Joss, Lute | The inn | Their room is behind the counter. |
| The smithy loft | Hugh, Oswin | Over the smithy |  |
| Hobb’s house | Hobb, Bette, Nim, Arlo | House | The loudest house at supper. |
| Garth’s house | Garth, Peg, Dory | House, by the south gate |  |
| The brothers’ house | Colm, Sim, Ludo | House | Ludo is their uncle. |
| Marl’s house | Old Marl, Tansy | House | Marl’s daughter Tansy keeps it. |
| Haf and Brin’s house | Haf, Brin | House |  |
| The newcomers’ house | Dace, Quen | House, by the south gate | Where Maud puts whoever the dust brings in. Settlers and the taken-in go here first. |
| The Pike house | Nobody | House | Dark for nine years, since Maud cast Garrow Pike out (the Cold Pans, road ledger). Kept, not given away. |

The rebuild needs nine ordinary houses: the elder’s house, Tobin’s hut, the six family houses and the Pike house. The watch-house, the gate-house, the lean-to, the inn and the smithy are their own buildings.

### The roll

Everyone in Cinderwick, with their hours. Hours are the game clock. “Dusk” is the game’s dusk for the season, so it moves; the other hours do not. The six named people keep the hours of the approved tab, filled in by the hour.

**Named people**

| Name | Age | Trade | Home | Wake | Morning (7 to 12) | Midday | Afternoon (13 to dusk) | Evening | Sleep | Tell |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Maud | 61 | Elder | Elder’s house | 6:00 | Holds court at the fire | Eats at the fire with whoever is there | Walks the wall; checks the store, key in hand | **The graves at dusk with a lamp (Jory’s, east; Elsbeth’s, west)**, then the fire | 22:00 | Touches the salt-key when she lies |
| Pim | 9 | Child | Elder’s house | 6:00 | Lessons at the fire until 10:00, then errands for anyone | Eats at Maud’s | Follows the pilgrim if one is in town; else plays at the pans’ edge | Indoors at dark | 20:00 | Always knows who is lying |
| Tobin | 45 | Salt-digger and trader | Tobin’s hut | 4:00 | Digs the pans from 4:30 | Opens his stall | Sells at his stall until dusk | Drinks at the fire, talks too much | 22:00 | Prays with salt in his mouth |
| Wren | 32 | Watch of the Wall (night) | Watch-house | 14:00 | Sleeps | Sleeps | Cleans her rifle on the wall steps (14:00 to 16:00); eats at the inn | **On the wall from dusk to dawn** | 7:00 to 14:00 | Cuts a notch for every form |
| Jessa Coldpan | 40 | Salt-boiler | Jessa’s lean-to | 4:00 | Stokes the pans from first light | Eats at the boiling house | Rakes salt onto the racks | The fire, singing | 21:00 | Hands white to the wrist |
| Abram | 50 | Carter | Gate-house loft | 4:00 | Away on Salt-day and Iron-day; else harness and loading at the gate-house | On the road, or the gate-house | On the road, or the gate-house | The fire, if back | 22:00 | Talks to his mule, not to people |

**Roll folk**

Roll folk keep their trade’s pattern from the approved tab unless a cell says otherwise. Diggers wake at 4:00, dig outside the east wall, eat at the pans’ edge and are back inside an hour before dusk.

| Name | Age | Trade | Home | Work | Midday | Evening | Sleep | Tell |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Hobb | 38 | Digger | Hobb’s house | The pans | The pans’ edge | The fire | 21:00 | Carries two picks, one on each shoulder |
| Bette | 36 | Digger | Hobb’s house | The pans | The pans’ edge | **Home with the children**, not the fire | 21:00 | Counts sacks aloud as she fills them |
| Colm | 44 | Digger; the camp’s drinker | Brothers’ house | The pans, slowly | The pans’ edge | **The inn yard until 1:00** | 1:00 | Sings the wrong words |
| Sim | 41 | Digger | Brothers’ house | The pans | The pans’ edge | The fire; fetches Colm home at 1:00 | 1:00 | A hat of salt-stiff linen, always |
| Dace | 29 | Digger, cast-out, taken in two winters ago | Newcomers’ house | The pans | The pans’ edge | The fire | 21:00 | Looks up every time the gate opens |
| Quen | 24 | Digger, cast-out, taken in last Salt Frost | Newcomers’ house | The pans | The pans’ edge | The fire’s far edge, alone | 21:00 | Flinches when the fire cracks |
| Tansy | 33 | Digger | Marl’s house | The pans | **Takes Marl his meal at the weigh stall** | The fire | 21:00 | A red scarf over her mouth at the pans |
| Peg | 35 | Salt-boiler | Garth’s house | The boiling house, then the racks | The boiling house | The fire | 21:00 | Hums the boiling count |
| Ludo | 52 | Salt-boiler | Brothers’ house | The boiling house, then the racks | The boiling house | The fire | 21:00 | Tastes the salt off his thumb |
| Garth | 46 | Head of the day watch | Garth’s house | Unbars the south gate at first light; the gate all day | At the gate | **Lights the gate lamps and bars the gate at dusk**, then home | 21:00 | Unbars the gate with his shoulder |
| Haf | 30 | Day watch | Haf and Brin’s house | The wall | On the wall | Home | 21:00 | Presses clay cats from a mould between rounds |
| Brin | 31 | Day watch | Haf and Brin’s house | The wall walk | On the wall | Home | 21:00 | Walks the wall; never stands still |
| Oswin | 19 | Day watch | Smithy loft | The north gate | At the gate | The inn | 22:00 | Polishes a rifle he has never fired |
| Clem | 40 | Night watch | Watch-house | The wall, dusk to dawn | (asleep) | Trims the wall lamps at dusk | 7:00 to 14:00 | Carries the lamp oil can on his belt |
| Edric | 23 | Night watch | Watch-house | The tower, dusk to dawn | (asleep) | Climbs the tower at dusk | 7:00 to 14:00 | Calls the hours from the tower: “Three. All quiet.” |
| Kip | 26 | Carter | Gate-house loft | **Leaves for the Lantern Well on Ash-day, back for the Salt-day market**; else the mule and the gate-house | The gate-house | The fire | 22:00 | Whistles for the mule |
| Joss | 48 | Innkeeper and cook | The inn | Ovens from 3:00; serves breakfast, the midday pot and supper | Sends the pot out to the pans with Lute | Serves the inn yard; shuts the door on Colm at 1:00 | 1:00; naps 14:00 to 16:00 | Ladle in her belt like a knife |
| Lute | 10 | Child | The inn | Lessons at the fire, then the inn’s errands | **Carries the midday pot to the pans’ edge** | Indoors at dark | 20:00 | Walks with the pot held high |
| Hugh | 57 | Pick-mender | Smithy loft | The smithy 7:00 to 18:00 | The inn yard | The inn | 22:00 | Tests every edge on his thumbnail |
| Old Marl | 70 | Once a digger; the camp’s counter | Marl’s house | Teaches the children to count at the fire (7:00 to 10:00); weighs and sacks salt at the weigh stall (13:00 to dusk) | The weigh stall | The fire, near the heat | 21:00 | Counts everything aloud |
| Nim | 8 | Child | Hobb’s house | Lessons, then errands and play near home | At home | Indoors at dark | 20:00 | Chases the mule |
| Arlo | 6 | Child | Hobb’s house | Lessons, then play by the well | At home | Indoors at dark | 20:00 | A clay cat on a string, never let go |
| Dory | 11 | Child | Garth’s house | Lessons, then the racks with her mother | At home | Indoors at dark | 20:00 | Bosses the younger ones |

**Who is not here.** Nobody in Cinderwick is a cleric, a healer or a washer. The sick go to Sister Agna at the Well; each house does its own washing on Cloth-day. Every child wears a clay cat on a string (Peoples and factions).

### Lives

Each person in the same shape as the Lives tab, kept short: where they came from, what happened, what they want, what they hide, who they are tied to. People talk about their own lives, not the plot. What is marked **Hides** is for writers; a player learns it in pieces, or never.

**Maud, Tobin, Wren and Pim** have their full lives in the Lives tab. What the day book adds: Maud stands longest at the west grave, which the camp takes for grief. Tobin’s lamp is the last lit because he does his Gallowmere sums at night. Wren’s notches run up the wall steps where she cleans her rifle, and she has started a second step. Pim’s lessons with Old Marl are why she counts everything, including lies.

**Jessa Coldpan, 40, salt-boiler.** Born a Pike, Garrow’s younger sister. When Maud cast Garrow out nine years ago, Jessa took the boilers’ name, Coldpan, so she would not carry his. She has stoked the pans since she was twelve and sings the songs her mother sang over them. **Wants** her brother home before Old Prynne dies. **Hides** the sack she leaves at the west wall every Salt-day. Maud knows, and has never said so. **Ties:** Garrow and Lem Pike (the Cold Pans); works beside Peg and Ludo.

**Abram, 50, carter.** Drove the seventh of the eleven wagons Orla lost, twenty years ago. He walked in from the dust alone, leading the mule’s mother, the only other thing that came out. Cinderwick took him in and he never went back to the Crossing. Talks to the mule because she is that mule’s daughter. **Wants** to die on a road in daylight. **Fears** being out after dusk, and has never once been late back. **Ties:** Orla remembers his name; he has not told her he lived.

**Hobb, 38, digger.** Born in the camp, the strongest digger it has. Carries two picks because one breaks. **Wants** his sons to dig. **Ties:** Bette; Tobin, whom he trusts like everyone does.

**Bette, 36, digger.** Came from the Lantern Well as a vat-girl at sixteen, on Kip’s father’s cart, and married Hobb on the Oath. Counts sacks aloud because the Guild’s weighers short her, and she wants witnesses. **Fears** that her luck will turn: she has lost no child, and in Cinderwick that is rare. **Ties:** Hobb, Nim, Arlo; Selma at the Well is her cousin.

**Colm, 44, digger; the camp’s drinker.** The best digger in the camp until the Ashfall collapse six years ago, which took his partner Arn and left Colm under the salt for a night. Arn is among the Salt-Bones now, beside Tobin’s father. Colm sang the right words at Arn’s burial, and has sung the wrong ones ever since. **Wants** not to remember. **Ties:** Sim, who fetches him home; Ludo, who taught him.

**Sim, 41, digger.** Colm’s brother. Fetches him from the inn yard at 1:00 every night and has never complained once, which Colm finds worse. The salt-stiff hat was their father’s. **Wants** Colm to stop. **Hides** a jar of salt he is saving to buy Colm a place at Saltreach, far from the pan that took Arn.

**Ludo, 52, salt-boiler.** Colm and Sim’s uncle, who raised them. Can tell the grade of salt by tasting it off his thumb, and Marro once offered him a place grading at the Crossing. He said no in four words. **Ties:** Jessa, who he thinks should have married.

**Dace, 29, digger, cast-out.** A porter at the Crossing until a Guild debt he could not pay. The quarters would not serve him, so he walked south and Maud took him in two winters ago. **Fears** the Guild’s debt-men, so he looks up every time the gate opens. **Hides** that he still owes Marro, and Marro knows where he is. **Ties:** Big Jansa, who hired him once; Quen.

**Quen, 24, digger, cast-out.** Says she came down the Kiln road. She came from Gallowmere, and Cinderwick hates Gallowmere. She flinches at the fire’s crack because she grew up where nobody kept one bright. **Wants** to be from here. **Hides** where she is from; Pim knows she is lying, and has told nobody yet. **Ties:** Dace, who is the only one who does not ask.

**Tansy, 33, digger.** Old Marl’s daughter. Wears a red scarf over her mouth at the pans; it was her mother’s, who walked into the dark when Tansy was ten. **Wants** her father to stop sitting at the weigh stall in the cold. **Ties:** Marl; Bette, her friend at the pans.

**Old Marl, 70, the camp’s counter.** Dug the pans for fifty years. Kept the count of the dead before Maud learned all their names, and taught her. Teaches the children to count because counting is what Cinderwick does instead of praying. **Hides** that he has always thought Elsbeth’s grave was dug too shallow. He has never asked. **Ties:** Maud, Tansy, every child in the camp.

**Garth, 46, head of the day watch.** Born in the camp; Jory’s last apprentice on the wall, before Jory died. Took the day watch after him and has opened the south gate every morning for twenty years. **Wants** Dory to dig, not watch. **Ties:** Peg, Dory; Maud, to whom he still says “Jory would have”.

**Peg, 35, salt-boiler.** Brannoch’s niece, from Saltreach. Came for Garth after he guarded a cart there, and stayed. Hums the boiling count so the pans are turned on time. **Ties:** Garth, Dory; Brannoch, who writes to her once a season and spells nothing right.

**Haf, 30, day watch.** Presses clay cats from a mould between rounds: for the Blink, and for any child in the waste whose death reaches the camp. There are more of them every year. **Ties:** Brin.

**Brin, 31, day watch.** Walks the wall and never stands still. Twelve years ago, on the night Tam died, Brin froze on the wall at nineteen and did not shoot. **Hides** it. Wren knows, and has never said. **Ties:** Haf; Wren, who insults him like a brother.

**Oswin, 19, day watch.** Hugh’s son. His mother died when he was born. The rifle he polishes was made by Old Hal and given to him by his father at fifteen. He has never fired it and does not know if he can. **Wants** to be on the night watch, with Wren.

**Clem, 40, night watch.** Born in the camp, the best lamp-man it has. Trims the wall lamps at dusk because Tam’s lamp went out the night he died, and Clem is sure a lamp would have saved him. **Ties:** Wren, Edric.

**Edric, 23, night watch.** The youngest of the three, trained by Wren. Calls the hours from the tower, and says “All quiet” even when it is not, so the camp keeps sleeping. Wren tells him off for it every night. **Wants** Wren to say he is good.

**Kip, 26, carter.** Born on Orla’s line, a caravan child, and settled at Cinderwick when his father did. Goes to the Well on Ash-day for oil and stays the night, for Liesl, the healer’s helper. Neither has said anything. **Ties:** Abram, who taught him the roads; Liesl at the Well.

**Joss, 48, innkeeper and cook.** Cooked under Margery at the Lamplit Inn until a quarrel she will not talk about. Walked to Cinderwick with Lute in her arms. Lute’s father drove for Orla and did not come back. The ladle in her belt has been used on a raider, once. **Wants** Lute never to drive a wagon. **Ties:** Margery, who sends her a jar of something every Cloth-day without a note.

**Lute, 10, child.** Carries the midday pot to the pans and holds it high so nothing gets in. Wants to drive a wagon. Does not know his mother knows.

**Hugh, 57, pick-mender.** Old Hal’s first apprentice, long ago, who left the Kiln to be near the salt and a wife. Mends picks and sends the real work back to Hal on Iron-day. Tests every edge on his thumbnail because Hal did. **Ties:** Hal; Oswin.

**Nim, 8, Arlo, 6, and Dory, 11, children.** Nim chases the mule because Abram pretends to mind. Arlo’s clay cat was pressed by Haf the week he was born. Dory bosses the younger ones and wants to be Wren.

### Voice facts

What a voice is designed from, for everyone here who has lines. Trade and home are in the roll above; this adds age, gender, body and health, how they live, and temper. The town’s speech is dry, counting and practical (Voices and barks): numbers for nights, sacks and graves. Salt dust roughens every digger’s and boiler’s throat; the watch, the inn and the children have clean throats. The last column says what most sets each person apart from the rest of the camp.

| Name | Age | Gender | Build and body | How they live | Temper | Sets them apart |
| --- | --- | --- | --- | --- | --- | --- |
| Maud | 61 | Woman | Small, straight-backed, wiry; stiff knees in the cold; sound teeth | Elder; the best house in the camp, which is still two rooms; raises Pim | Steady, dry, slow to speak and never hurried; warmth kept under | The camp’s authority: low, even and unhurried, every word placed |
| Pim | 9 | Girl | Thin, quick, sharp-eyed; always grubby at the knees | Lives with Maud, fed well by camp standards | Blunt, curious, counts lies out loud | A bright child’s voice that asks what adults won’t |
| Tobin | 45 | Man | Broad, sun-cracked hands, a paunch from drink; salt-raw throat | Digger and trader; alone in a small hut, lamp late | Jovial on top, guilty underneath; talks too much when he drinks | Warm and chatty, a trader’s patter, a rasp from the salt |
| Wren | 32 | Woman | Lean, hard, a scar on her chin; sleeps by day and looks it | Night watch; the watch-house, shuttered by day | Sardonic, clipped, kind only in deeds | Short, cool and dry, a little hoarse from night air |
| Jessa Coldpan | 40 | Woman | Strong forearms, hands scalded white to the wrist; ruddy from the pans | Salt-boiler; a lean-to warm all year from the pans | Warm, stubborn, sings over work; grief for her brother kept quiet | The singer: full and warm, a chest voice, steam-roughened |
| Abram | 50 | Man | Weathered, rangy, a bad shoulder from the harness; few teeth on one side | Carter; a loft over the mule stall, shared with Kip | Withdrawn, gentle with animals, wary of people | Low and sparse; talks more softly to the mule than to anyone |
| Hobb | 38 | Man | Big, heavy-shouldered, the strongest back in the camp | Digger; the loudest house at supper, two sons | Hearty, plain, proud of strength | A big, booming, easy voice; laughs between words |
| Bette | 36 | Woman | Sturdy, broad-hipped, quick hands | Digger; a full house, her three at home every evening | Brisk, practical, quietly superstitious | Brisk and counting, a hint of the Well’s careful vowels |
| Colm | 44 | Man | Once strong, now soft and shaky; a crushed left hand from the collapse; red-faced from drink | Digger and the camp’s drinker; shares a house with his brother and uncle | Maudlin, charming when drunk, sharp when sober | Slurred and sing-song by night, flat and tired by day |
| Sim | 41 | Man | Wiry, stooped from carrying his brother home; salt-stiff hat | Digger; up at 1:00 every night | Patient, long-suffering, dry | Quiet, weary and patient; salt-rough |
| Dace | 29 | Man | Thin from hunger years, porter’s calloused shoulders, a broken nose | Digger, cast-out from the Crossing; the newcomers’ house | Nervous, watchful, eager to please | Quick and jumpy, with the Crossing’s polite city turns |
| Quen | 24 | Woman | Pale, slight, holds herself small; flinches at noise | Digger, cast-out; the newcomers’ house, alone at the fire | Guarded, soft-spoken, ashamed | Very quiet and flat; Gallowmere’s formal shortness slips through |
| Tansy | 33 | Woman | Lean, red scarf over her mouth at the pans; a dry cough | Digger; keeps house for her old father | Practical, protective, a little sharp | Muffled and husky, a dry cough between words |
| Peg | 35 | Woman | Round-faced, strong, steam-flushed | Salt-boiler; Garth’s wife, one daughter | Cheerful, steady, hums | Bright and round, with Saltreach’s loud, proud vowels |
| Ludo | 52 | Man | Thick-set, grey, burn scars on both arms | Salt-boiler; raised his two nephews | Gruff, few words, quietly proud | Gravelly and blunt; four words where others use ten |
| Garth | 46 | Man | Heavy, square, a shoulder worn from the gate bar | Head of the day watch; family house by the south gate | Dutiful, earnest, still in Jory’s shadow | Solid and formal, a watchman’s carrying voice |
| Haf | 30 | Woman | Small, round, clay under her nails | Day watch; shares a house with Brin | Gentle, sad-eyed, kind to children | Soft and warm, the gentlest grown voice on the wall |
| Brin | 31 | Man | Lanky, restless, always moving | Day watch; shares a house with Haf | Jittery, quick to joke, hides shame | Fast and over-bright, words tumbling |
| Oswin | 19 | Man | Gangly, unfinished, big hands | Day watch; the smithy loft with his father | Earnest, unsure, eager | A young man’s voice that cracks when pressed |
| Clem | 40 | Man | Middling, oil-stained fingers, night-pale | Night watch; the watch-house | Fussy, careful, superstitious about lamps | Precise and fussy, mid-pitched |
| Edric | 23 | Man | Slim, young, a clear set of lungs | Night watch; the watch-house | Hopeful, eager for praise | Clear and carrying, a caller’s voice |
| Kip | 26 | Man | Fit, sun-browned, quick | Carter; the gate-house loft | Easy, cheerful, shy about love | Light and cheerful; whistles between sentences |
| Joss | 48 | Woman | Broad, solid, burn marks on her forearms | Innkeeper and cook; a room behind the counter with her son | Tough, motherly, quick temper | Loud and commanding, a kitchen voice |
| Lute | 10 | Boy | Small, careful, strong for his size | Lives at the inn | Earnest, dreamy about wagons | A boy’s voice, careful and proud |
| Hugh | 57 | Man | Thick arms, half-deaf from the hammer, grey beard | Pick-mender; the smithy loft with his son | Calm, craftsman’s patience, praises work | Deep and loud, the way the hard of hearing speak |
| Old Marl | 70 | Man | Bent, bony, salt-gnarled hands, few teeth; bad chest | Once a digger; lives with his daughter, sits in the cold | Patient, teacherly, quietly doubtful | Old, thin and wheezy, counting in a sing-song |
| Nim | 8 | Boy | Skinny, all knees, always running | Hobb’s house | Loud, cheeky | A shrill, excited boy’s voice |
| Arlo | 6 | Boy | Small, round-cheeked | Hobb’s house | Shy, clings to his clay cat | The smallest voice in the camp, soft and lisping |
| Dory | 11 | Girl | Tall for her age, bossy stance | Garth’s house | Bossy, brave, wants to be Wren | A firm girl’s voice that gives orders |

### The town by the hour

What a pilgrim standing by the fire sees on an ordinary working day (Ash-day) in fair weather. “Out” counts people outdoors inside the wall or at the pans. The town check (Gameplay bible) should find 90% of them busy at each of these hours.

| Hour | Out | Where they are | What tells you the hour |
| --- | --- | --- | --- |
| 3:00 | 3 | Night watch on the wall | Smoke from the inn chimney: Joss is at the ovens |
| 4:30 | 5 to 7 | Night watch; diggers crossing to the south gate with picks; carters harnessing on away days | Lamps lit in the diggers’ windows |
| First light | 12 | Garth unbars the gate; the night watch walks to the watch-house; boilers stoke the pans | The boiling-house chimney starts to smoke |
| 9:00 | 24 | 8 diggers at the pans, 3 boilers, 4 day watch, Maud’s court at the fire, Old Marl and 5 children at lessons, Hugh at the smithy, Joss in the inn yard | The hammer from the smithy |
| 12:30 | 22 | Diggers eating at the pans’ edge, Lute carrying the pot out, Tobin opening his stall, Maud eating at the fire | Steam off the pot on its way out |
| 15:00 | 24 | 7 diggers, boilers raking at the racks, Tobin selling, Marl at the weigh stall, Maud on the wall, Wren on the wall steps, children at play | White salt drying on the racks |
| Dusk less 1 hour | 22 | Diggers coming in through the south gate with sacks; children called in | A line of sacks on the hand-cart |
| Dusk | 20 | Garth lights the gate lamps and bars the gate; Wren, Clem and Edric go up; Maud walks to the graves; folk gather at the fire | Gate lamps lit, the gate barred |
| 20:00 | 18 | The fire (about 12, Jessa singing), the night watch (3), the inn yard (Colm, Hugh, Oswin) | Children’s windows lit, then dark |
| 23:00 | 4 | Night watch; Colm in the inn yard | Tobin’s lamp, last in the camp |
| 2:00 | 3 | Night watch | Edric calls the hour |

### The week

| Day | What changes in Cinderwick |
| --- | --- |
| Ash-day | The week begins. Maud’s court runs long: she hands out the week’s work. Kip leaves for the Lantern Well at first light for lamp oil. |
| **Salt-day** | **The salt market.** Jessa leaves a sack by the west wall at first light and never says why. Abram takes the camp’s own salt to the Crossing at first light, before visiting carters can bring the price down; back by dusk on Oil-day. Kip is back by mid-morning. Carters from the Lantern Well and the Crossing come in (3 to 5 visitors) and buy at the weigh stall from 9:00 to 15:00. Folk spend the midday block at the market. |
| Oil-day | A working day. Lamp oil from Kip’s load is shared out at the fire at dusk. Abram is back. |
| Iron-day | Abram takes the broken picks to the Quiet Kiln at first light; back by dusk on Bone-day. Hugh works only on what the Kiln cannot. |
| Bone-day | The dead’s day. At dusk more folk than Maud go to the graves (about 6 to 10). Cinderwick buries its own under its walls; nobody walks to Mourner’s Rest. |
| Cloth-day | Washing day. Each house washes at the well in the morning; lines are strung between the houses by 9:00 and taken in before dusk. |
| **The Seventh** | **Hunger Night.** No market. Digging stops at noon; the diggers spend the afternoon on the wall with salt blocks and stakes. Supper is early. By dusk everyone is indoors but the watch. The day watch stays up too, so 7 are on the wall. The children and Old Marl sleep in the salt store, with Maud, behind the iron door. |

### Feasts and festivals

From the Calendar tab. Only what Cinderwick does differently is here.

| Day | Feast | In Cinderwick |
| --- | --- | --- |
| Thaw 1 | Naming Day | New children are carried to the fire and named quietly (or with the whole camp if Cinderwick is the festival town). |
| Thaw 2 | Restraint | **Nobody eats until the first lamp.** Joss cooks all day with the shutters closed. The camp eats when Garth lights the gate lamps. |
| Thaw 4 | Humility | Nobody wears a red scarf. |
| High Ember 6 | The Long Day games | The children race round the well. Old Marl counts the laps. |
| High Ember 7 | Bounty | Bread and salt are left at the south gate for the cast-out. |
| High Ember 9 | The Swift Cast | A stone is thrown off the wall walk for each old debt. |
| Ashfall 11 | Lantern Night | A lamp in every window for each of the year’s dead. Maud says every name at the graves, all 312. It takes until midnight. |
| Ashfall 12 | The Rift | Edric does not call the hours. |
| Ashfall 14 | Discernment | No lies until dusk. Pim’s best day of the year. Maud stays home. |
| Salt Frost 16 | The Hearth Feast | Doors left open at supper for anyone passing. |
| Salt Frost 17 | Wakefulness | One person sits up all night in every house. Lamps in every window. |
| Salt Frost 19 | The Oath | Vows renewed at the fire; weddings are held. |
| Salt Frost 20 | **The Blink** | The children set clay cats on every sill. Maud opens the salt store and Old Marl counts it aloud. At dusk every fire and lamp goes out; Maud relights the hearth from the coal in her clay cat, and the camp lights from it. |

### Weather and danger

| When | What Cinderwick does |
| --- | --- |
| Rain | Everyone runs to cover the racks first: a two-minute rush of the whole camp. The pans flood, so the diggers come in and sit in the inn. The boiling house keeps boiling under its roof. Children splash for ten minutes, then are called in. |
| Heat (High Ember) | Diggers start at 3:30 and come in at noon; they go back out from 16:00 until an hour before dusk. |
| Ash storm | Everyone indoors. **The boiling-house chimney goes cold:** the only time it does. The watch doubles. |
| Salt Frost | Frost on the pans; digging starts at 9:00. The evening moves from the fire into the inn. |
| Night | The gate is barred, lamps are lit on the wall, Edric calls the hours. Nobody is out but the watch and Colm. |
| A shot inside the wall | Everyone within 60 m runs indoors. The day watch (or by night Wren) comes to the sound. |
| A raid at the wall | The diggers go to the gate with picks and shovels, the watch to the wall. Maud takes the children, Old Marl and Joss into the salt store and locks the iron door. Joss carries the pot. No fight ever reaches the store (the Pim rule, for every child). |
| A death in town | The house of the dead goes dark for three nights. At the next dusk the camp walks to the graves together. The dead person’s place at work stays empty until someone takes it. |

### Fortune: what can change

The roll changes only through what players do. Each change is shared in co-op like any other change to a person.

| If | Then |
| --- | --- |
| Tobin is exposed (“Salt for the Bowls”) | Tobin’s hut goes dark and his stall stands empty. After five days Bette takes the stall in the afternoons, and Hobb’s house eats later. |
| The Cold Pans are spoken for (road ledger) | Garrow Pike and Lem come back inside. The Pike house is lit again, and they dig the pans. Jessa eats supper there and no longer leaves a sack by the west wall. |
| The Cold Pans are broken | The Pike house stays dark for good. Jessa does not sing at the fire for a season. |
| Wren dies | Clem leads the night watch of two, and Oswin moves to the night watch. Nobody cuts notches. Maud stops walking the wall for a season. |
| A roll person dies | Their home goes dark (if they lived alone) or one fewer goes in at night. Their trade count drops, and the town’s bark library hears of it (“That’s three this Ashfall.”). |
| A child is born (WBirths) | The child joins a house with children, chosen from the seed (Hobb’s, Garth’s, or the inn). A bundle is carried for three days, then the child plays near home. At most four born children (the game’s limit). |
| A cast-out or settler is taken in | They live in the newcomers’ house and dig the pans. When it is full (four), the next one gets the Pike house unless the Pikes have come home. |
| The town is Unsafe | The stalls shut at 15:00, the diggers work only near the south gate, and the children stay inside the wall. |

### Notes for builders

- **Each person’s day comes from the seed, the town and the clock.** Add a small offset per person per day (up to 20 minutes either way, from the seed), so nobody moves in step. Co-op shares only what players change.
- **Keys, not words.** Places use the keys above; people use their key in `places.gd` (named) or a roll key such as `cinderwick.hobb`.
- **The game’s plan maps to the day book.** The inn is the cook-house, the smithy is Hugh’s, stall 1 is Tobin’s, stall 2 is the weigh stall, the tower is the watch-house. The rebuild adds the store, the boiling house and chimney, the racks, the gate-house, the pans and both graves.
- **Named people leave their fixed spot.** Today Maud, Tobin and Wren stand at fixed offsets. Their talk menu follows them; the journal shows where they are now and where they go next.
- **Indoors is unseen.** Sleeping and most of Joss’s cooking happen indoors with no body; a lit window and chimney smoke stand for them.
- **A secret is never shown in play.** Maud’s jar, the empty grave and Jessa’s reason are writers’ notes. What a player can see is the act (Maud at the west grave, Jessa leaving a sack), never the reason.
