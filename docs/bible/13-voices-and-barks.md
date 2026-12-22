# Voices and barks

Dec 22, 2026 · How the people of the waste sound, and the lines they say in passing. The 15 shared townsfolk lines in `world/townsfolk.gd` become a bark library tagged by role, hour, weather, danger, standing and what has happened lately. This tab holds the voice rules, the tags and about 300 town lines. The road’s lines (bands, hails, rumours, letters) are in the Road lines tab.

## 1. Voice rules

- **The writing rule holds.** A bark is one line, at most two short sentences, under about 70 characters where it can be.
- **People talk about their own lives, not the plot.** The plot leaks out sideways: a bark about a cold supper says more about a lost caravan than a bark about the caravan.
- **Plain words.** Salt, ash, oil, bone, wood. No jargon beyond the bible’s names.
- **Belief, not truth.** A digger does not know what the Mouth is. A bark says what its speaker believes.
- **Never wink.** Humour comes from people, never from the world winking at the player.
- **Murmur, not voice.** Lines are shown as text over a wordless murmur, one voice per person drawn from their name.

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

A line carries any of these tags. The bark picker chooses the line with the most matching tags that has not been said by this person in the last game day, and never repeats a line within earshot within ten minutes.

| Tag group | Values |
| --- | --- |
| Role | digger, watch, trader, smith, healer, child, elder, carter, mourner, clerk, soldier, cook, washer, drinker, any |
| Hour | dawn, day, dusk, night |
| Weather | clear, rain, snow, ash, heat, fog, storm |
| Danger | gentle (1), hard (2 to 3), worst (4 to 5) |
| Standing | cast-out, stranger, known, trusted, kin, keeper |
| Lately | beacon-lit, beacon-lost, great-one-fell, raid-held, raid-lost, death, caravan-in, caravan-lost, festival, seventh-soon, pilgrim-wounded, pilgrim-fell, heavy-pack, band-spared, band-broken |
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

## 9. Counting

This tab holds about 300 town lines. With the Road lines tab, the library passes 500 of the overhaul’s 600-line aim; the last hundred come from each named person’s own lines, written into their day books as they are built.
