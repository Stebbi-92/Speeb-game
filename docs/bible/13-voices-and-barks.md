# Voices and barks

Dec 22, 2026, grown Dec 24 · How the people of the waste sound, and the lines they say in passing. The 15 shared townsfolk lines in `world/townsfolk.gd` become a bark library tagged by role, hour, weather, season, day, danger, standing and what has happened lately. This tab holds the voice rules, the tags, the picking rules and about 590 lines for anyone in any town. Each town’s own lines, for the town, its named people and its roll folk, are in the Town voices tab (2,688 lines). The road’s lines (bands, hails, rumours, letters) are in the Road lines tab.

## 1. Voice rules

- **The writing rule holds.** A bark is one line, at most two short sentences, under about 70 characters where it can be.
- **People talk about their own lives, not the plot.** The plot leaks out sideways: a bark about a cold supper says more about a lost caravan than a bark about the caravan.
- **Plain words.** Salt, ash, oil, bone, wood. No jargon beyond the bible’s names.
- **Belief, not truth.** A digger does not know what the Mouth is. A bark says what its speaker believes.
- **Never wink.** Humour comes from people, never from the world winking at the player.
- **Spoken aloud.** Lines are spoken in each person’s own voice, designed from their voice entry (Town voices tab, and section 19 for the crowd), and shown as text too. No two people share a voice. Stefan chose spoken voices on Dec 24; until they ship, the game’s wordless murmur stands in.

### Tone by town and faction

| Who | Tone | Habits of speech |
| --- | --- | --- |
| Cinderwick | Dry, counting, practical | Numbers: nights, sacks, graves. “That’s three.” |
| The Lantern Well | Careful, measured | Distances in paces; warnings about flame |
| Saint Hesk’s | Quick, polite, a price in every sentence | “For you, friend.” Coin and salt |
| The Kiln | Gruff, short, praising work | “Good work.” Never “good person” |
| Mourner’s Rest | Calm, odd, present tense for the dead | “My mother likes the rain.” |
| Gallowmere | Flat, formal, ashamed | Short. Never names the Mouth |
| The far reaches | Loud and proud (Saltreach), booming (Ember Hollow), patient (Last Light) | Each boasts of being the edge |
| Frostfolk | Slow, weighty, legal | Hearth before name; old sayings |
| Reach-folk | Few words in sun, many in shade | Water first |
| Steppe Riders | Quiet, sudden | Talk to their cats |
| Children | Blunt, curious | Ask the questions adults won’t |
| The Unlit (hidden in towns) | Soft, kind, tired | “Rest.” “Enough.” |

### Tags

A line carries any of these tags. The picker chooses the line with the most matching tags, by the rules in section 17. In the Town voices tab a bracket can also hold a stage note (laughs, to his mule) or, where two roll folk share lines, which of them speaks.

| Tag group | Values |
| --- | --- |
| Role | digger, watch, trader, smith, healer, child, elder, carter, mourner, clerk, soldier, cook, washer, drinker, salt-boiler, porter, baker, stoker, potter, gravedigger, oil-drawer, herder, fisher, beggar, cast-out, any |
| Hour | dawn, morning, noon, afternoon, dusk, evening, night (day covers morning to afternoon) |
| Weather | clear, rain, snow, ash, heat, fog, storm |
| Season | thaw, high-ember, ashfall, salt-frost |
| Day | the seven week days (Ash-day, Salt-day, Oil-day, Iron-day, Bone-day, Cloth-day, the Seventh), market, feast, festival, blink, wedding, funeral, and each town’s own days |
| Danger | gentle (1), hard (2 to 3), worst (4 to 5) |
| Standing | cast-out, stranger, known, trusted, kin, keeper |
| Lately | beacon-lit, beacon-lost, great-one-fell, raid-held, raid-lost, death, caravan-in, caravan-lost, festival, seventh-soon, pilgrim-wounded, pilgrim-fell, heavy-pack, band-spared, band-broken, and town news named in the Town voices tab |
| Prompt | doing, way, gift (answers for the light prompt, section 12) |
| Place | a town key, or any |

## 2. Greetings by standing

**Cast-out** (no town has spoken for them yet)

- “Keep walking.”
- “No bed for you here. Try the next fire.”
- “Who speaks for you? Nobody? Thought so.”
- (soldier, Hesk’s) “Gate’s shut to the cast-out. Get a town to vouch.”
- (child) “Mum says don’t talk to you.”

**Stranger**

- “You’re new. Mind the well.”
- “Another one from the dust.”
- “Don’t stand in the road. Carts.”
- “Where’d you walk in from?”
- “Welcome, I suppose.”
- (trader) “Buying or looking? Looking costs nothing. For now.”

**Known**

- “You again. Still breathing.”
- “Morning, walker.”
- “Heard you were out past the rim.”
- “You eat yet? You look thin.”
- (watch) “Gate’s yours till dusk.”

**Trusted**

- “There they are. Sit a minute.”
- “I kept you a bowl.”
- “Good to see you in before dark.”
- (child) “Can I carry something?”
- (smith) “Bring that gun here. I can hear it from here.”

**Kin**

- “You’re home.”
- “We were wondering where you’d got to.”
- “My boy asks about you every night.”
- “Your bed’s made. Don’t argue.”
- (elder) “The town’s glad of you. So am I.”

**Keeper**

- “The fire’s yours as much as ours.”
- “They tell your name in the next town now.”
- “Whatever you need. Just ask.”
- “We’d have buried a lot more without you.”
- (child) “I’m going to keep a fire when I’m big.”

## 3. By hour

**Dawn**

- “Made it through. Another one.”
- “Count the wall. Everyone there?”
- “First light. Best time for the pans.”
- “Oven’s hot. Bread soon.”
- “Dew on the salt. It’ll be heavy today.”
- “Who left the gate lamp burning? Waste.”
- (watch) “Long night. I’m for my bed.”
- (child) “Can I go out now? It’s light!”

**Day**

- “Sun’s on the roofs. Work’s waiting.”
- “Hot one. Drink before you’re dry.”
- “Midday. Eat something.”
- “Quiet out there today. Too quiet, maybe.”
- “Trader’s in. Bring something worth selling.”
- “There’s work if you ask the right people.”

**Dusk**

