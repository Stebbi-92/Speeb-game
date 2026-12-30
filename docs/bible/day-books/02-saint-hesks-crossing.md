# Saint Hesk’s Crossing

About 700 people live in the Crossing, too many to write one by one. So the city has three layers: 14 named people (with 14 more proposed below), 80 more written people quarter by quarter, 27 written roll folk who are the faces of its squares, and a drawn roll that fills every terrace house from tables, the same way on every machine. By day 120 to 180 are in view across the city, by evening about 60, and after the gates shut only the Wall, the inn and the pit are busy.

**At a glance.** The last city: a market at the meeting of the old roads, walled in stone. A citadel with a square tower over two ring streets of terraced houses, two and three storeys, the lane under the city wall, seven squares, a toll bridge and a chapel spire. The richest cloth in the waste: dyed coats, brass buttons, Guild indigo and gold; the Wall in grey with red crests. Polite and quick, a price in every sentence. The gates shut at dusk.

## Quarters and squares

The game lays the city out in `world/city.gd`. The day book gives each part a people.

| Key | Place | In game | Who lives or works there |
| --- | --- | --- | --- |
| `citadel` | The citadel | Yes | The Guild house (Marro), the Reeve’s house, the citadel ovens, Captain Varro’s rooms |
| `ring1_in` | First ring, inner side | Yes (terraces) | **The Guild row:** clerks, factors’ households, the Guild’s servants |
| `ring1_out` | First ring, outer side | Yes (terraces) | **The shop row:** stall-keepers and shopkeepers, shops on the ground floor |
| `ring2_in` | Second ring, inner side | Yes (terraces) | **The craft row:** gunwrights near the Row, coopers, tailors, bakers, the butcher |
| `ring2_out` | Second ring, outer side | Yes (terraces) | **The carters’ row:** porters, carters, caravan hands, washers |
| `lane` | The lane under the wall | Yes (terraces) | **The wall lane:** the poorest. Pit-hands, day labourers, beggars, the newly let in |
| `market` | The Market | Yes (square) | Odile’s market, every day but the Seventh. The hawkers. |
| `smiths` | The Gunwrights’ Yard (the Row) | Yes (square) | Iska and the gunwrights; the butts where guns are proved |
| `pit` | The Pit | Yes (square) | Sule’s bouts from 15:00 to midnight |
| `inn` | The Inn Yard and the Lamplit Inn | Yes (square) | Margery’s. The city’s evening. |
| `archive` | The Order’s Archive | Yes (square) | Brother Pell |
| `barracks` | The Barracks | Yes (square) | The Wall’s soldiers, the Road Wardens’ stable |
| `chapel` | Saint Hesk’s Chapel | Yes (square) | Brother Tull. The candle. |
| `gates` | The city gates | Yes | Shut at dusk. The cast-out wait outside. |
| `bridge` | The toll bridge and toll house | Yes (0.52) | Corrigan, on the north road where it crosses the river outside the wall. |
| `sluice` | The Sluice, the river pool and the river steps | Yes (0.52) | The Guild's clerk at the cistern stair; Old Mag and the washers on the steps of the pool. |
| `house` | The Pilgrims' House, on its yard between the rings | Yes (0.52) | The fellowship's, once Marro sells it to them. |
| `yard` | The caravan yard | New | Orla’s wagons; Orla lives above it |
| `butcher` | Dagny’s shop | New (her board and rack stand by the pit, 0.52) | Over the butcher’s, on the craft row; the trophy wall |

## Named people

The fourteen of the approved tab keep their hours. Filled in by the hour:

| Name | Home | Wake | Morning | Midday | Afternoon | Evening | Sleep |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Marro, Factor | The Guild house | 6:00 | Ledgers in the Guild house | Dines at the Lamplit Inn | **Walks the market, buying** (14:00 to 17:00) | The Guild house, a lamp late | 0:00 |
| Orla, Caravan Mistress | Above the caravan yard | 4:00 | Loads at first light when a caravan leaves; else the yard | The yard | On the road, or the yard | The inn, laughing loudest | 23:00 |
| Odile, Reeve of the Market | The Reeve’s house | 5:30 | **Opens the market at 7:00** | Walks the stalls, weighing | Settles quarrels | The chapel | 22:00 |
| Iska, Gunwright | The Row | 6:00 | Forge and bench | Eats at the bench | Proves guns at the butts | The inn | 22:00 |
| Brother Pell, Archive | The archive | 6:00 | Copies ledgers | Eats in the archive | Reads to anyone who asks | The archive, lamp late | 0:00 |
| Captain Varro | The citadel | 5:00 | Inspects the gate | The barracks | Rides out with the Road Wardens on Ash-day and Iron-day | **Walks the wall at dusk** | 22:00 |
| Sule, Master of the Pit | Behind the pit | 11:00 | Sleeps | Trains fighters | Pit bouts from 15:00 | Pit bouts until midnight | 1:00 |
| Margery, Lamplit Inn | The inn | 4:00 | Cooks | Serves | Cleans | **Serves until the last drinker**; lights the inn lamp at dusk, never before | 1:00 |
| Dagny (bible only) | Over the butcher’s | 5:00 | Butchers | Sells meat | Posts bounties, buys trophies | The pit, cheering | 0:00 |
| Corrigan, Toll-keeper | The toll house | 5:00 | Takes the toll from first light | Takes the toll | Takes the toll | Locks the bridge gate at dusk | 22:00 |
| Hedda Vane, Guild clerk | The Guild row | 6:00 | The Guild house | Market, checking weights | The Guild house | Home, sewing | 22:00 |
| Brother Tull, Chaplain | The chapel | 5:00 | Keeps the chapel | Feeds the cast-out at the gate | The chapel | **Evening office, spoken** | 22:00 |
| Wynn and Ada | The wall lane | 6:00 | Run messages | Eat where they can | Run messages | Play in the second ring street until dark | 20:00 |
| Old Mag, Washerwoman | The river steps | 5:00 | Washes at the river | Strings lines across the lower town | Takes in washing | The inn’s back step | 21:00 |

## Written roll folk

The faces a pilgrim sees every day. The eight hawkers are the ones whose cries are already in the game (`WCity.CALLS`).