- “Sun’s going. Get in or get gone.”
- “Lamps, someone. Lamps.”
- “Bring the washing in. It’ll be damp by dark.”
- “Walk with me to the graves? No? Fair.”
- “There goes the light. Hate this hour.”
- (watch) “My watch. Go in.”
- (child, called) “I’m coming! I’m coming.”
- (mother) “Inside. Now. I won’t say it twice.”

**Night**

- “What are you doing out? Go in.”
- “Hush. Listen. No. Just the wind.”
- “Keep your lamp low. It draws them.”
- “Can’t sleep either?”
- “Fire’s banked. Nothing to see.”
- (watch) “Something moved past the pans. Probably nothing.”
- (drinker) “One more. Then I’ll go. Then I’ll go.”

## 4. By weather

**Rain**

- “Under the eaves, quick.”
- “Rain’s good for the wells. Bad for the salt.”
- “Smoke’s out. Find a roof first.”
- “My roof leaks. Every roof leaks.”
- (child) “Look, it’s in my boots!”

**Snow and Salt Frost**

- “Feet in by the fire. Toes go first.”
- “Snow on the wall. Bad footing tonight.”
- “Long night coming. Longest of the year.”
- “Bring wood when you come. Everyone brings wood.”

**Ash storm**

- “Cloth over your mouth. Now.”
- “Can’t see the gate from here.”
- “They walk in this. Daylight or not.”
- “Stay in. I mean it.”

**Heat**

- “Water first. Then talk.”
- “Too hot for work. Too hot for anything.”
- “Shade’s full. Find your own.”

**Fog**

- “Can’t see past the well.”
- “Fog like this, you listen instead.”
- “Don’t follow any voice in this.”

## 5. By role

**Digger**

- “Eight sacks today. My back counted every one.”
- “Pan by the east wall’s sinking.”
- “Salt keeps. Nothing else does.”
- “My father dug here. His father too.”
- “Don’t step on the crust. It’s thinner than it looks.”

**Watch and soldier**

- “Eyes on the dark, not on me.”
- “Three last night. Two the night before.”
- “Keep your gun clean. Mine jammed once. Once.”
- “I’ll sleep when it’s light.”
- (Hesk’s Wall) “Papers. Or a name someone knows.”
- (Hesk’s Wall) “The Captain walks the wall at dusk. Look busy.”
- (Road Warden) “Road’s clear to the river. Past it, I won’t say.”

**Trader**

- “Salt’s dear this week.”
- “For you, a good price. Slightly good.”
- “Caravan’s late. Everything’s late.”
- “I don’t buy bones. Try Dagny.”
- “Coin or salt. Either’s fine. Both’s better.”

**Smith**

- “Hear that? That’s a good weld.”
- “Bring it back when it breaks. It will.”
- “Rust in that action. Clean it.”
- “A gun’s a promise. Keep yours.”

**Healer**

- “Sit. Show me where.”
- “Cracked ribs heal. Slowly. Don’t lift.”
- “Your hands shake. Don’t shoot for a day.”
- “Twelve salt for that. I’m not proud.”
- “You’ll live. That’s the good news.”

**Carter and caravan hand**

- “Mule’s lame. So am I.”
- “Road’s bad past the dunes. Worse after dark.”
- “Orla pays on time. That’s rare.”
- “I’ve seen the far towns. You haven’t.”

**Elder**

- “Everyone in? Good.”
- “We need hands more than prayers.”
- “Speak plain. I’m too old for riddles.”

**Mourner**

- “My mother likes the rain. She says so.”
- “Every grave gets a lamp. Every one.”
- “The new ones are restless. They’ll settle.”
- “Sit with someone. It doesn’t matter who.”

**Clerk**

- “Name? Spell it. No, properly.”
- “It’s in the ledger. Everything is.”
- “Ink’s dear. Talk less.”

**Cook**

- “Stew’s on. Don’t ask what’s in it.”
- “Cook your meat. Trust me.”
- “Forty bowls and no thanks. Same as ever.”

**Washer**

- “Mind the lines.”
- “I heard that. I hear everything over a wall.”
- “Whose shirt is this? Someone’s going to be cold.”

**Drinker**

- “Sit, sit. Tell me a story. A short one.”
- “I used to be a carter. Before.”
- “I’m not drunk. I’m keeping the cold out.”

**Child**

- “Are you the one who lights the fires?”
- “Have you seen a form? A real one?”
- “Pim says you’re nice. Are you?”
- “I’m not scared of the dark. I’m just inside.”
- “My cat had kittens. You can’t have one.”
- “Why do you smell like smoke?”
- “Grandad says the beacons were like stars on the hills.”
- “Seen my goat? Brown, bad-tempered.”

## 6. What happened lately

**A beacon lit**

- “Saw your fire from the wall last night.”
- “The hill’s white again. I didn’t think I’d see it.”
- “My mother cried at the light. She’s not a crier.”
- “Quieter out there since it caught.”
- “Which one’s next? Tell me which one’s next.”
- (child) “It’s so bright! Is it always that bright?”

**A beacon lost again**

- “The hill’s dark. Who let it go?”
- “Bootprints, they say. Not claws.”
- “We had it. We had it, and now.”
- “Someone in a town did that. Think on it.”

**A great one fell**

- “They say the Matron’s gone. Is it true?”
- “The marsh is quiet. Never known it quiet.”
- “You brought something back. I can see it on you.”
- “Was it a person once? People say so.”

**A raid held**

- “We held. We actually held.”
- “You were on the wall. I saw you.”
- “Count’s good. Everyone’s here.”
- “Drinks are on whoever’s paying. Not me.”

**A raid lost, or a death in town**

- “Funeral at dusk. Come if you can.”
- “Her lamp’s still in the window. Nobody wants to move it.”
- “We’ll need another digger. And another.”
- “Don’t. Not today.”
- (child) “Where did Tam go? They won’t say.”

**A caravan in**

- “Caravan’s in. Prices’ll drop by noon.”
- “Oranges! Who’s ever seen an orange?”
- “Orla’s in. The inn will be loud tonight.”

**A caravan lost**

- “No caravan. No salt money. No supper.”
- “Orla’s lost another. She’ll name him tonight.”
- “Stall’s empty. You know why.”

**The seventh night coming**

- “Hunger Night tomorrow. Stay in.”
- “Two nights to the seventh. Get your walls up.”
- “Red moon tonight. Feel it?”
- “Bring everything inside. Everything.”

**A festival**

- “Bunting’s up. First time in years.”
- “There’s food enough for once. Eat.”
- “My girl’s being named tonight. Will you come?”
- “They’re running the posts. Want to try?”
- “Lantern for my father. Light it with me?”