| Name | Age | Trade | Home | Work | Evening | Tell |
| --- | --- | --- | --- | --- | --- | --- |
| Benna | 50 | Hawker: “Hot broth!” | Shop row | A pot on a brazier in the market, 7:00 to dusk | Home | Ladles with her left hand, takes coin with her right |
| Ruddock | 44 | Hawker: salt fish | Shop row | The market | The inn yard | Smells of the sea, though he has never seen it |
| Saffi | 31 | Hawker: lamp oil | Shop row | The market; buys from the Well’s carts on Oil-day | Home | Shakes each jar to show it is full |
| Garnet | 27 | Hawker: shells | Craft row | The market, near the Row | The pit | Sorts shells while she calls |
| Pomfrey | 38 | Hawker: bread from the citadel ovens | The citadel ovens | Ovens from 3:00; the market from 7:00 until sold out (about 14:00) | Home | A tray on his head, never a hand on it |
| Neddie | 62 | Hawker: needles and thread | Shop row | Walks the ring streets with a tray | The inn’s back step with Old Mag | A pin in her collar for everyone she passes |
| Tuck | 15 | Hawker: roast tubers | The wall lane | A brazier at the market’s edge | The second ring street | Juggles a tuber when trade is slow |
| Wise Ursel | 70 | Hawker: news from the roads | The wall lane | The market steps, a coin a telling | The inn, still telling | Makes up what she does not know, and says so |
| Bryony | 40 | Cook at the Lamplit Inn | The inn | The kitchen from 4:00 | The kitchen | Flour to the elbow |
| Kitto | 14 | Pot-boy | The inn | Carries, scrubs, fetches | The inn yard | Runs everywhere |
| Ferris | 13 | Pot-boy | The inn | Carries, scrubs, fetches | The inn yard | Never runs, gets there first |
| Lisette | 26 | Serves at the inn | The inn | Serves from 11:00 | Serves until the last drinker | Remembers every order |
| Dunmore | 55 | Ostler | Over the inn stable | The stable and the caravans’ beasts | The stable | Talks to the cats in their own grunts |
| Sergeant Tolman | 48 | The Wall, day sergeant | The barracks | The gates from first light | Home to the Guild row | Counts the soldiers at the gate aloud |
| Sergeant Maddox | 41 | The Wall, night sergeant | The barracks | The wall from dusk | (asleep 7:00 to 14:00) | A lamp on his pike |
| Red Anneka | 29 | Pit-fighter | The wall lane | Trains behind the pit, fights from 15:00 | The pit | A red rag on her fist |
| Big Tolly | 33 | Pit-fighter | The wall lane | Trains, fights | The pit, then the inn | Loses on purpose when Sule says |
| Osgar | 30 | Gunwright, Iska’s journeyman | Craft row | The Row | The inn | Listens to every shot from the butts |
| Wilf | 24 | Gunwright | Craft row | The Row | The pit | Grease behind his ear |
| Amberley | 45 | Guild clerk | Guild row | The Guild house | Home | Inked fingers, all ten |
| Doss | 22 | Guild clerk | Guild row | The market with Hedda, weighing | The inn | Carries the Guild’s scales |
| Big Jansa | 46 | Head of the porters | Carters’ row | The gates and the yard, hiring porters at first light | The inn yard | Sizes up every back that walks in |
| Bertil Crane | 52 | Caravan master (road ledger, Orla’s Long Line) | Carters’ row | With Orla’s wagons; away for days | The inn | Knows what was in the eleventh wagon |
| Ninefingers | 60 | Beggar | The wall lane | The market steps | The inn’s back door | Holds up nine fingers, never ten |
| Aggie | 55 | Beggar | The wall lane | The chapel step | The chapel | Thanks you in a cleric’s words |
| Penny | 12 | Beggar | The wall lane | The gate road | **Indoors at dark** (Brother Tull sees to it) | A copper on a string round her neck, never spent |
| Lantry | 34 | Beggar, once a carter | The wall lane | The caravan yard gate | The inn yard | Asks every carter for work, and means it |

## Lives

**Marro, Orla, Odile, Iska, Brother Pell, Captain Varro, Sule, Margery and Dagny** have their lives in the Lives tab or the main tab. What the day book adds: Marro’s afternoon walk is where he picks up the go-between’s packets. Orla laughs loudest at the inn on the nights she is thinking about the eleven wagons. Odile goes to the chapel to hear Brother Tull say her namesake’s name without wincing. Varro walks the wall at dusk because his men see him do it.

**Corrigan, 58, toll-keeper.** A soldier of the Wall until a raider’s axe took the use of one knee. Varro gave him the bridge. Writes every name in the toll book, and the toll book is now the best record of who walks the old roads; Brother Pell copies it each season. **Hides** a second column: every cast-out turned away at the gate, by name when he can get it. **Hates** the Hesk, when nobody pays.

**Hedda Vane, 34, Guild clerk.** A clerk’s daughter on the Guild row. Twice a week Marro gives her a sealed packet to hand to Aggie on the chapel step, and once a month Aggie hands one back. Hedda thinks it is charity. **Wants** to be trusted with the ledgers. **Ties:** Marro; Amberley, who trained her; Aggie.

**Brother Tull, 47, chaplain.** No cleric of the Order: he fought in Sule’s pit for nine years, lost to a man he then buried, and put on a robe from the archive the next morning. Brother Pell found him the old offices. He speaks them because he cannot sing. **Wants** the gates opened to the cast-out at night. **Ties:** Sule, who still calls him by his pit name; Aggie; Penny.

**Wynn, 11, and Ada, 9, porters’ children.** Their father carries in Big Jansa’s crew; their mother washes with Old Mag. They run messages for anyone with a coin, and for Orla for nothing. They know every short cut, including two through the archive’s cellar that Brother Pell has not found. **Ties:** Tuck, their hero.

**Old Mag, 71, washerwoman.** Has washed the city’s linen at the river steps for fifty years. Hears everything said over a wall and repeats none of it, except to Neddie on the inn’s back step. Knows more about the Guild than the Guild. **Ties:** Neddie; Wynn and Ada’s mother.

**Benna, 50, the broth hawker.** A Wall soldier’s widow. Sells broth cheap to the Wall and dear to everyone else, and the Wall knows it. **Ties:** Sergeant Tolman, who served with her husband.

**Ruddock, 44, the salt fish hawker.** Salts river fish in Cinderwick salt. Smells of the sea he has never seen, and **wants** to see it before he dies. **Ties:** Ronja Greywake, whom he pesters for a crossing every time she is in.

**Saffi, 31, the lamp-oil hawker.** Juna of the Lantern Well’s younger sister. Shakes each jar to show it is full because the Guild’s oil never is. **Ties:** Juna.

**Garnet, 27, the shells hawker.** Iska’s niece, who would not work the Row and sells its spent shells sorted and dry instead. **Ties:** Iska; Wilf, who brings her the Row’s spoils.

**Pomfrey, 38, the bread hawker.** Bakes in the citadel ovens for the Guild and sells what is left. The tray on his head has never fallen; he says it once did, in a dream. **Ties:** Margery, who buys his first loaves.

**Neddie, 62, needles and thread.** Mends the Wall’s coats for nothing and everyone else’s for coin. Puts a pin in the collar of everyone she passes, for luck. **Ties:** Old Mag.

**Tuck, 15, roast tubers.** A wall-lane orphan. Wynn and Ada’s hero. Juggles when trade is slow and has started to draw a crowd. **Wants** Sule to let him fight. Sule will not.

**Wise Ursel, 70, news from the roads.** Rode as Orla’s scout for thirty years. Sells news a coin a telling, and makes up what she does not know, and says so. **Ties:** Orla; Bertil Crane.

**Bryony, 40, cook at the Lamplit Inn.** Was Joss’s under-cook, and took the kitchen when Joss left. Has never asked what the quarrel was. **Ties:** Margery; Joss of Cinderwick.

**Kitto, 14, and Ferris, 13, pot-boys.** Brothers. Kitto runs everywhere; Ferris never runs and gets there first. Margery took them in off the wall lane the winter their mother died.

**Lisette, 26, serves at the inn.** Remembers every order, and Marro pays her for what she hears with them. **Hides** that she tells Orla the same things, for free.

**Dunmore, 55, ostler.** Keeps the caravans’ cats and beasts. Talks to the cats in their own grunts, and they answer. **Hides: h**e was a Stillwater boy once, and does not say why he left.

**Sergeant Tolman, 48, day sergeant of the Wall.** Guild row born, Wall since sixteen. Counts the soldiers at the gate aloud because Varro once lost one on his watch. **Ties:** Benna; Varro.

**Sergeant Maddox, 41, night sergeant of the Wall.** Keeps the barracks cells at night, where Davey Stook is held. Brings him his supper himself. **Hides** that he thinks the boy should go home. **Ties:** Davey; the Widows of the Gallows Road.

**Red Anneka, 29, pit-fighter.** A cast-out let in on Maud’s word, seven years ago. Fights with a red rag on her fist for Cinderwick’s doors. **Wants** to beat Sule’s best, and to go back to Cinderwick once as somebody.

**Big Tolly, 33, pit-fighter.** Loses on purpose when Sule says, and is paid more for it than for winning. **Hides** that he hates it.

**Osgar, 30, and Wilf, 24, gunwrights.** Osgar is Iska’s journeyman and will have the Row; he listens to every shot from the butts to learn the maker. Wilf keeps grease behind his ear and gives Garnet the spent shells.

**Amberley, 45, and Doss, 22, Guild clerks.** Amberley keeps the oldest ledgers and has inked fingers on both hands from it. Doss carries the Guild’s scales for Hedda and wants her job.

**Big Jansa, 46, head of the porters.** Hires at first light and sizes up every back that walks in. Hired Dace once, and was sorry when the Guild ran him out. **Ties:** Dace of Cinderwick; Wynn and Ada’s father.

**Bertil Crane, 52, caravan master.** In the road ledger (Orla’s Long Line). In town he drinks at the inn with Wise Ursel.

**Ninefingers, 60, beggar.** Lost a finger to the Guild’s old law for a debt, before Marro’s time. Holds up nine fingers, so nobody forgets.

**Aggie, 55, beggar.** Was a novice of the Order as a girl, which is why she thanks you in a cleric’s words. **Hides** that she is the hand the go-between’s packets reach, and where they go from her. **Ties:** Hedda Vane; Brother Tull, who feeds her.

**Penny, 12, beggar.** Her mother left her the copper on the string. Brother Tull sees her indoors at dark, every night.

**Lantry, 34, beggar.** Was a carter until the Ford Lot took his cart at the river. Asks every carter for work, and means it.

## More of the city’s people

Eighty more people of the Crossing, quarter by quarter, each with a home, a trade, a haunt and a life. With the 14 named and the 27 above, the city now has 121 written people; the drawn roll fills the rest. Fourteen of them, marked ★, are proposed for a talk menu and a small tale of their own (the table at the end of this section).

### The citadel

| Name | Age | Trade | Home and work | Haunt | Life |
| --- | --- | --- | --- | --- | --- |
| ★ Lady Ottoline Hesk | 81 | The last of the old Hesks | The Guild house, an upper room | Her window over the market | Marro’s great-aunt. Sits at the window all day and names every trader below. Knows the saint was named for her family by mistake and finds it funny. **Hides** the family’s first ledger, which shows what the Hesks traded before salt. |
| Casimir | 58 | Steward of the Guild house | The Guild house | The Guild house kitchen | Has served Marro since Marro was a boy. Knows every visitor and forgets them aloud on purpose. |
| Rosalind | 44 | Housekeeper to Marro | The Guild house | The chapel at dusk | Keeps Marro’s rooms and his silences. Prays for him because nobody else does. |
| Honora | 39 | The Reeve’s weigher | The Reeve’s house; the market | The inn | Odile’s right hand at the market. Carries the city’s true weights in a locked box. **Wants** Odile’s place, fairly. |
| Gregor | 60 | Master of the citadel ovens | The ovens | The inn yard | Pomfrey’s master. Has baked the Guild’s bread for forty years and the cast-out’s for ten, without telling the Guild. |
| Matilda | 51 | Cook of the citadel | The citadel kitchen | The chapel | Cooks for Varro’s officers. Brother Tull’s noon bread for the cast-out comes out of her pantry. |
| Lucan | 24 | The Captain’s aide | The citadel | The wall walk with Varro | Varro’s nephew, sworn to the Wall at sixteen. Carries the Captain’s orders and wants a red crest of his own. |
| Edmund | 66 | Keeper of the armoury | The citadel armoury | The Row | Keeps every gun the Wall owns, oiled and counted. Old Hal made a third of them; Edmund can tell which by touch. |

### The Guild row

| Name | Age | Trade | Home and work | Haunt | Life |
| --- | --- | --- | --- | --- | --- |
| ★ Aldric Saltash | 55 | Senior factor | Guild row; the Guild house | The inn, a corner table | Marro’s rival inside the Guild, who would hold the Crossing if Marro fell. Polite to everyone, warm to no one. **Hides** that he has begun to watch Hedda Vane’s packets. |
| Beatrix Saltash | 50 | Keeps the Guild’s loans to little towns | Guild row | The chapel | Aldric’s wife. Lent Cinderwick its new gate leaves and Gallowmere nothing. Kinder than her ledger. |
| Fabian Saltash | 22 | Factor’s son | Guild row | The pit, betting | Idle, charming, in debt to Crispin the bookmaker. His mother pays it and his father does not know. |
| ★ Theodora | 47 | The Guild’s assayer | Guild row; the assay room | Home | Tests every sack of salt and jar of oil for the Guild. Says Ludo of Cinderwick grades salt better by tongue than she does with acid. **Wants** to meet him. |
| ★ Norbert | 49 | The Guild’s debt-collector | Guild row | The gate, watching who comes in | The man the cast-out fear. Carries a book of every debt owed the Guild. Dace of Cinderwick is on page nine. **Hides** that he once let a debt go, and has paid it himself every season since. |
| Winifred | 36 | Guild scribe | Guild row | The archive, reading | Copies the Guild’s letters in a perfect hand. Trades gossip with Brother Pell for old books. |
| Leopold | 77 | Old factor, retired | Guild row | The inn, by the fire | Ran the salt trade before Marro. Tells everyone what salt fetched in his day, and is usually right. |
| Clementine | 33 | The Guild’s rider to the far reaches | Guild row, when home | The caravan yard | Rides to Saltreach twice a season with the Guild’s letters. Brannoch shouts at her; she shouts back. **Ties:** Brannoch; Marro, who owes him. |
| Sylvester | 62 | Keeper of contracts | Guild row; the Guild house | The archive | Writes every promise the Guild makes, and reads them back. “A price is a promise” is his phrase, and he has heard Marro use it. |
| Imogen | 30 | Guild clerk | Guild row | The inn with Hedda | Hedda’s friend from childhood. Noticed the packets before Hedda did. Has said nothing yet. |

### The shop row

| Name | Age | Trade | Home and work | Haunt | Life |
| --- | --- | --- | --- | --- | --- |
| Barnaby | 52 | Cloth merchant | Shop row, the indigo shop | The inn | Sells the Guild its indigo sashes. Buys dye from far caravans on Cloth-day and charges for the journey. |
| Flora | 29 | Dyer | Behind Barnaby’s shop | The river steps | Barnaby’s daughter. Blue to the wrist, all year. **Wants** to dye something red, for Cinderwick, and be paid for it. |
| ★ Esme | 45 | Apothecary | Shop row | The chapel | Sells salves and draughts. Sister Agna’s rival, though Agna does not know it. **Wants** Agna’s recipe for the green salve, and has bribed two carters for it. |
| ★ Percival | 58 | Pawnbroker | Shop row, behind a grille | Home | Holds what the city cannot pay for: rings, guns, a beacon plaque. **Hides** a box of Order relics pledged by a man who never came back. Marro has asked to see it. |
| Octavia | 41 | Candle-maker | Shop row | The chapel | Makes the chapel’s candles, and the one candle a pilgrim lights there. Gives Brother Tull every tenth candle. |
| Tabitha | 37 | Salt and spice shop | Shop row | The market | Sells Cinderwick salt by the spoon at four times the Guild price. Tobin’s best buyer, and he does not know her name. |
| Viola | 34 | Hatter | Shop row | The inn yard | Makes the Guild’s hats. Has never sold one to anyone from Gallowmere, and wonders why they never ask. |
| Wallace | 48 | Lamp-maker | Shop row | The inn | Makes the city’s street lamps and mends them. Keeps one Order lamp in his window that has never been lit. |
| Cornelius | 63 | Maker of scales and weights | Shop row | The Reeve’s house | Every true weight in the city was cast in his shop. Honora checks them; he checks her. |
| Desmond | 40 | Bookbinder | Shop row | The archive | Binds the archive’s ledgers and Corrigan’s toll books. Reads all of them before he binds them. |
| Lavinia | 26 | Glove-maker | Shop row | The pit | Makes the pit-fighters’ wraps and the gunwrights’ gloves. Sweet on Osgar, who listens only to guns. |
| Tobias | 44 | Shopkeeper, the dry goods shop | Shop row | The inn yard | Sells rope, nails and lamp wicks. Buys Aurel’s rope from the Well and calls it his own make. |

### The craft row