**The pilgrim is wounded or fell lately (0.42)**

- “You’re holding your side. Ribs?”
- “Your hands are shaking. See the healer.”
- “You look like you lost a fight with the ground.”
- “They brought you in grey. Sit down.”
- “That gun’s gone rusty. You dropped it in the dark, didn’t you.”
- “Someone’s sitting on your grave out there. Go careful.”

**The pilgrim carries a lot**

- “That’s a lot of salt you’re carrying. Careful at the Crossing.”
- “You’ll break your back with that pack.”
- “Rich today? Buy me a drink.”

**A band spared or broken on the road**

- “You let them go? Huh. Brave or soft.”
- “They say you fed a raider. Fed him!”
- “The road’s quieter since you broke that lot.”
- “Wanted notice came down. That was you?”

## 7. Town lines

**Cinderwick**

- “Salt keeps. That’s all there is to it.”
- “Maud’s at the graves. Leave her be.”
- “Wren’s counting again. You can hear her muttering.”
- “Tobin talks. Don’t believe half.”
- “Pim’s following you. You’ve been chosen.”
- “Clay cat on the sill. Someone in that house died this year.”

**The Lantern Well**

- “Ten paces. No flame.”
- “The well’s down another rope’s length.”
- “Benedek measured my supper once. True.”
- “Sister Agna said a word today. A whole word.”
- “Something turns at the bottom. Old Dov hears it.”

**Saint Hesk’s Crossing**

- “Gate shuts at dusk. Be on the right side of it.”
- “Everything has a price. Even that.”
- “Pit’s on tonight. My money’s on the small one.”
- “The Reeve weighs everything twice.”
- “Iska says your gun pulls left. It does.”
- “Brother Tull preaches. Out loud. Shocking.”
- “Hesk couldn’t read. Now look at the place.”
- “Margery’s lamp is lit. Inn’s open.”
- “Captain’s riding out. Road Wardens with him.”
- “The cast-out at the gate get thicker every night.”

**The Quiet Kiln**

- “Kiln’s never gone out. Not once.”
- “Hal’s hammering behind the curtain again.”
- “Four thousand jars. Ysolde knows every name.”
- “Good work. That’s all Hal ever says. Good work.”
- “Gorm sent word his iron’s better. It isn’t.”

**Mourner’s Rest**

- “Dunstan rang before anyone told him.”
- “Ione says the dead are chatty lately.”
- “There’s always room. Always.”
- “Little Moth talks to that grave. Nobody knows whose.”

**Gallowmere**

- “State your business.”
- “We don’t keep a market. Nobody comes.”
- “Don’t look at the stair.”
- “Children in before dusk. Always.”
- “Lena walks the lake bed with a lamp. Every night.”
- “We’re standing. That’s what we are.”

**Saltreach, Ember Hollow, Last Light**

- “Deeper pans, cleaner salt. Hungrier forms.”
- “Brannoch says we’re the edge of the world. Loudly.”
- “Crater’s warm tonight. Good for sleeping.”
- “Pell’s at the shaft mouth again. Watching.”
- “Lamps don’t go out on their own. Not that many.”
- “The lamp’s never gone out. Aud’s mother saw to it.”
- “Carts come twice a year. If we’re lucky.”

**Hearthholm and Rimefold**

- “Which hearth are you of? None? Sad.”
- “Gunnhild’s fire. Lit in the year of the big snow.”
- “Law at the Thing. Come and hear it.”
- “Brynja’s singing tonight. Bring a cup.”
- “Ice iron bites. Mind your fingers.”
- “A fire with no name is an empty house.”

**The Hanging Town and Shadewell**

- “Share water. Then talk.”
- “Rope bridge sways. Don’t look down.”
- “Mirror’s flashing. Caravan’s three hours out.”
- “Hottest hour. Why are you awake?”
- “Last full cistern in the Reach. Pay for your cup.”

**Stillwater and Hornring**

- “The river knows the way. Ask it.”
- “Your cat likes you. Does it trust you?”
- “Town moves at the turn. Help with the lamps.”
- “Hear the bells? That’s the way home.”
- “Don’t say his name. The barrow’s closed.”

**Lens Camp and Hatch Post**

- “Mind the glass. It’s everywhere.”
- “Teodor says these lenses are too good. He’s jealous.”
- “Dome steel by the pound. Today’s price, tomorrow’s dear.”
- “Dren built it to last a thousand years. We only need till spring.”

## 8. The Unlit among the townsfolk

One or two in every town, chosen per world. Their barks look ordinary and are not. They only say these when the pilgrim is wounded, grieving or alone.

- “You could rest, you know.”
- “Close your eyes a moment. Was that so terrible?”
- “Nobody’s watching. You can stop.”
- “A fire must be fed forever. That’s a long time.”
- “I lost someone too. It gets quieter, if you let it.”
- “You don’t have to light the next one.”
- “Sit by me. I won’t ask you for anything.”
- “He watched them die and did nothing. Think on it.”

## 9. By the land’s danger

The danger tag is the land the town stands in, not the pilgrim’s gear. Gentle towns talk about chores; the worst talk about who is left.

**Gentle (danger 1)**

- “Quiet out on the plains. Quiet enough.”
- “Worst we get is ash in the bread.”
- “You can walk to the next fire by daylight. Easy.”
- “My brother went to the dunes. Came back thinner.”
- (child) “Is it true it’s worse out past the rim?”
- (watch) “One at the wall last night. Just one.”

**Hard (danger 2 to 3)**

- “Nobody walks to the forest alone. Nobody.”
- “Mask on past the trees. The spores get in your chest.”
- “The glare out on the flats takes your eyes. Goggles.”
- “Tar takes your boots, then your feet.”
- “We lost two to the dunes this season. Heat, not teeth.”
- “Every house here has an empty chair.”
- “We keep the gate shut by day now too.”
- (healer) “Burns, bites, bad lungs. Pick one, I’ve seen it.”
- (watch) “They come in fours here. Count to four.”
- (child) “I’m not allowed past the well.”

**Worst (danger 4 to 5)**

- “Don’t unpack. Nobody unpacks here.”
- “The stone burns at noon. Stay on the paths.”
- “The sea takes one a season. It’s owed, they say.”
- “Cold kills more than claws. Keep your fire up.”
- “We don’t name the children till their second Salt Frost.”
- “If you hear your name out there, don’t answer.”
- “The ones who stay here are stubborn or stuck.”
- (watch) “I stopped counting. The count was too long.”
- (elder) “We’re the last fire before nothing. Remember that.”
- (trader) “Everything costs more out here. So does dying.”

## 10. More weather

**Clear**

- “Clear sky. You can see three hills from the wall.”
- “Good drying day. Get the washing out.”
- “No cloud. It’ll be cold tonight.”
- “Clear like this, you can see the fires on the hills.”
- (digger) “Dry crust. Best digging all week.”
- (child) “I can see the next town! Is that it?”

**Storm**

- “Thunder. Get the animals in.”
- “Lightning hit the east wall once. Burned a man.”
- “Keep away from the high places. And the wire.”
- “The storm hides their noise. Watch harder.”
- (watch) “Can’t hear a thing up there. I hate storms.”
- (child) “Count after the flash. That’s how far off it is.”

**Weather by role**

- (digger, rain) “Rain on the pans. A day’s salt gone to brine.”
- (trader, rain) “Cover the cloth! Cover it!”
- (smith, rain) “Wet air. Every blade I own wants to rust.”
- (washer, rain) “Two hours to dry it. Ten seconds to soak it.”
- (cook, snow) “Soup. Only soup. Until the Thaw.”
- (healer, snow) “Show me your toes. All of them.”
- (carter, snow) “No cart’s going out in this. Not mine.”
- (watch, ash) “Double on the wall tonight. I’m on both.”
- (elder, ash) “Everyone in. Lamps lit. Count the doors.”
- (drinker, heat) “Too hot to drink. Almost.”
- (carter, fog) “Fog’s the worst for carts. The mule won’t move.”
- (mourner, fog) “The graves look closer in fog. They aren’t.”

## 11. The calendar: seasons, days, feasts

These follow the Calendar tab. Folk count seasons, never days, and never say a season is short.

**The Thaw**

- “Mud to the knee. Every Thaw, mud to the knee.”
- “The herds are dropping young. Good sign.”
- “Roads are soft. Carts’ll be late all season.”
- (child) “There’s a lamb! Can I name it?”

**High Ember**

- “Long days. Long work. Short tempers.”
- “Ash storm season. Keep a cloth on you.”
- “Water’s low in the well. Don’t waste it.”
- (watch) “The light lasts. That’s the only good of it.”

**Ashfall**

- “Ash like snow. It gets in the bread.”
- “The dead are near this season. Be kind to them.”
- “Short days now. Do the outside work first.”
- (mourner) “Ashfall. My mother visits more.”

**Salt Frost**

- “Frost on the salt every night. Mind your step.”
- “Longest nights of the year. Everyone in early.”
- “The Salt Frost Tam died was colder than this.”
- (digger) “Frozen pans. Pick bounces right off.”

**The week**

- (Ash-day) “Ash-day. New week. Same back.”
- (Salt-day, Cinderwick) “Salt-day. The carts are in. Weigh it twice.”
- (Oil-day, Lantern Well) “Oil-day. Bring a jar. Your own jar.”
- (Iron-day, Kiln or Ember Hollow) “Iron-day. Bring what’s broken.”
- (Bone-day, Mourner’s Rest) “Bone-day. Half the waste is here to see its dead.”
- (Cloth-day, Crossing) “Cloth-day. Hold your purse in front of you.”
- (Cloth-day, elsewhere) “Cloth-day. Everyone with coin’s gone to the Crossing.”
- (seventh, morning) “The Seventh. Finish by noon.”
- (seventh, afternoon) “Stalls are shutting. Get what you need.”
- (seventh, dusk) “Bar the door. Don’t open it for anyone.”
- (seventh, child) “Mum says I sleep in the middle tonight.”
- (seventh, trader) “No market on the Seventh. Come back tomorrow. If.”

**Market days**

- “Market’s in. Every fool with a cart’s here.”
- “Strangers selling. Check the weights.”
- “I saw a hat at the market. Nobody needs a hat.”
- (trader) “Market day. Prices are firm. Mostly.”
- (child) “There’s a man with sweets. Real sweets.”

**The nine feasts**

- (Restraint) “Restraint. Nothing to eat till the first lamp.”
- (Restraint, child) “I’m so hungry. Is it lamp time?”
- (Humility) “Humility. Wear your worst. I am.”
- (Bounty) “Bounty. Food at the gate for anyone who comes.”
- (The Swift Cast) “The Swift Cast. I threw a stone for my brother’s debt.”
- (The Swift Cast) “What you owe me, I’ve thrown away. Don’t thank me.”
- (The Rift) “The Rift. Nobody’s late today. Nice, isn’t it.”
- (Discernment) “Discernment. Ask me anything. I can’t lie till dusk.”
- (Discernment, child) “Do you like me? You have to say. It’s the rule.”
- (Wakefulness) “Wakefulness. My turn to sit up tonight.”
- (The Oath) “The Oath. Two weddings at the fire tonight.”
- (The Oath) “Say your vows again. Mean them this time.”

**The Blink**

- “Last night of the year. The fire goes out at dusk.”
- “One coal in a clay cat. That’s all we keep.”
- “Don’t be scared when it goes dark. It comes back.”
- (after) “It caught. It always catches.”
- (child, Cinderwick) “I made my cat myself. Its ear fell off.”
- (trader, Crossing) “Debts settled in the square tonight. All of them.”
- (Gallowmere) “We don’t keep the Blink. Go somewhere that does.”

**Festival days**

- (Naming Day) “Naming Day. Three new names at the fire.”
- (Naming Day) “Bring something for the table. Seed will do.”
- (the Long Day games) “Are you running the posts? You look slow.”
- (the Long Day games, child) “I raced round the well four times!”
- (Lantern Night) “A lamp in every window for this year’s dead.”
- (Lantern Night) “We needed more lamps this year.”
- (the Hearth Feast) “Door’s open. Sit, eat. No one asks why.”
- (the Hearth Feast) “It isn’t much. It’s all of it, though.”

**Weddings and funerals**

- (wedding) “First wedding in years. Wash your face.”
- (wedding) “They’re dancing. Even the watch is dancing.”
- (wedding, drinker) “To the two of them! And to me.”
- (funeral) “We walk to the graves at dusk. All of us.”
- (funeral) “Bring a lamp. Or carry someone else’s.”
- (funeral, child) “Why is everyone so quiet?”

## 12. Answers for the light prompt