| Name | Age | Trade | Home and work | Haunt | Life |
| --- | --- | --- | --- | --- | --- |
| Hector | 50 | Cooper | Craft row | The inn | Makes the caravans’ water casks. Swears Anton of the Well makes better barrels and will not say it to his face. |
| Kaspar | 46 | Tailor | Craft row | The chapel | Cuts the Guild’s coats and the Wall’s greys. Keeps a coat he made for a man who died before he could collect it, in case. |
| Magnus | 35 | Smith’s hand at the Row | Craft row; the Row | The pit | Strikes for Iska. Strong, slow, kind. Lost a brother in Sule’s pit and still goes every night. |
| ★ Nerys | 38 | Gunwright, stocks and furniture | Craft row; the Row | The butts | Carves every stock on the Row. Iska’s equal at the bench, and nobody says so. **Wants** her own mark on a gun. **Hides** that she once fitted a stock to a gun with the Ninth’s mark on its barrel. |
| Oswald | 57 | Cobbler | Craft row | The inn | Mends the porters’ boots for half price. Says you can tell a town by its soles. |
| Philippa | 42 | Baker | Craft row | Home | Bakes for the lower town while Gregor bakes for the citadel. The two have argued about bread for twenty years. |
| Rufus | 31 | Dagny’s butcher’s man | Over the butcher’s | The pit | Cuts what Dagny brings in, even the things that are not meat. Asks no questions and sleeps badly. |
| Sabina | 40 | Tanner | Craft row, the yard at the end | The river steps | Works the hides by the river. The smell keeps her neighbours polite. |
| Jasper | 47 | Wheelwright | Craft row | The caravan yard | Builds and mends the caravans’ wheels. Orla’s wagons ride on his work. Knows which wheel came back from the eleventh wagon. |
| Ursula | 54 | Chandler | Craft row | The chapel | Sells tallow, rope and lamp oil to the caravans. Octavia’s older sister; they share a cat and nothing else. |
| ★ Vincent | 44 | Locksmith | Craft row | Home, alone | The only locksmith in the waste. Made the Guild’s strongroom lock and the archive’s. **Hides** that he kept a copy of every key. |
| Gaspard | 60 | Armourer for the Wall | Craft row; the barracks | The barracks | Mends the Wall’s blades and breastplates. Served thirty years under three captains and likes Varro best. |

### The carters’ row

| Name | Age | Trade | Home and work | Haunt | Life |
| --- | --- | --- | --- | --- | --- |
| Dickon | 39 | Porter | Carters’ row; the gates | The inn yard | Big Jansa’s best back. Carries for the Guild by day and for himself on the Seventh. |
| Barty | 28 | Porter | Carters’ row | The pit | Dickon’s brother. Wants to fight in the pit and is too gentle for it. |
| Polly | 41 | Sells the porters’ dinners | Carters’ row; the gate road | Home | Dickon’s wife. A pot of stew at the gate at noon, a coin a bowl, and always one free for Penny. |
| Nance | 33 | Washer | Carters’ row; the river steps | The inn’s back step | Washes with Old Mag and Bess, and sings louder than either. |
| Bess | 45 | Washer | Carters’ row; the river steps | Home | Old Mag’s daughter. Will take the steps when Mag stops, and dreads it. |
| Rab | 30 | Caravan hand | Carters’ row; with Orla’s wagons | The inn | Loads Orla’s wagons and drives the third. Writes to a girl at the Well he has never met. |
| Dobbin | 52 | Carter | Carters’ row | The inn yard | Drives the Guild’s short hauls to the Kiln and back. Has never been to the far reaches and boasts about it. |
| ★ Jenks | 44 | Caravan guard, one of Orla’s nine | Carters’ row | The inn | Has guarded Orla’s wagons for eighteen years and lost three of them. Knows the name of every raider band by its colours. **Wants** to stop before the fourth. |
| Morris | 36 | Caravan guard | Carters’ row | The pit | Jenks’s partner on the road, a crack shot with a bad temper. |
| Ottie | 19 | Orla’s youngest driver | Above the caravan yard | The yard | Drives the lead wagon because Orla trusts her eyes. Abram of Cinderwick was her mother’s friend; she thinks he is dead. |
| Tobe | 23 | Wheel-greaser | Carters’ row; the caravan yard | The yard fire | Greases every axle at dawn. Races Konrad of the Well to the Cinderwick road on Salt-day, and loses. |
| Cuddy | 58 | Keeper of the caravan cats | The caravan yard | The stable with Dunmore | Breeds the great cats that pull Orla’s wagons. Thinks Dunmore spoils them. |
| Huw | 47 | Driver | Carters’ row | The inn yard | Drove a cart at the ford the day the Ford Lot took Lantry’s. Still buys Lantry a drink. |

### The wall lane

| Name | Age | Trade | Home and work | Haunt | Life |
| --- | --- | --- | --- | --- | --- |
| Dunny | 50 | Day labourer | The wall lane | The inn yard | Takes whatever work Big Jansa does not want. Has carried every stone of the city wall at least once. |
| Grub | 27 | Pit-hand | Behind the pit | The pit | Sweeps the pit sand between bouts. Has seen every fight for ten years and remembers each. |
| Josh | 25 | Day labourer, cast-out let in | The wall lane | The chapel | Let in on the Kiln’s word last season. Hal spoke for him; Josh does not know why. |
| ★ Clary | 30 | Seamstress, cast-out let in | The wall lane | The chapel | Waited at the gate eleven nights with her daughter Tilly until Mourner’s Rest spoke for her. Sews the Wall’s coats now. **Wants** the gate opened at night for the next ones. **Ties:** Brother Tull; Tilly. |
| Tilly | 8 | Child | The wall lane | Indoors at dark | Clary’s daughter. Remembers the eleven nights at the gate and is not afraid of the dark, which worries her mother. |
| Lally | 34 | Pit-hand | Behind the pit | The pit | Patches the fighters between bouts with Eustace. Red Anneka’s friend. |
| Mags | 39 | Washer | The wall lane; the river steps | Home | Washes for the wall lane, who cannot pay Old Mag. Mag sends her the overflow. |
| Wenda | 52 | Mender | The wall lane | The inn’s back step | Mends what the city throws away and sells it back. Neddie’s rival in pins. |
| Hodge | 61 | Rat-catcher | The wall lane | The inn’s back door | Keeps three dogs and the city’s cellars clear. Knows every cellar, including the two under the archive. |
| Batt | 45 | Night-soil man | The wall lane | Nowhere; he works at night | Walks the city with his cart after the gates shut. Sees who goes where after dark, and is never asked. |
| ★ Noddy | 70 | Old soldier | The wall lane | The chapel step with Aggie | Served the Wall before it was stone. Talks to soldiers who died fifty years ago. **Hides** that some of what he says is true. |
| Gussie | 10 | Child | The wall lane | Indoors at dark | Runs with Wynn and Ada and wants to be faster than Ada. Never is. |
| Tibby | 7 | Child | The wall lane | Indoors at dark | Follows Tuck and catches the tubers he juggles. |

### The Wall, the archive, the chapel, the pit and the inn yard