The plan gives townsfolk a light prompt with three choices. Each answer follows the person’s day book block (its act) and the pilgrim’s standing. A cast-out pilgrim gets the short answers marked so.

**“What are you doing?” (by act)**

- (wash) “Washing. Same as every morning.”
- (eat) “Eating. You can watch, if it pleases you.”
- (open shutters) “Letting the day in. Such as it is.”
- (dig) “Digging. Forty sacks by dusk, if my back holds.”
- (rake salt) “Raking it thin so it dries white.”
- (stoke) “Feeding the fire. It’s always hungry.”
- (hammer) “Making a hinge. Doors need hinges.”
- (sweep) “Sweeping. The ash comes back. I sweep again.”
- (carry) “Carrying this. Want to carry it instead?”
- (sell) “Selling. Are you buying?”
- (mend) “Mending. Everything here is mended twice.”
- (cook) “Cooking. Ask what’s in it and you won’t get any.”
- (splice) “Splicing rope. A bad splice drops a man.”
- (skim) “Skimming the vats. No flame near me, please.”
- (throw jars) “Making a jar. Someone will need it.”
- (watch) “Watching. Not you. Out there.”
- (drink) “Drinking. It’s my evening. My business.”
- (pray) “Sitting quiet. That’s all praying is.”
- (talk) “Talking. We were, anyway.”
- (play, child) “Playing stones. I’m winning. Don’t tell her.”
- (errand, child) “Taking this to the smith. It’s important.”
- (graves) “Visiting. They don’t get many visitors.”
- (wander, drinker) “Going home. I think it’s this way.”
- (cast-out) “Working. Move along.”

**“Where can I find {name}?”**

- “{name}? At the {place} this hour.”
- “Try the {place}. {name}’s always there about now.”
- “{name}’s at the {place}. Don’t keep them long.”
- “Gone to the {place}. Back by dusk, maybe.”
- (the person is asleep) “Asleep, if they’ve any sense. Try at first light.”
- (the person is on the road) “Out on the road. Back in a day or two.”
- (the person is dead) “You didn’t hear? We buried them.”
- (night) “At this hour? Indoors. Like you should be.”
- (stranger) “Why do you want them? Fine. The {place}.”
- (trusted) “Come on, I’ll walk you to the {place}.”
- (child) “I know! The {place}! Follow me!”
- (cast-out) “I don’t know anyone. Not for you.”

**Given something**

- (food) “For me? I’ll eat it now, before anyone sees.”
- (food, child) “Can I share it with my sister? She’s small.”
- (drink) “That’s kind. That’s very kind.”
- (drink, drinker) “Now you’re a friend. A real one.”
- (salt) “Salt. You know what that’s worth here.”
- (coin) “Coin? I’ll put it by for the bad days.”
- (bandage) “A bandage. I’ll need it. I always do.”
- (bandage, healer) “Clean cloth. I’ll use every inch of it.”
- (smoke) “Haven’t had one since the caravan. Thank you.”
- (trinket) “What’s it for? Never mind. I like it.”
- (trinket, child) “Is this from out there? Really out there?”
- (wood, snow) “Wood. In this cold. You’re a good one.”
- (a second gift the same day) “Again? You’ll make me owe you.”
- (stranger) “What do you want for it? Nothing? Huh.”
- (kin) “You shouldn’t have. I’m glad you did.”
- (cast-out) “I don’t take from the cast-out. Sorry.”
- (refused, proud) “Keep it. Someone needs it more.”

## 13. Reactions in town

Short cries for the moments the day books already name: a shot inside the walls, a raid at the wall, and how folk treat a pilgrim by standing. These are said once, on the moment, not picked from the idle pool. Children never stay near a fight (the Pim rule).

**A shot inside the walls**

- “Inside! Get inside!”
- “Who’s shooting? Who’s shooting?”
- “Not in the town! Never in the town!”
- “The children. Where are the children?”
- (watch) “Drop it. Now.”
- (watch) “That came from here. Stay where you are.”
- (after, stranger) “You fire in here again, you’re out.”
- (after, trusted) “What was that? Was it one of them?”
- (child, running) “Mum! Mum!”

**A raid at the wall**

- “To the gate! Bring what you’ve got!”
- “Old ones and children to the hall!”
- “They’re at the wall. They’re at the wall!”
- “Lamps! Get the lamps up on the wall!”
- (smith) “Here, take this one. It’s loaded.”
- (healer) “Bring the hurt to me. Not the dead. The hurt.”
- (elder) “Hold the gate. Hold it!”
- (watch, to the pilgrim) “You. Up here. Now.”
- (after, held) “That’s all of them. I think that’s all.”
- (after, lost) “Count. Somebody count.”

**A pilgrim with a gun drawn in town**

- “Put that away. There’s children here.”
- “You expecting trouble? Or bringing it?”
- (trader) “Not pointed at my stall, please.”
- (watch) “Sling it. Nobody draws inside the wall.”
- (trusted) “Something out there? Should I go in?”

**Standing, shown**

- (stepping aside, trusted) “Make room. Let them by.”
- (stepping aside, keeper) “After you. Always after you.”
- (not stepping aside, stranger) “Go round. There’s room.”
- (child following, trusted) “Where are we going? I’m coming too.”
- (child following, called home) “Bye! I have to go in! Bye!”
- (child kept away, stranger) “Mum says I can’t follow strangers.”
- (better price, kin) “For you, the old price. Don’t tell anyone.”
- (worse price, cast-out) “Cast-out price. It’s higher. You know why.”

## 14. More trades

Each of these trades is named in the Day books tab. Each has its own role tag.

**Salt-boiler**

- “Keep back from the pans. They spit.”
- “My hands went white the first year. They stay white.”
- “Brine in, salt out. Smoke in between.”
- “The chimney’s drawing well today. Good salt.”

**Porter**

- “Mind your back! Load coming through!”
- “Two coin a sack. Three up the hill.”
- “I’ve carried half this city on my shoulders.”
- “Nobody looks at a porter. That’s fine by me.”

**Baker**

- “Up since the third hour. Don’t talk to me.”
- “First loaves are out. Smell that.”
- “Ash in the flour again. Call it seasoning.”
- “Yesterday’s bread is half price. Still good.”

**Stoker**

- “The fire doesn’t care if you’re tired.”
- “Coal, coal, coal. I dream in coal.”
- “Stand back from the mouth. It bites.”
- (the Kiln) “Never cold. Not once. We see to that.”