| Name | Age | Trade | Home and work | Haunt | Life |
| --- | --- | --- | --- | --- | --- |
| Corporal Fitz | 34 | Road Warden | The barracks | The stable | Rides with Varro twice a week. Never leaves a wounded rider; has carried two. |
| Rolf | 27 | Road Warden | The barracks | The inn | Fitz’s second. Asks every pilgrim’s town before their name, as the Wardens do. |
| Elspet | 22 | Road Warden, the lamp-carrier | The barracks | The chapel | Carries the lamp on its pole at the back of the patrol. **Wants** to ride at the front. |
| ★ Delphine | 29 | Copyist at the archive | The archive | The archive, lamp late | Brother Pell’s copyist. Reads Order script better than Pell, which he finds a relief. **Hides** that she found Brother Halloran’s name in a ledger and has not told Pell what it says. |
| Thaddeus | 73 | Sexton of the archive | The archive cellar | The chapel | Has swept the archive since the Order kept it. Knows which shelves were emptied the year the Order fell, and by whom. |
| Mirabel | 12 | Candle-girl at the chapel | The chapel | Indoors at dark | Lights the pilgrims’ candles. Brother Tull took her in off the wall lane. Penny’s friend. |
| ★ Crispin | 40 | Sule’s bookmaker | Behind the pit | The pit | Takes every bet in the city, and knows what every factor owes. Fabian Saltash owes him most. |
| Eustace | 50 | Pit surgeon | Behind the pit | The pit | Trained a season under Tamsin at Saltreach. Sews fighters up between bouts and drinks after. |
| Godwin | 45 | Caller of the pit | Behind the pit | The pit | Calls the bouts in a voice heard across the second ring street. Whispers the rest of the time. |
| ★ Hyacinth | 31 | Singer at the Lamplit Inn | The inn | The inn | Sings in the inn yard every evening but the Seventh. Came in with a caravan from the Far Shores and knows songs nobody here has heard. **Wants** to sing at the Blink. |
| Florian | 38 | Dice player | The wall lane | The inn yard | Plays dice at the inn every night and wins exactly enough. Margery lets him because he pays for his ale. |
| Cosima | 20 | Margery’s niece | The inn | The inn | Learns the inn from Margery and wants to run it. Joss of Cinderwick was her teacher in the kitchen. |

### Ready for tales

The fourteen marked ★ would get a talk menu and a small tale, the same size as the hawkers’ errands. Their hooks:

| Person | Tale hook |
| --- | --- |
| Lady Ottoline Hesk | Find the Hesks’ first ledger before Marro does, and decide who reads it. |
| Aldric Saltash | He asks the pilgrim to follow Hedda’s packet one day. |
| Theodora | Carry Ludo’s salt from Cinderwick for a test of tongue against acid. |
| Norbert | Page nine: settle Dace’s debt, hide it, or tell Norbert where he is. |
| Esme | She asks for Agna’s green salve. Agna answers in one word. |
| Percival | The box of relics: whose they were, and whether Marro gets them. |
| Nerys | Find the man who brought her the gun with the Ninth’s mark. |
| Vincent | A key is missing from his copies. |
| Jenks | Ride the fourth wagon with him, and bring it home. |
| Clary | Speak for the next family waiting at the gate. |
| Noddy | One of his dead soldiers’ stories leads to a real place. |
| Delphine | What Halloran’s ledger entry says, and whether Pell should know. |
| Crispin | Fabian’s debt, and who really pays it. |
| Hyacinth | Bring her a song from the Far Shores, and hear her sing it at the Blink. |

## Voice facts

What a voice is designed from, for everyone here who has lines: the fourteen named, the written roll folk and the eighty more of the city’s people. Trade and home are in the tables above. The Crossing speaks quickly and politely, with a price in every sentence: “For you, friend”, coin and salt (Voices and barks). The citadel and the Guild row speak smoothest; the carters’ row and the wall lane are rougher and louder, with dropped endings. Ages for the named people that the Lives tab leaves open are set here.

**The named people and the written roll**

| Name | Age | Gender | Build and body | How they live | Temper | Sets them apart |
| --- | --- | --- | --- | --- | --- | --- |
| Marro | 56 | Man | Well-fed, soft hands, rings; good teeth | Factor; the Guild house in the citadel, rich and alone | Smooth, careful, afraid of looking a fool | The smoothest voice in the waste: polite, warm on the surface, a price in every line |
| Orla | 55 | Woman | Broad, weathered, strong arms; a road tan, her Kalaja mother in her looks | Caravan Mistress; rooms above the caravan yard | Brisk, warm, grieving under the laugh | A big trader’s laugh, brisk and warm |
| Odile | 50 | Woman | Tall, spare, upright, brass dust on her fingers from the weights | Reeve of the Market; the Reeve’s house on the square | Fair, weary, short with cheats | Crisp, official and tired; weighs each word |
| Iska | 46 | Woman | Compact, powder-burnt hands, deaf in the left ear from the butts | Gunwright; lives over the Row | Exacting, blunt, Kiln-trained | Short and hard like the Kiln, a little loud from deafness |
| Brother Pell | 64 | Man | Thin, stooped, short-sighted; a dry cough from archive dust | Keeper of the Archive; sleeps among the ledgers | Bookish, gentle, pedantic | Soft and precise, a reader’s voice, coughs between sentences |
| Captain Varro | 52 | Man | Tall, hard, grey at the temples; an old sword cut on the forearm | Captain of the Wall; the citadel | Stern, duty-bound, fair | A command voice: deep, clear, never raised |
| Sule | 50 | Man | Heavy, scarred, a broken nose and torn ear from the pit | Master of the Pit; lives behind it, sleeps till noon | Cunning, cold humour | Rough and amused, a showman’s rasp |
| Margery | 60 | Woman | Stout, red-cheeked, strong from the kitchen | Keeper of the Lamplit Inn; lives at the inn | Hospitable, proud, a little bossy | Rich and hearty, an innkeeper’s welcome |
| Dagny | 38 | Woman | Big-boned, butcher’s forearms, blood under the nails | Bonecutter; over the butcher’s | Cheerful, gruesome, practical | Jolly and loud, laughs at the grim parts |
| Corrigan | 58 | Man | Ex-soldier, a stiff knee from a raider’s axe; walks with a stick | Toll-keeper; the toll house on the bridge | Dutiful, bitter, secretly kind | Gruff and clipped, an old soldier’s bark |
| Hedda Vane | 34 | Woman | Neat, slim, needle-pricked fingers | Guild clerk; a clerk’s house on the Guild row | Diligent, trusting, ambitious | Prim and quick, a clerk’s careful politeness |
| Brother Tull | 47 | Man | Huge, scarred, knuckles broken in the pit | Chaplain; the chapel | Penitent, earnest, plain-spoken | A big rough voice saying holy words plainly; cannot sing |
| Wynn | 11 | Boy | Skinny, fast, scabbed knees | Porters’ son, the lower town; poor but fed | Cheeky, quick | Fast city patter, a boy’s voice |
| Ada | 9 | Girl | Small, quick, sharp | Porters’ daughter, the lower town | Knowing, bossy with her brother | A small, confident girl’s voice |
| Old Mag | 71 | Woman | Bent, hands red raw from the river, strong arms | Washerwoman; the river steps | Shrewd, close-mouthed | An old woman’s low gossiping murmur |
| Benna | 50 | Woman | Plump, steam-flushed, left-handed | Broth hawker; a soldier’s widow on the shop row | Warm to the Wall, sharp to others | A cracked, cheerful street cry |
| Ruddock | 44 | Man | Stocky, salt-cracked hands, smells of fish | Salt fish hawker; shop row | Wistful, chatty | Gravelly and wistful, talks of the sea |
| Saffi | 31 | Woman | Slim, oil-stained fingertips | Lamp-oil hawker; shop row | Honest, indignant about the Guild | Quick and bright, a seller’s honesty |
| Garnet | 27 | Woman | Small, deft hands, a powder smudge | Shells hawker; craft row | Independent, a bit prickly | Sharp and quick, mid-pitched |
| Pomfrey | 38 | Man | Upright, strong neck from the tray, flour-dusted | Bread hawker; sleeps by the citadel ovens | Dreamy, proud | A sing-song baker’s call, soft-spoken off it |
| Neddie | 62 | Woman | Small, round, pins in her collar | Needles and thread hawker; shop row | Fond, superstitious | A twittery old voice, all luck and blessings |
| Tuck | 15 | Boy | Lean, tough, a street orphan | Roast tuber hawker; the wall lane | Bold, showy, wants to fight | A cocky boy’s voice, breaking |
| Wise Ursel | 70 | Woman | Wiry, sun-dried, a scout’s narrow eyes | News-seller; the wall lane | Wry, a storyteller | A storyteller’s old voice, dramatic pauses |
| Bryony | 40 | Woman | Solid, flour to the elbow | Cook at the Lamplit Inn | Steady, incurious | Plain and practical, a kitchen voice |
| Kitto | 14 | Boy | Skinny, always running | Pot-boy; the inn | Eager, breathless | Breathless and quick |
| Ferris | 13 | Boy | Small, calm | Pot-boy; the inn | Calm, dry, knowing | Slow and dry for a boy |
| Lisette | 26 | Woman | Pretty, quick on her feet | Serves at the inn | Clever, two-faced, charming | Sweet and attentive, a server’s patter |
| Dunmore | 55 | Man | Lean, cat-scratched arms | Ostler; over the inn stable | Odd, gentle, secretive | A low grunting murmur; Steppe quiet under city words |
| Sergeant Tolman | 48 | Man | Thick-set, loud | Day sergeant of the Wall; a Guild row home | Strict, conscientious | A drill voice, counting aloud |
| Sergeant Maddox | 41 | Man | Rangy, night-pale | Night sergeant; the barracks | Quietly merciful | A low, tired night voice |
| Red Anneka | 29 | Woman | Muscular, scarred knuckles, a cast-out’s lean years behind her | Pit-fighter; the wall lane | Fierce, proud, homesick | Hard and fierce, Cinderwick’s dry count in it |
| Big Tolly | 33 | Man | Huge, battered face | Pit-fighter; the wall lane | Gentle, ashamed | A big man’s soft, sad voice |
| Osgar | 30 | Man | Lean, burn-flecked hands, partly deaf | Gunwright; craft row | Absorbed, talks only of guns | Distracted and a bit loud |
| Wilf | 24 | Man | Wiry, grease behind his ear | Gunwright; craft row | Easy, flirty | Light and cheeky |
| Amberley | 45 | Woman | Thin, ink to the wrists | Guild clerk; Guild row | Exact, dry | Thin and exact, a ledger voice |
| Doss | 22 | Man | Tall, thin, carries scales | Guild clerk; Guild row | Ambitious, a toady | Nasal and eager |
| Big Jansa | 46 | Woman | Huge, broad-backed, a porter’s neck | Head of the porters; carters’ row | Hard, fair, sizes people up | A big, flat, booming voice |
| Bertil Crane | 52 | Man | Grizzled, road-worn | Caravan master; carters’ row | Grim, loyal | Weathered and slow |
| Ninefingers | 60 | Man | Gaunt, a missing finger, ragged | Beggar; the wall lane | Bitter, proud | A thin, bitter whine |
| Aggie | 55 | Woman | Frail, a novice’s posture still | Beggar; the wall lane | Gentle, secretive | Soft and churchly, a cleric’s words |
| Penny | 12 | Girl | Thin, hungry, a copper on a string | Beggar; the wall lane | Wary, hopeful | A small, careful girl’s voice |
| Lantry | 34 | Man | Strong but thin from hunger | Beggar, once a carter; the wall lane | Earnest, ashamed | A hoarse, earnest voice asking for work |

**The eighty more**

| Name | Age | Gender | Build and body | How they live | Temper | Sets them apart |
| --- | --- | --- | --- | --- | --- | --- |
| ★ Lady Ottoline Hesk | 81 | Woman | Tiny, frail, sharp eyes; never leaves her chair | The Guild house, an upper room; wealthy and idle | Amused, sharp, grand | A frail, crisp, old-money voice that laughs at itself |
| Casimir | 58 | Man | Upright, neat | Steward; the Guild house | Discreet, dry | Polished and deferential |
| Rosalind | 44 | Woman | Plain, quiet | Housekeeper; the Guild house | Devoted, prayerful | Soft and low |
| Honora | 39 | Woman | Sturdy, carries a locked box | The Reeve’s weigher | Ambitious, scrupulous | Firm and exact |
| Gregor | 60 | Man | Big, floury, oven-burnt arms | Master of the citadel ovens | Kindly, quietly defiant | Deep and warm, a little wheezy from oven heat |
| Matilda | 51 | Woman | Stout, red hands | Cook of the citadel | Generous, practical | Plain and motherly |
| Lucan | 24 | Man | Fit, soldierly | The Captain’s aide; the citadel | Eager, proud | Young and clipped, copying his uncle |
| Edmund | 66 | Man | Grey, gun-oil on his hands | Keeper of the armoury | Meticulous, fond of guns | Old and precise |
| ★ Aldric Saltash | 55 | Man | Lean, well-dressed | Senior factor; Guild row | Polite, cold, watchful | Cool and silken, politeness with no warmth |
| Beatrix Saltash | 50 | Woman | Comfortable, well-dressed | Keeps the Guild’s loans | Kind, careful | Gentle and genteel |
| Fabian Saltash | 22 | Man | Handsome, soft | Factor’s son; idle | Charming, feckless | A lazy, charming drawl |
| ★ Theodora | 47 | Woman | Spare, acid-stained fingers | The Guild’s assayer | Curious, exacting | Brisk and enthusiastic about tests |
| ★ Norbert | 49 | Man | Heavy, unsmiling | Debt-collector; Guild row | Grim, secretly soft | Flat and heavy, a menacing calm |
| Winifred | 36 | Woman | Slim, neat | Guild scribe | Gossipy, bookish | Light and confiding |
| Leopold | 77 | Man | Old, round, a gouty foot | Retired factor | Nostalgic, opinionated | Old and wheezing, always “in my day” |
| Clementine | 33 | Woman | Wiry, a rider’s legs, sunburnt | The Guild’s rider | Bold, shouts back | Loud and quick, road-hardened |
| Sylvester | 62 | Man | Thin, spectacles | Keeper of contracts | Pedantic, principled | Dry, as if reading aloud |
| Imogen | 30 | Woman | Small, observant | Guild clerk | Watchful, loyal | Quiet and careful |
| Barnaby | 52 | Man | Portly, well-dressed | Cloth merchant | Grasping, jovial | Jovial haggling patter |
| Flora | 29 | Woman | Blue to the wrists from the dye | Dyer; behind her father’s shop | Dreamy, ambitious | Light and hopeful |
| ★ Esme | 45 | Woman | Thin, herb-stained hands | Apothecary | Jealous, scheming, charming | A honeyed seller’s voice with an edge |
| ★ Percival | 58 | Man | Pale, rarely in daylight | Pawnbroker behind a grille | Secretive, careful | Murmuring and wary |
| Octavia | 41 | Woman | Pale, waxy fingers | Candle-maker | Pious, quiet | Soft and devout |
| Tabitha | 37 | Woman | Neat, quick | Salt and spice shop | Canny, cheerful | Quick, smiling patter |
| Viola | 34 | Woman | Stylish | Hatter | Curious, gossipy | Bright and chatty |
| Wallace | 48 | Man | Soot on his hands | Lamp-maker | Thoughtful, reverent of the old lamp | Calm and measured |
| Cornelius | 63 | Man | Thin, careful hands | Maker of scales and weights | Fussy, exact | A fussy, precise old voice |
| Desmond | 40 | Man | Hunched, glue on his fingers | Bookbinder | Nosy, bookish | Low and eager |
| Lavinia | 26 | Woman | Slim, needle hands | Glove-maker | Romantic, wistful | Sweet and sighing |
| Tobias | 44 | Man | Ordinary, a shopkeeper’s apron | Dry goods shop | Sly, boastful | Glib and quick |
| Hector | 50 | Man | Burly, hoop-scarred hands | Cooper | Grudging, honest | Gruff and grudging |
| Kaspar | 46 | Man | Slight, pins in his mouth | Tailor | Sentimental, careful | Mild and fussy |
| Magnus | 35 | Man | Huge, slow | Smith’s hand at the Row | Kind, sad | Slow, deep, gentle |
| ★ Nerys | 38 | Woman | Strong hands, wood shavings in her hair | Gunwright, stocks | Proud, under-praised, guarded | Low and determined, a craftswoman’s quiet |
| Oswald | 57 | Man | Bent from the last, leather hands | Cobbler | Philosophical | Folksy and slow |
| Philippa | 42 | Woman | Floury, strong | Baker for the lower town | Argumentative | Brisk and combative |
| Rufus | 31 | Man | Heavy, tired eyes, sleeps badly | Dagny’s butcher’s man | Quiet, haunted | Dull and flat, avoids details |
| Sabina | 40 | Woman | Strong, stained hands, smells of the tanyard | Tanner | Blunt, unbothered | Blunt and loud |
| Jasper | 47 | Man | Strong, sawdust on him | Wheelwright | Steady, knowing | Steady and plain |
| Ursula | 54 | Woman | Heavy, tallow-greasy | Chandler | Sour, practical | Sour and sharp |
| ★ Vincent | 44 | Man | Slight, nimble fingers, pale | Locksmith; lives alone | Secretive, clever | Quiet and precise, a little sly |
| Gaspard | 60 | Man | Thick arms, a grey soldier | Armourer for the Wall | Loyal, grumbling | Gravelly and grumbling |
| Dickon | 39 | Man | Big, strong back | Porter | Cheerful, hard-working | Loud and hearty, the carters’ row twang |
| Barty | 28 | Man | Big, soft | Porter | Gentle, dreamy | Soft-spoken for his size |
| Polly | 41 | Woman | Round, strong | Sells the porters’ dinners | Generous, loud | A loud, warm street voice |
| Nance | 33 | Woman | Strong-armed, wet sleeves | Washer | Lively, sings | Loud and singing |
| Bess | 45 | Woman | Strong, tired | Washer, Old Mag’s daughter | Anxious, dutiful | Weary and worried |
| Rab | 30 | Man | Lean, road-brown | Caravan hand | Shy, romantic | Shy and mumbling |
| Dobbin | 52 | Man | Stout, red-faced | Carter | Boastful | Loud and blustering |
| ★ Jenks | 44 | Man | Hard, scarred, tired | Caravan guard | Weary, loyal | Gritty and weary, a guard’s low voice |
| Morris | 36 | Man | Wiry, a scowl | Caravan guard | Bad-tempered | Snappish and sharp |
| Ottie | 19 | Woman | Slim, sharp-eyed | Orla’s youngest driver | Keen, confident | Young, clear and confident |
| Tobe | 23 | Man | Grease-black hands | Wheel-greaser | Competitive, cheerful | Quick and cheerful |
| Cuddy | 58 | Woman | Weathered, cat-scratched | Keeper of the caravan cats | Brusque, fond of cats | Brusque and grumbling |
| Huw | 47 | Man | Solid, a guilty look | Driver | Regretful, kind | Soft and regretful |
| Dunny | 50 | Man | Broad, worn out | Day labourer | Stoic | Slow and worn |
| Grub | 27 | Man | Small, sandy | Pit-hand | Obsessive about fights | Eager and nasal |
| Josh | 25 | Man | Thin, cast-out lean | Day labourer, let in | Grateful, puzzled | Hesitant, with a Kiln roughness |
| ★ Clary | 30 | Woman | Thin from the nights at the gate | Seamstress, cast-out let in | Determined, tender | Quiet and determined |
| Tilly | 8 | Girl | Thin, unafraid | Clary’s daughter | Unafraid, solemn | A calm, unsettling child’s voice |
| Lally | 34 | Woman | Strong, blood on her apron | Pit-hand | Cheerful, tough | Cheerful and rough |
| Mags | 39 | Woman | Tired, wet hands | Washer for the wall lane | Patient | Tired and kind |
| Wenda | 52 | Woman | Small, sharp | Mender | Competitive | Sharp and tutting |
| Hodge | 61 | Man | Gnarled, dog-bitten hands | Rat-catcher | Wry, knows secrets | Croaky and sly |
| Batt | 45 | Man | Hunched, smells | Night-soil man | A silent watcher | Low and seldom heard, a mutter |
| ★ Noddy | 70 | Man | Old soldier, a shake in his hands | The wall lane | Wandering, haunted | Rambling and old, talking to the dead |
| Gussie | 10 | Boy | Small, always running | The wall lane | Competitive | An eager, puffing boy |
| Tibby | 7 | Girl | Tiny, quick hands | The wall lane | Delighted, follows Tuck | A tiny giggling voice |
| Corporal Fitz | 34 | Man | A rider’s build, hard | Road Warden | Loyal, steady | Steady and clear |
| Rolf | 27 | Man | A rider, keen | Road Warden | Formal, by the book | Formal and quick |
| Elspet | 22 | Woman | Slim, strong arms from the lamp-pole | Road Warden | Eager, frustrated | Young and keen |
| ★ Delphine | 29 | Woman | Slim, ink-stained, short-sighted | Copyist at the archive | Scholarly, troubled | Soft and careful, a scholar’s voice |
| Thaddeus | 73 | Man | Very old, stooped, dust in his lungs | Sexton of the archive | Knowing, laconic | Whispery and slow |
| Mirabel | 12 | Girl | Small, careful with fire | Candle-girl at the chapel | Gentle | Soft and reverent |
| ★ Crispin | 40 | Man | Sleek, rings | Sule’s bookmaker | Calculating, amiable | Fast, smooth odds-talk |
| Eustace | 50 | Man | Bloodied hands, drinks | Pit surgeon | Gallows humour | Gruff and tipsy |
| Godwin | 45 | Man | Barrel chest | Caller of the pit | A showman, private off it | Booming when calling, a whisper otherwise |
| ★ Hyacinth | 31 | Woman | Graceful, a singer’s lungs | Singer at the inn | Wistful, ambitious | A trained singing voice with a far-shore lilt |
| Florian | 38 | Man | Lean, quick hands | Dice player | Easygoing, lucky | Lazy and amused |
| Cosima | 20 | Woman | Quick, flour on her | Margery’s niece | Ambitious, warm | Bright and eager |