**Potter**

- “Centre the clay or it all goes wrong.”
- “Every jar’s for someone. Most just don’t know yet.”
- “Cracked in the firing. Start again.”
- “Thin walls ring. Hear?”

**Gravedigger and stone-cutter**

- “Deep as a man. Always. Even for the small ones.”
- “The ground’s soft this season. Easy digging. Bad sign.”
- “I cut the names. Spell yours for me sometime.”
- “The dead don’t complain. That’s why I like the work.”
- “We’re ahead this season. Two graves dug spare.”

**Oil-drawer and vat-worker**

- “Ten paces from the vats. I’ll measure if I must.”
- “The winch sings when the rope’s full.”
- “Smell that? That’s good oil. Light for a week.”
- “No pipes. No sparks. No exceptions.”

**Herder**

- “Counted them out, counted them in. One short.”
- “The herd knows weather before I do.”
- “Don’t walk through them. Walk round.”
- “Horn grows back. Most things don’t.”

**Fisher**

- “Cold river, fat fish. Wet feet.”
- “Smoke it today, eat it in the Salt Frost.”
- “The net came up empty. Twice.”
- “Something took my line. Something big.”

**Beggar**

- “A coin, friend? Bread? Anything?”
- “I dug salt once. Back gave out. Then the rest.”
- “Speeb sees you. So does a hungry man.”
- “No shame in asking. Plenty in not giving.”
- (after a gift) “I’ll remember your face.”

**The cast-out at the Crossing’s gate**

- “They won’t let us in. Not till someone speaks for us.”
- “Cold out here. Colder every night.”
- “Brother Tull brings bread at noon. Only him.”
- “I’m from Gallowmere. Nobody speaks for Gallowmere.”
- “If you’re going in, tell them we’re still here.”
- (night) “Stay close to the fire. They come for the edges.”

## 15. Greetings by role and standing

Section 2 greets by standing for anyone. These give each common trade its own greeting at the two ends of the scale and the middle, so the change is heard as standing rises.

| Role | Stranger | Known | Kin or keeper |
| --- | --- | --- | --- |
| Digger | “Off the crust. You’ll go through.” | “Grab a pick if you’re staying.” | “Sit on my sacks. I’ll not charge you.” |
| Watch | “State your name. Then keep moving.” | “Back before dark this time. Good.” | “Sleep easy. I’ve got the wall.” |
| Trader | “Hands where I can see them.” | “The usual? I kept some back.” | “Take it. Pay me when you’re rich.” |
| Smith | “Wait your turn.” | “That barrel’s holding up. Good.” | “Anything you carry, I’ll mend first.” |
| Healer | “Bleeding? No? Then wait.” | “Let me look at you. Turn round.” | “You’re the one I worry about.” |
| Carter | “No riders. Mule’s rule.” | “Road’s yours if you want a lift.” | “Mule likes you. She likes nobody.” |
| Cook | “Bowls are for those who work.” | “There’s a scrape left in the pot.” | “First bowl’s yours. Always is.” |
| Washer | “Don’t touch the lines.” | “Your shirt’s a disgrace. Give it here.” | “I mended your coat. Don’t argue.” |
| Elder | “Who sent you? What do you want?” | “Sit. Tell me what you’ve seen.” | “Ask, and the town will answer.” |
| Mourner | “Hush. They’re resting.” | “You came back. They noticed.” | “When your time comes, I’ll keep your lamp.” |
| Clerk | “Not in the ledger. Not my concern.” | “You’re in the ledger now. Twice.” | “I wrote your name in the good book.” |
| Drinker | “Who’re you? Never mind. Sit.” | “My friend! My other friend!” | “I tell everyone about you. Mostly true.” |
| Child | “Are you a raider?” | “Did you bring anything?” | “You’re back! I counted the days!” |
| Beggar | “Spare a crust, stranger?” | “The kind one. Good day to you.” | “I don’t ask you. You’ve done enough.” |

**Cast-out, by role**

- (trader) “No sale. Get a town to vouch, then come back.”
- (healer) “I’ll stitch you. I stitch anyone. Then go.”
- (watch) “You’re not welcome past this line.”
- (elder) “No one here speaks for you. Earn it somewhere.”
- (mourner) “The dead don’t mind you. The living do.”

## 16. More of what happened lately

The same lately tags as section 6, now with role lines so the news sounds different in each mouth.

**A beacon lit**

- (digger) “Dug by firelight from the hill last night. Strange.”
- (watch) “Nothing came to the wall after it caught. Nothing.”
- (trader) “A lit hill brings carts. Carts bring coin.”
- (elder) “We’ll send oil when we have it. Tell them.”
- (mourner) “The dead turned to look. I felt it.”

**A beacon lost again**

- (watch) “They came closer last night. Closer than before.”
- (elder) “Who had the oil? Who carried it?”
- (child) “Why did the light go out?”

**A great one fell**

- “They say the Tar Mother’s gone. The marsh is breathing easier.”
- (watch) “No howling from the hills last night.”
- (healer) “You walked away from that? Sit. Show me.”
- (child) “Was it big? How big? Bigger than the wall?”

**A raid held**

- (smith) “Half my guns came back hot. All came back.”
- (cook) “Everyone eats tonight. Double bowls.”
- (child) “I heard it all from the hall. Were you brave?”

**A raid lost, or a death in town**

- (gravedigger) “Three to dig. Help if you’ve hands.”
- (cook) “I made too much. I keep making too much.”
- (watch) “I was on the wall. I was on the wall.”
- (elder) “Say their names at the fire. All of them.”

**A caravan in, or lost**

- (carter, in) “Made it. The mule’s earned a rest.”
- (child, in) “The caravan brought a dog! A spotted one!”
- (carter, lost) “That was my road. That should’ve been me.”
- (trader, lost) “No stock. I’m selling what I’ve got left.”

**The seventh night coming**

- (smith) “Bring your gun in today. Tomorrow’s too late.”
- (cook) “Cooking for two days. Nobody cooks on the Seventh.”
- (child) “Is it the bad night? Is it tonight?”

**The pilgrim wounded, or fell lately**

- (cook) “Eat. You look like you’ve been dug up.”
- (child) “Does it hurt? It looks like it hurts.”
- (elder) “We can’t spare you. Mind yourself.”

**The pilgrim carries a lot**

- (porter) “Two coin and I’ll take half of that.”
- (beggar) “Heavy pack. Light heart, I hope.”