## The drawn roll

Every other house in the terraces gets a household from the tables below, drawn from the seed and the house’s place, so every machine draws the same city.

**Who lives in a house, by row.**

| Row | Household size | Trades drawn from (in order of weight) |
| --- | --- | --- |
| The Guild row | 2 to 4 | Clerk, the Guild’s servant, factor’s kin, cook |
| The shop row | 3 to 5 | Stall-keeper, shopkeeper, baker, child |
| The craft row | 3 to 5 | Gunwright’s hand, cooper, tailor, cobbler, smith’s hand, child |
| The carters’ row | 3 to 6 | Porter, carter, caravan hand, washer, child |
| The wall lane | 1 to 6 | Day labourer, pit-hand, washer, the newly let in, child |

About one house in eight is dark: its people are away with a caravan, gone, or dead. A house of a cast-out let in by a little town’s word is drawn from the wall lane.

**Names.** First names are drawn from this pool, and each household takes a house name, so two drawn Tamases are told apart as Tamas Greaves and Tamas Oakum. Written names are never drawn.

- **First names:** Alba, Bastian, Cecily, Dorin, Elva, Faro, Gwen, Isbet, Jarro, Kesia, Lorcan, Mabry, Nico, Perrin, Quilla, Rosamund, Seren, Tamas, Vida, Yorick, Zillah, Abelard, Bettany, Coby, Della, Emmet, Florin, Gisel, Hamlin, Iolo, Jessamy, Merrow, Oriel, Pask, Roswitha, Swithin, Tamsy, Una, Willet, Ysa, Zander.
- **House names:** Ashcombe, Dunmarch, Fairweather, Greaves, Holloway, Inchley, Juniper, Kettering, Marchbank, Netherby, Oakum, Quarrie, Redfern, Saltash, Thorne, Underhill, Vintner, Waymark.

A drawn person keeps their trade’s pattern from the approved tab. Their work place is the square nearest their trade: stall-keepers to the market, gunwrights’ hands to the Row, porters to the gates and the yard, washers to the river steps. Their haunt is drawn: the inn yard, the pit, the chapel, or home.

## The city by the hour

| Hour | In view | Where they are |
| --- | --- | --- |
| 3:00 | 25 | The Wall at night (14), Pomfrey and the citadel ovens, Margery and Bryony, a few leaving the pit |
| First light | 70 | The gates open; Big Jansa hiring porters; carts in; the market setting up; Corrigan at the bridge |
| 7:00 to 12:00 | 150 to 180 | The market at its fullest (Odile opens at 7:00); the Row ringing; porters on every street; washing on lines across the lower town by 9:00 |
| 12:30 | 140 | The inn yard and the market’s cook-stalls; Brother Tull feeding the cast-out at the gate; Marro at the inn |
| 15:00 | 150 | The pit opens; Marro walks the market; guns proved at the butts |
| Dusk | 110 | The gates shut; stalls taken in; Varro walks the wall; Margery lights the inn lamp; the evening office |
| 20:00 | 60 | The inn yard (about 25), the pit (about 20), the Wall, a few in the chapel |
| 0:00 | 30 | The pit’s last bout, the inn’s last drinkers, the Wall |

## The week, feasts and holy days

| Day | What changes |
| --- | --- |
| Every day but the Seventh | The market, 7:00 to dusk. |
| Ash-day, Iron-day | Varro rides out with the Road Wardens after noon. |
| Oil-day | The Well’s carts in; Saffi restocks. |
| **Cloth-day** | **The great market.** Far goods and caravans in; the market spills into the first ring street; about 40 more in view. |
| The Seventh | No market. Stalls shuttered. The gates shut at noon. The Wall doubled. The pit is closed (Sule’s one rule). |
| **The Hesk** (day 6) | The day the toll began: **the toll is free.** Corrigan sits on the bridge with nothing to do and hates it. |
| Humility | The Guild wears grey. Marro too. |
| Bounty | Margery feeds the cast-out free at the gate. |
| Every feast | Brother Tull preaches, spoken, in the chapel square at noon. |
| **The Blink** | **The Guild settles all debts in the square.** Margery is the coal-keeper and relights the city from the inn’s hearth. |

## Gates and the cast-out

The gates shut at dusk. The quarters do not serve the cast-out until a little town speaks for them. The cast-out wait outside the gate: 2 to 4 on a quiet night, more after a raid or a hard Seventh. Brother Tull feeds them at noon. A cast-out let in by a town’s word gets a house in the wall lane.

## Weather and danger

| When | What the Crossing does |
| --- | --- |
| Rain | The market moves under the shop row’s eaves. Washing taken in across the lower town at once. The pit goes on. |
| Heat | The market thins from 12:00 to 15:00; folk sit in the arcades. |
| Ash storm | Gates shut by day, the market shut, everyone in. The inn full. |
| Salt Frost | Braziers at every corner of the market. The pit is the warmest place in the city. |
| A shot inside the walls | Everyone within 60 m runs indoors. The Wall comes; Sergeant Tolman by day. |
| A raid at the gate | The Wall holds the gate; the hired guns go up. Children and the old go to the citadel. The cast-out outside are let in for the night, the one time they are. |

## Fortune

| If | Then |
| --- | --- |
| Marro is found to deal with the Unlit (“Marro’s Customers”) | The Guild house lamp goes dark late; Hedda Vane walks the market alone. |
| Davey is brought out of the barracks (the Widows) | Brenna Stook’s son leaves the city; Sergeant Maddox says nothing about it, ever. |
| Orla loses a wagon | Bertil Crane drinks alone at the inn for three nights; the market’s far goods are thin that Cloth-day. |
| A caravan is lost | Its drivers’ houses in the carters’ row go dark. |
| Dagny comes into the game (0.52) | Her hours above stand. Her bounty board and trophy rack stand at the pit’s edge; the butcher’s shop itself is built later. |

## The city’s attractions (approved by Stefan, 30 December 2026; in the game from 0.52)

Saint Hesk’s Crossing is where effort on the road turns into things nowhere else has. The ideas came from the doc [City attractions and reasons to visit](https://claude.ai/artifact/3tSPHgVaGPskt7HTTHndGU); Stefan approved all six and the new canon in it.

| Attraction | Where | Who | What it does |
| --- | --- | --- | --- |
| **The Guild Exchange** | Marro’s desk and slate in the citadel | Marro | Each week the Guild wants three goods of the road and has too much of two, drawn from the world and the week, so every pilgrim sees the same slate. Wanted goods fetch half again the usual price, a glut six tenths. Each lot of five the fellowship sells of a wanted good that week takes a twentieth off, down to the usual price, and it comes back next week. Never more than a stall would sell it for. |
| **The pit ladder** | Sule’s pit, from 15:00 | Sule; Godwin calls | Ten rungs, each harder, the purse growing by 6 coin a rung from 15. The fifth rung brings out the Cage-Breaker and the tenth Sule’s Best, named champions from the deep cages. Everyone in the ring when the pit is won is paid. The whole ladder climbed: Sule’s Belt, once. Shut on the Seventh, Sule’s one rule. |
| **Crispin’s book** | Behind the pit | Crispin | Back yourself on your next rung (10 or 25 coin, at better odds the higher the rung), or put 5 coin on the day’s bout at five o’clock: Red Anneka against a challenger. |
| **Dagny’s bounty board** | At the pit’s edge, with her trophy rack | Dagny the Bonecutter | Each week one great one of the home lands she wants dead (40 coin and a rare fitting, once a week, to whoever tells her it fell that week), a pelt order, and she buys great ones’ trophies at their full worth in salt. |
| **The Pilgrims’ House** | Its own yard between the rings, in the west of the lower town between the inn and the pit | Sold by Marro | At standing 8 (a city face), 300 salt buys the fellowship a two-storey house for good. It holds a chest, a bed, an armoury and a trophy hall, and nothing else is built there. Its bed rests as the inn’s does. |
| **Cloth-day, the great market** | The Exchange, Percival’s grille, the pit | Marro, Percival, Sule | The far goods come in: a lot of two of each far material from the lands a pilgrim has walked, at three times its worth, one lot each. Percival’s grille turns over two pledged things never come back for. The pit’s purse is half again. |
| **The Sluice** | From the cistern tower outside the citadel down to the river pool | The Guild’s clerk; Old Mag on the steps | See below. |

**Standing in the city.** The Crossing has the fellowship at one of five steps: Cast out (until the little towns speak for them), Let in, Known (5), A city face (8) and Kin of the Crossing (12). Marro says where one stands. A city face may buy the house; the free bed at the inn comes at Known, as in every town.

### The Sluice

A stone water-race the Order cut to carry the citadel cistern’s overflow down through the lower town. The Guild found it could charge for sliding it.

- **How it looks.** A dressed-stone channel lined in Guild-indigo glaze, with brass rails, running out from a square cistern tower outside the citadel’s north wall, a little east of the north gate street, in three long bends between the terraces, over both ring streets on stone piers, and into a walled pool by the lane under the north wall. Three broad steps go down into the pool, where the washers work. The water runs on through a covered channel under the lane and a culvert in the wall, and outside it is the Crossing’s river, which bends west round the city, passes under Corrigan’s humped toll bridge on the north road, and runs out north-west until the waste takes it.
- **The price.** 2 salt a ride, paid to the clerk at the cistern stair. Free on the Hesk (the sixth day of the year), when nothing at the Crossing is tolled.
- **The ride.** Lean into the bends: each one throws the plank to its outside, and a rail costs a quarter of your speed. The clerk chalks the best time on his slate. Wynn, the porters’ boy, holds it at first. Every ride puts a salt in the day’s pot; beat the best and the clerk pays you the pot.
- **What it gives.** The cold water takes the day off you: dread gone and breath full.
- **When.** By day only. Shut on the Seventh, in an ash storm (the race is grey sludge) and in salt frost (it ices).

**New people.** Crispin (Sule’s bookmaker), Dagny the Bonecutter, Percival the pawnbroker, Corrigan the toll-keeper and Old Mag the washerwoman now stand in the game with a talk menu. Their lives are in the tables above.