**A band spared or broken**

- (watch) “One less band on the road. My nights thank you.”
- (elder) “Mercy’s dear out here. Spend it well.”
- (carter) “Road’s open again. I’ll go out tomorrow.”

## 17. How lines are picked

A big library still feels small if the same line comes up twice in a row. These rules keep repeat visits fresh. They replace the old rule under Tags (one line per person per game day, nothing within earshot twice in ten minutes).

- **No repeats until the pool is used.** Each person keeps a list of lines they have said. A line comes back only after every line that fits the moment (hour, weather, standing, day, what happened lately) has been used.
- **No line twice in one game-day,** even from two different people in the same town.
- **One line per visit.** Someone who already spoke to the player this visit just nods, or says a short greeting from section 2 or 15.
- **Event lines win.** A death, raid, beacon, feast or the Seventh comes before everyday lines, so news is always heard first.
- **Rare lines stay rare.** Kin and keeper lines, and lines for rare events, are never used as filler.
- **Check after playtests.** Count which people the player hears most often in a full playthrough. Anyone who runs out of fresh lines gets more written.

With these rules, the 20 most-met people (22 to 28 lines each) have about 6 to 8 lines fitting any one moment, which is around a dozen visits before a line comes back. Others (10 lines) last 3 to 4 visits, which suits people met less often.

## 18. Counting

This tab holds about 260 town lines in sections 2 to 8 and 330 general lines in sections 9 to 16, about 590 in all. The Town voices tab holds 2,688 lines for each town, its named people and its roll folk. With the Road lines tab (about 145), the library is about 3,420 lines, well past the overhaul’s 600-line aim.

| Where | Lines |
| --- | --- |
| Sections 2 to 8 (Dec 22) | about 260 |
| 9. By the land’s danger | 26 |
| 10. More weather | 24 |
| 11. The calendar | 66 |
| 12. Light prompt answers | 53 |
| 13. Reactions in town | 32 |
| 14. More trades | 48 |
| 15. Greetings by role and standing | 47 |
| 16. What happened lately | 34 |
| Town voices tab | 2,688 |
| Road lines tab | about 145 |
| **Total** | **about 3,420** |

## 19. Voices for the crowd

Added Dec 24 at Stefan’s ask: lines are spoken aloud (section 1), and each voice is designed from a written description. Every named or roll person has a voice entry of their own under their name in the Town voices tab, and each town there ends with its crowd voices: about 100 unnamed voices in all, each naming the lines it reads. This section is the rule those crowd voices follow, and the guide for any more. A crowd voice is built from three parts: the town’s sound, the role, and an age and gender. Each unnamed person keeps the voice they were drawn for the whole game. No crowd voice should sound like a named person of the same town.

**How each town sounds**

| Town | How it sounds |
| --- | --- |
| Cinderwick | Dry, level, unhurried. Low voices roughened by salt dust and ash; short breaths between counts. Words clipped at the end, numbers said with care. |
| The Lantern Well | Quiet and careful, never raised near the vats. Soft consonants, slow even pace, a slight oily rasp from the fumes. Pauses before warnings. |
| Saint Hesk’s Crossing | Quick, bright and warm on top, sharp underneath. Fast pace, lifting pitch at the end of a price, crowd-trained voices that carry. The most varied town: every accent of the waste passes through. |
| The Quiet Kiln | Gruff, loud from working beside the fire, a little deaf. Heavy chests, rough low voices, few words, a grunt for a full stop. |
| Mourner’s Rest | Calm, soft, gentle and a little sing-song, as if someone nearby is asleep. Slow pace, warm and slightly odd, never sad in tone. |
| Gallowmere | Flat, formal, tired. Low and even, no lift at the end of a sentence, no laughter. Voices quiet and careful, as if listened to. |
| Saltreach | Loud, proud, wind-trained. Big open voices, a laugh in them, shouted across stilts and ropes. |
| Ember Hollow | Booming and hearty. Deep, warm, resonant voices that fill a cave, slow rolling pace. |
| Last Light | Quiet and patient, soft-edged, a little dreamy. Slow, with long pauses while they look up. |
| Hearthholm and Rimefold (Frostfolk) | Slow, weighty, deep, every word placed like a stone. Rounded vowels, a rolled r, breath that steams. Sayings spoken in a slightly lifted, ceremonial voice. |
| The Hanging Town and Shadewell (Reach-folk) | Dry and husky from dust. Terse and low in the sun, then quicker, warmer and talkative in the shade. A soft, hissing s. |
| Stillwater and Hornring (Steppe Riders) | Quiet, low and sudden: long silences, then quick bursts. Softer, coaxing tone when talking to their cats. |
| Lens Camp | Precise and a little mournful. Clear, light voices, careful diction, a slight hush. The fleet-born are salt-cracked and rougher. |
| Hatch Post | Blunt, quick and funny. Nasal, a little echoey from living under domes, always halfway to a sales pitch. |

**How each role sounds**

| Role | Who says it | How it sounds |
| --- | --- | --- |
| Digger | Men and women 16 to 55, poor, strong, bad backs, salt-cracked hands | Rough, breathy, tired at the end of the day; a dry cough now and then |
| Salt-boiler | Adults 20 to 60, burnt and steamed hands, smoke in the lungs | Hoarse, husky, slightly wheezy |
| Watch and soldier | Adults 18 to 50, fit, short of sleep | Firm, clipped, loud enough for a wall; flatter and slower at night |
| Trader | Adults 20 to 65, well fed, comfortable | Warm, quick, persuasive, a smile in the voice |
| Smith and stoker | Adults 25 to 60, big arms, burn scars, a little deaf | Loud, low, gravelly; talks over noise even when there is none |
| Healer | Women and men 30 to 65, tired, steady hands | Calm, low, unhurried, kind but firm |
| Carter and porter | Adults 18 to 55, weathered, strong legs, poor to middling | Hearty, a little hoarse from shouting at mules; porters breathless under a load |
| Cook and baker | Adults 25 to 65, warm, up before dawn | Warm, brisk, a little bossy; bakers a touch sleepy at dawn |
| Washer | Women and men 20 to 65, raw red hands, poor | Brisk, sharp, quick tongue, used to calling across lines |
| Elder | Women and men 60 to 85, frail or sturdy, respected | Slower, deeper or thinner with age, a slight shake; speaks as if heard |
| Mourner and gravedigger | Adults 30 to 75 | Soft, slow, even, quiet without being sad |
| Clerk | Adults 25 to 65, soft hands, poor eyes, comfortable | Precise, dry, a little nasal, clear consonants |
| Drinker | Adults 30 to 70, red-faced, poor or ruined | Loose, slurred at the edges, warm and too loud |
| Potter | Adults 20 to 65, clay-grey hands | Quiet, patient, slightly absent, as if still at the wheel |
| Oil-drawer and vat-worker | Adults 18 to 60, fume-sore eyes | Quiet, careful, a faint rasp; never shouts |
| Herder | Adults 16 to 65, wind-burnt, outdoors all day | Easy, slow, a little rough, calls and clicks to animals |
| Fisher | Adults 18 to 65, cold-reddened hands | Easy-going, gravelly, a damp hoarseness |
| Beggar | Adults 25 to 80, thin, hungry, old injuries | Thin, rough, wheedling or proud; a cough; voice wavers when cold |
| Cast-out | Adults of any age, thin, cold, sleeping outside | Hoarse, tired, low, guarded; speaks softly, used to being sent away |
| Child | Girls and boys 5 to 12, thin but lively | Light, high, quick, loud when excited; younger ones lisp a little |
| The Unlit (hidden in towns) | Any adult, looks ordinary | Soft, kind, tired, almost a whisper; slower than everyone around them |

**Drawing a crowd voice.** Take the town’s sound, then the role’s, then draw an age within the role’s band and a gender (about half and half, except where a day book says a trade is mostly one or the other). Add one small mark of its own: a cough, a lisp, a missing tooth, a deep or thin pitch, a fast or slow pace. That mark is what keeps two diggers of the same town apart.

## 20. The wounded

Tone approved by Stefan on 26 December, with more lines asked for. Said by townsfolk hurt in a raid, and by those who see it. Each names the wound, because no bar shows it. They are recorded with fear and pain in the voice, never read calmly. Children are never hurt and never read these. Each adult crowd voice has lines of its own for every kind (Wound lines tab), and these shared ones are dealt out so that two people of the same town never say the same thing.

**Hit in the leg**

- (wounded leg) “My leg won’t hold me.”
- (wounded leg) “I can’t get up. I tried.”
- (wounded leg) “Don’t pull me. My leg. Don’t pull.”
- (wounded leg) “I felt it go. I felt the bone go.”
- (wounded leg) “I can’t run. They’re coming and I can’t run.”
- (wounded leg) “Is it still there? I can’t look. Tell me.”
- (wounded leg) “I’ll crawl. Just show me which way.”

**Bleeding badly**

- (wounded bleed) “Press here. Harder. Please.”
- (wounded bleed) “It’s soaking through.”
- (wounded bleed) “There’s so much of it. Why is there so much?”
- (wounded bleed) “I can’t hold it shut. My hands keep slipping.”
- (wounded bleed) “I’m cold. Why am I cold?”
- (wounded bleed) “It’s not stopping. It’s not stopping!”
- (wounded bleed) “Tie it. Tie it tight. I don’t care if it hurts.”

**Hit in the chest**

- (wounded chest) “Can’t breathe... right.”
- (wounded chest) “It hurts... breathing in.”
- (wounded chest) “There’s no... air. There’s no air.”
- (wounded chest) “Sit me up. Please... sit me up.”
- (wounded chest) “I can hear it... bubbling.”
- (wounded chest) “Don’t let me... go to sleep.”

**Hit in the arm**

- (wounded arm) “I can’t close my hand.”
- (wounded arm) “My arm. It won’t do what I tell it.”
- (wounded arm) “That’s my working hand. That’s my working hand!”
- (wounded arm) “I can’t feel my fingers.”
- (wounded arm) “Don’t touch it! Don’t... sorry. Do it. Quick.”

**Hit in the belly**

- (wounded belly) “My belly. Don’t move me. Don’t.”
- (wounded belly) “It burns. Right through, it burns.”
- (wounded belly) “How bad? No. Don’t say it.”
- (wounded belly) “I want to lie down. Let me lie down.”
- (wounded belly) “Water. Can I have water? Can I?”

**Struck on the head**

- (wounded head) “Is the bell still ringing? Or is that me?”
- (wounded head) “Everything’s going round. Hold on to me.”
- (wounded head) “There’s blood in my eyes. I can’t see.”
- (wounded head) “Where’s the gate? I was at the gate.”
- (wounded head) “Who are you? Are you one of them?”

**Asking for help**

- (wounded plea) “Over here! By the gate!”
- (wounded plea) “Has anyone a bandage? Anyone?”
- (wounded plea) “Please. Don’t walk past.”
- (wounded plea) “I’ve children inside. Please.”
- (wounded plea) “Pilgrim! Here! Down here!”
- (wounded plea) “Don’t leave me out here with them.”
- (wounded plea) “Somebody! I’m still alive! Somebody!”
- (wounded plea) “I don’t want to die at the gate.”

**Being treated**

- (wounded treated) “Is it bad? Your face says it’s bad.”
- (wounded treated) “Keep talking. I don’t care what about.”
- (wounded treated) “They’re close. Hurry. Please hurry.”
- (wounded treated) “Hold my hand a moment. Just till it’s tied.”
- (wounded treated) “Ah! No, go on. Go on!”

**Once treated**

- (wounded after) “You stopped for me. I’ll tell them.”
- (wounded after) “I’ll walk. Give me a minute.”
- (wounded after) “I can’t stop shaking. Is that normal?”
- (wounded after) “I thought that was it. I really did.”
- (wounded after) “There’s others. Go. I’ll manage.”
- (wounded after) “I’ll not forget your face.”

**Left too long**

- (wounded fading) “Stay a bit. You needn’t do anything.”
- (wounded fading) “It’s stopped hurting. That’s bad, isn’t it?”
- (wounded fading) “Tell them I was at the wall. I didn’t run.”
- (wounded fading) “It’s got so dark. Did the fire go out?”
- (wounded fading) “I’m frightened. I didn’t think I’d be frightened.”

**Seeing another fall**

- (wounded witness) “She’s down! Someone fetch the healer!”
- (wounded witness) “He’s hurt! Help me lift him!”
- (wounded witness) “There’s blood all over the gate!”
- (wounded witness) “Don’t you die. Don’t you dare die.”
- (wounded witness) “Get them inside! Get them inside!”
- (wounded witness) “I don’t know what to do. What do I do?”
