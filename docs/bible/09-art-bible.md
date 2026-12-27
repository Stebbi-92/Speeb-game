# Art bible

Dec 22, 2026 · The one hand behind every model, figure, light, menu and sound in Brelm. Stefan chose the direction: a painted, weathered look with simple shapes, a bright and colourful palette, and guns that stay realistic. This tab turns that choice into rules an artist (or a script) can check. Nothing ships in the overhaul that fails the checks in section 9.

## 1. The look in one paragraph

Brelm looks like a painting of a hard place made by someone who loves it. Shapes are simple and readable from 50 m: a house is a box with a steep roof, a cart is a box on two wheels, a cleric is a cone of cloth with a hood. The colour is strong and sure, with saturated skies, bright cloth, painted signs and red doors against worn grey stone and ash. The surfaces are where the work goes. Every surface is painted with visible brushwork, carries wear where hands and weather touch it, and has a material that reads at once as wood, iron, salt, cloth or bone. Simple shapes with rich surfaces is the whole idea. Simple shapes with flat surfaces is what cheap looks like, and Brelm never does that.

**Three words for every review:** *readable, painted, worn.*

## 2. Shape language

Each faction and each kind of thing has a silhouette rule. The rule is what lets a player tell friend from foe at 80 m in dust.

| Who or what | Silhouette rule | Example |
| --- | --- | --- |
| Townsfolk of the waste | Soft, sloped shoulders, layered cloth, a load (basket, pack, bucket, child) | A digger with a pick over one shoulder and a salt sack on the other |
| The Order and its heirs | Tall cones and long verticals: hoods, staffs, robes to the ground | Sister Agna’s grey cone; a keeper’s lamp on a pole |
| Road raiders | Broken outlines: rags, odd shoulder plates, mismatched hats, things tied on | A raider with a cart-wheel shield and a scarf flying |
| The Ninth’s men | Hard, clean and the same: a long coat, a round cold lamp at the breast, no hat | A line of six who all stand alike |
| The Unlit | Narrow and still, hoods pulled forward, faces turned down and away | A figure who never faces the camera square |
| Far peoples | Each has one signature mass (below) | A Frostfolk fur collar, a Reach-folk wide hat, a Rider’s tall saddle |
| The forms | Wrong proportions of a person: too long, too low, too many, or a face where none should be | The Ash Stalker’s low run; the Unseen’s height |
| Great ones | One huge readable idea plus the human tell | The Cinder Matron’s pot; the Basalt Idol’s gilded face |
| Cats | Round heads, upright ears, a tail that always says something | A riding cat’s tail up when it is pleased |

**Far peoples’ signature masses.**

- **Frostfolk (Frostmark):** a deep fur collar and a round shield on the back. Wide at the shoulder, narrow at the boot.
- **Reach-folk (Sunward Reach):** a broad hat and a long scarf for dust. Tall and thin, with water-skins slung low.
- **Steppe Riders (Pale Steppe):** a tall saddle and a long coat split for riding. Read best on cat-back.
- **Glass-folk (Quietglass and Lens Camp):** layered aprons and goggles pushed up on the brow.
- **Dome salvagers (Hatch Post):** heavy gloves, a scavenged helmet, a coil of rope or wire.
- **Isle folk (Croft, Cove, Stilt House):** oilskins and sea boots, a knitted cap. Hunched against weather.

**Buildings by town.** Each town has one shape that no other town uses, so a player knows where they are from the skyline alone.

| Town | Signature shape |
| --- | --- |
| Cinderwick | Low salt-block houses with white-crusted roofs and a tall smoking salt-boiling chimney |
| The Lantern Well | A round well-house with a lantern cupola, and oil derricks of black timber |
| Saint Hesk’s Crossing | The citadel’s square tower over terraced rows, the toll bridge and the chapel spire |
| The Quiet Kiln | The bottle-shaped kiln, always smoking, with shelves of jars along the walls |
| Mourner’s Rest | Rows of white markers, a lych-gate and a bell on a frame |
| Gallowmere | A dark chapel with a squat tower over the stair, and an empty lake bed below the town |
| Saltreach | Tents and plank walls on stilts above the pans |
| Ember Hollow | Pit-head frames and a crater rim lit orange from below |
| Last Light | One very tall, thin tower with a small steady lamp |
| Hearthholm | Turf-roofed longhouses with smoke from every roof |
| Rimefold | Turf halls in a ring on black lava |
| The Hanging Town | Rooms cut in a red canyon wall, joined by rope bridges, the mirror-fire on the rim |
| Shadewell | A dark stone cistern mouth under a mesa, with awnings |
| Stillwater | Riverboats lashed together on stilts, a lamp on every prow |
| Hornring | Felt tents inside a ring of stakes, bell posts outside |
| Lens Camp | A ring of tents under dead glass towers |
| Hatch Post | Cleared domes cracked open and patched with plate |

### Town kits

Every town and the city builds from a kit of its own: one set of wall, roof and trim pieces, and one set of textures painted for it (a wall, a roof and a 2048 trim sheet). No two places share a kit, a wall texture or an accent colour. Cinderwick's kit is the first (Stefan, 24 December; `world/town_kit.gd`, textures painted by `tools/make_town_kit.py`).

**Building rules** (Stefan, 24 December). Every building passes these, in every town and the city:

1. **Built for its purpose.** Its shape and its contents fit what it is: a home, an inn, a smithy, a store, a boiling house, a hall.
2. **No gaps, glitches or misplaced parts.** Nothing floats, no face flickers against another, no seam or hole shows.
3. **Walk round it and into it.** The player can walk all the way round every building and go in at its door.
4. **A real inside.** Every building has an interior holding what its purpose needs. A home has a bed, a table and a hearth. A workplace has its tools and its stock.
5. **Closed homes only in the city.** In Saint Hesk's, some private homes of people with no part in the story may stay shut. Everywhere else, every building can be entered.
6. **Each place its own.** Every town and the city has its own style, colours and textures, as in the table below.

| Place | Walls | Roofs | Trim and accent | Wear | Signature and big buildings |
| --- | --- | --- | --- | --- | --- |
| Cinderwick | Cut salt blocks, off-white to buff, thin joints, dressed quoins | Low gables under white salt crust | Black timber frames, madder-red doors `#B8432F` | Salt rising up the foot of the walls, soot over doors | The boiling house and its 13 m chimney; the salt store with one iron door |
| The Lantern Well | Black-tarred timber boards on a rubble footing | Steep shingle, oil-darkened | Brass fittings, ochre shutters | Black oil stains and drips, rag-wiped hand marks | The round well-house with its lantern cupola; oil derricks |
| Saint Hesk's Crossing (the city) | Dressed grey stone below, limewashed upper storeys | Slate, steep, with dormers | Guild indigo and gold paint, brass | Cart-scuffed corners, soot-streaked chimneys | The citadel's square tower, the chapel spire, the toll bridge; terraces of two and three storeys; a guild hall |
| The Quiet Kiln | Kiln-fired red brick, the courses uneven | Clay pantiles | Green-glazed jars on every shelf and sill | Heat-blackened brick, glaze drips, clay dust | The bottle kiln, always smoking; the drying yard |
| Mourner's Rest | Pale limewashed stone, low | Thatch weighted with stones | Grey and black cloth, grave-tags hung at doors | Lichen and damp at the foot | The lych-gate, the bell frame, rows of white markers |
| Gallowmere | Dark basalt rubble, tar-sealed timber | Dark slate | No accent colour at all (the only such town) | Cracked mud, a dried tide-line on everything | The dark chapel with its squat tower over the stair; the dry jetty |
| Saltreach | Plank walls and canvas on stilts | Canvas stretched over timber | Turquoise cloth `#2FA6A0` | Salt crust on every post, sun-bleached canvas | Stilt-houses above the pans |
| Ember Hollow | Coal-black stone, iron sheet | Corrugated iron, rusted | Ember-orange lamp glass | Coal dust, heat scorch, rust runs | Pit-head frames over the crater rim |
| Last Light | Pale weathered stone, wind-rounded | Lead sheet | Brass at the lamp | Wind-scoured, sand-polished | The tall thin tower and its steady lamp |
| Hearthholm | Turf on a stone footing, timber gables | Turf, grass growing | Saffron paint `#E2A93B` on doors and gable boards | Smoke-blackened gables, frost at the foot | Turf longhouses, one big hall round the hot spring |
| Rimefold | Black lava stone, turf | Turf over lava slabs | Woad blue `#355E9E` | Forge steam, frost | Turf halls in a ring; the ice-iron forge |
| The Hanging Town | Rooms cut in red canyon rock, rendered fronts | None (the rock overhead) | Turquoise and white `#3BB5A8` | Sun-bleached, sand in every joint | Rope bridges; the mirror-fire on the rim |
| Shadewell | Dark stone round the cistern, mud brick | Flat roofs under awnings | Turquoise awnings | Water stains, sun-bleached cloth | The stone cistern mouth under the mesa |
| Stillwater | Riverboats lashed together on stilts | Boat hulls, planked | Painted prows, a lamp on every one | Waterlines, weed, rope wear | The lashed boat-town; lamp posts |
| Hornring | Felt over a lattice | Felt domes | Felt red and saffron `#B73A2E` | Wind-worn felt, mud at the hem | Felt tents in a ring of stakes; bell posts |
| Lens Camp | Canvas over salvaged frames | Canvas | Lens violet `#7A6AC2` | Fog damp, glass grit | Tents under the dead glass towers |
| Hatch Post | Cracked dome shells patched with plate | The domes' own curve | Signal red `#C53A2E` | Rust, weld seams, rivets | Cleared domes with barred hatches |

**Large and two-storey buildings.** The kit builds to any size, so two- and three-storey houses, halls and a city hall are planned, mostly for Saint Hesk's and the bigger towns. An upper floor counts as a building only when it has a real floor, a stair and collisions, and the player can walk all of it (rule 3). Until townsfolk can climb stairs, their places stay on the ground floor.

## 3. Palette

The palette is bright and poppy, but every land has a ruling hue, a cloth hue and a warning hue. The ruling hue owns the ground and the sky’s horizon. The cloth hue is what its people wear and paint. The warning hue appears only on danger: forms’ eyes, raid flags, the glow of a dead beacon. Values below are targets for the base albedo before light.

### By land

| Land | Ruling hue | Cloth and paint | Warning | Sky by day | Notes |
| --- | --- | --- | --- | --- | --- |
| Ash Plains | Warm grey-brown ash `#8A7F72` | Madder red `#B8432F`, undyed linen | Ember orange `#E0762E` | Clear blue `#6FA3D8` fading to dusty cream | Home. The red doors of Cinderwick start here. |
| Rust Dunes | Red-orange sand `#C2693A` | Indigo `#2F4A8A`, white | Hot yellow `#F2C230` | Pale hard blue `#8DB7E3` | The bluest cloth in the waste, against the reddest ground |
| Dead Forest | Grey-green bark `#5E6A5A` | Moss green `#5E8C3A`, ochre | Spore violet `#9A5CC8` | Hazy teal `#7FA7A6` | Light falls in shafts; the only land with dappled shade |
| Salt Flats | White salt `#E8E4DA` | Turquoise `#2FA6A0`, black | Glare white-gold `#FFF0B0` | Deep cobalt `#3F6FC6` | The brightest land. Exposure is set down a stop here. |
| Tar Marsh | Black-brown mud `#3A3028` | Rust and mustard `#C9922E` | Sick green `#8FCB3A` | Low yellow-grey `#A9A88A` | Water shines like oil. Every light is doubled in it. |
| Basalt Heights | Blue-black stone `#2E3038` | Brass and saffron `#D99A2B` | Molten red `#E2402A` | Thin violet-blue `#7C86C8` | Gold leaf on everything the Order built |
| Grey Sea isles | Slate and kelp `#4E5A5C` | Oilskin yellow `#E3B341`, navy | Drowned teal `#3FC4B0` | Fast-moving grey and silver | Colour comes from boats, buoys and lamps |
| Quietglass | Wet glass and fog `#9FB3BC` | Lens violet `#7A6AC2`, white | Cold sign-light `#9EF0FF` | White fog, gold at dusk | Signs glow; the city is mostly reflections |
| Thousand Domes | Concrete and pine `#7E7B70` | Faded military olive, signal red `#C53A2E` | Searchlight white | Long low grey | The one land where paint is old orders, not decoration |
| Frostmark | Black lava, green moss, white ice `#22252A` / `#5F8A4C` | Saffron and woad `#E2A93B` / `#355E9E` | Rime blue `#BFE8FF` | Huge pale sky, green-violet light at night | Long low sun; every shadow is blue |
| Sunward Reach | Red canyon `#B44A2C` | Turquoise and white `#3BB5A8` | Glass glare `#FFE7A0` | Enormous saturated blue `#4E90E0` | The most saturated land in the game |
| Pale Steppe | Silver-grey grass `#B7B29A` | Felt red and saffron `#B73A2E` | Ghost white `#F2F4F8` | Wide and pale, storms purple | Wind moves every blade; the colour is in tents and saddles |

### What grows only there

Each land a new player meets before the third beacon grows one thing found nowhere else, painted in its warning hue (approved by Stefan, 27 December 2026):

- **Ash Plains: cinderwort.** A low rosette of grey, ribbed leaves. Its heart holds an ember-orange glow that shows at night.
- **Rust Dunes: thorn scrub.** A dry woody bush of forking twigs, flecked with hot yellow blossom at the tips.
- **Dead Forest: spore-caps.** Clumps of pale caps on short stems. Their gills glow a faint spore violet, seen at night.

### By hour

The 0.41 sky (blue by day, rose and violet at dusk, a short blue hour before the dark) is the base. The overhaul adds a grade per land on top of it.

| Hour | Sky | Ground grade | Lights |
| --- | --- | --- | --- |
| Dawn (first hour) | Peach and pale gold, low mist | Warm, low contrast | Lamps go out one by one |
| Morning to afternoon | The land’s sky by day | Full colour, short warm shadows | None needed |
| Dusk | Rose, coral and violet; long shadows | Saturation up 10%, contrast up | Windows light, first lamps |
| Blue hour | Deep blue, a last line of rose | Cold, shadows lifted | All lamps and windows lit, fires read orange |
| Night | Near-black blue with stars; red moon on Hunger Night | Desaturated, cold | Only fires, lamps and the beacons. A lit beacon’s pillar is white. A dead one glows a faint red. |
| Storm and ash | Grey-brown, low | Flat, sight 30 to 80 m | Lamps on by day in towns |

**Warm against cool.** Firelight, lamps and windows are always warm (2200 to 2800 K). Moonlight, fog, the Mouth and every form’s light are always cool or sick-coloured. A player should be able to read safety from colour alone: warm is kept, cold is not.

### Colour rules

- **Saturated, never neon.** Strong hues stay inside what paint can do. The only glowing colours are lamps, signs, beacons, spells of the Mouth and forms’ eyes.
- **One accent per view.** A street can have red doors or yellow shutters, not both on the same house. Each town has one accent colour it owns (Cinderwick red doors, the Kiln green-glazed jars, Hearthholm saffron, Stillwater painted prows).
- **Worn stone and ash stay grey.** The bright colours read because the base is muted. Never tint the stone to match the cloth.
- **The cast-out survivor starts in undyed cloth**, so their first dyed piece (from a town) is a visible step.
- **Speeb’s glyphs** (the cat face, the pawprint, the nine marks) are painted in white or gold, never coloured. They are the one thing that is never worn off.

## 4. Surfaces and textures: never cheap

Stefan asked that objects and characters be textured well enough that the simple shapes never look cheap. This section is the standard. A simple shape is fine. A simple shape with a flat, plastic or blurry surface is a fail.

### The three layers

Every surface larger than a hand has three painted layers, in this order:

1. **The material.** What it is made of, readable at once: wood grain, stone blocks and mortar, iron with hammer marks, woven cloth, fur, salt crust, ash, bone, glass, tar. Painted in the albedo with visible brush strokes, and backed by a normal map for the grain or weave.
2. **The value break-up.** No surface is one value. Paint lighter tops and darker bottoms (light from above), colour drift across large areas (two or three related hues mixed, not a single swatch), and soft hand-painted shading in the crevices that ambient occlusion would put there.
3. **The wear.** Where hands, feet and weather touch it: edges chipped and lighter, handles polished, door bottoms scuffed and darker, roofs streaked from rain, salt rising in a white line along the bottom of walls in the Ash Plains and the Salt Flats, soot above every window and fire. Wear tells a story: a well-used thing is worn where it is used.

### Texture density

Target texels per metre at the size the object is seen. Godot imports with mipmaps and VRAM compression; these are the source sizes.

| Thing | Texture density | Typical map size | Maps |
| --- | --- | --- | --- |
| Guns and blades in the hand | 2048 per gun | 2048 x 2048 | Albedo, normal, roughness, metal, AO |
| Named people | 1 set per person | 2048 body + 1024 face + 1024 signature piece | Albedo, normal, roughness |
| Townsfolk | Shared modular kit | 1024 per clothing set, 1024 per face set | Albedo, normal, roughness |
| Forms and great ones | 1 set per kind | 2048 (great ones 2048 + 2048) | Albedo, normal, roughness, emission |
| Props within reach (crates, barrels, tools, food) | About 512 px per metre | 512 to 1024 | Albedo, normal, roughness |
| Buildings | About 256 px per metre, with trim sheets | 2048 trim sheet per town kit | Albedo, normal, roughness, AO |
| Ground | About 256 px per metre, blended | 1024 per layer, 4 to 6 layers per land | Albedo, normal, roughness |
| Far scenery (cliffs, distant towns) | About 64 px per metre | 1024 | Albedo, normal |

### Rules against the cheap look

- **No flat colour on anything bigger than a hand.** A plank is a plank, with grain and knots. A cloth is a cloth, with weave and a hem.
- **Roughness is never one number.** Polished handles, oiled iron and wet stone are smoother than dry wood, ash and felt. Every material has a roughness map with variation in it.
- **No plastic.** Nothing has a uniform shine. Only wet things, glass, oiled metal and gold leaf have strong highlights.
- **Hide the tile.** Ground and walls blend at least two layers and carry decals (cracks, stains, footpaths, scattered stones) so no repeat shows at walking height. If you can see the same crack twice in one view, add a layer.
- **Trim sheets for buildings.** Each town’s kit uses one shared trim sheet (beams, sills, doors, roof edges) so edges get real detail without a unique texture per house.
- **Edges catch light.** Every hard edge gets a bevel or a painted highlight. A box with knife-sharp edges looks like a test cube.
- **Contact.** Everything touches the ground: a darker ring of grime and AO where a barrel meets the earth, grass pushed aside by a crate, dust on the lower third of a wall. Nothing floats.
- **Repeat is broken.** The same prop may appear at most twice in one view, and never at the same angle. Turn it, swap its variant, change its wear.
- **Seams and stretching are bugs.** No stretched UVs on cliffs (use triplanar there), no visible seam on a character’s arm, no smeared texture on a roof slope.
- **Clothes are made, not painted on.** Each clothing piece has a hem, a seam and at least one detail: stitching, a patch, a toggle, a belt, a pocket. Named people wear one piece no one else has.
- **Faces are painted, not blank.** Skin has warm zones (cheeks, nose, ears) and cool zones (jaw, eye sockets), lips and brows are painted, and the eyes catch a highlight. Simple faces are fine; dead faces are not.
- **Fur and hair have direction.** Cats and fur collars are painted in strokes that follow the growth, with a fur shader on cats (the existing `fur.gdshader`). No fuzzy noise.

### Guns are the exception

Guns stay realistic in shape, material and detail, so they read as real tools in painted hands. They are the most detailed things in the game.

- Real proportions and parts: sights, bolts, pins, screws, springs, wood furniture with grain, steel with bluing and wear on the edges, brass that dulls with handling.
- Physically based materials, not painted ones: metalness and roughness from reality, wear from use (bluing worn off at the muzzle, the bolt handle and the grip), dirt in the recesses.
- The gun’s condition shows on it: below 60% (where jams begin, since 0.40) the gun shows more rust spots and grime; a gun cleaned at a workbench is visibly cleaner. A rusty gun after a fall (0.42) shows orange bloom on its steel for the 24 hours it is rusty.
- Fittings (stocks, grips, scopes, the Grip-pod, far parts like whale-bone stocks and sunglass scopes) are as detailed as the gun.
- The painted world around them does not change them. Light from a painted lamp falls on real steel.

## 5. People

The code-built figures (`scripts/figure.gd`) stay, and the player models stay mostly as they are (Stefan, 23 December). Townsfolk and named people get more detail where possible: better textures, more clothing pieces and trims, simple expressions, and one distinctive piece per named person. New work is mostly the animations the day books need (walk, carry, sweep, hammer, sit, eat, drink, talk, point, flee, kneel, sleep).

**Proportions.** Slightly large hands and heads (about 7 heads tall for adults), so gestures and faces read at a distance. Not cartoon: no huge eyes, no tiny bodies.

**Modular clothes.** Each town and faction has a clothing kit in its own colours: a base layer, an outer layer, a head piece, a belt or carry piece, boots. Seeded mixes give every townsperson a look of their own. The kit is textured to the standard in section 4.

**Faces.** Six face shapes, four ages (child, young, middle, old), skin tones drawn from the whole range of people, and a few expressions: calm, worried, glad, grieving, afraid, angry. Named people get their own face.

**Named people read at 20 m.** Each wears one unique signature piece:

| Person | Signature piece |
| --- | --- |
| Maud | A heavy salt-key on a cord at her neck, and a grey shawl with a red border |
| Tobin | A digger’s leather apron crusted white, always a pinch of salt in his fingers |
| Wren | A long rifle (made by Hal) and a tally of notches cut into her bracer |
| Pim | Oversized boots and a clay cat on a string |
| Benedek | A brass measuring cup on a chain and oil-black gloves |
| Sister Agna | The Order’s grey hood, the only one still worn in a town |
| Marro | A ring of keys and a ledger under one arm |
| Orla | A caravan whip and a dusty red travelling coat |
| Old Hal | A burnt leather apron and arms scarred to the elbow |
| Ysolde | Clay to the wrists and a chalk stick behind her ear |
| Ione | A black veil pushed back and a ring of grave-tags at her belt |
| Corvin | A warden’s long black coat, buttoned to the throat, and no hat ever |
| Lena | A ferryman’s oar-blade worn as a back-board, and a blue scarf, the lake’s colour |
| Captain Varro | A citadel helm with a red crest, the only crest in the waste |
| Margery | An innkeeper’s apron with a lamp embroidered on it |
| Sigrun | A law-staff and a silver ring-brooch |
| Mother Ileana | A rider’s coat sewn with cat-claw charms |
| Hob | A pedlar’s frame on his back, hung with beads from the Round |

Other named people get a piece written into their day book entry.

## 6. Places

- **Doors open.** No door is a picture. If a door cannot be entered, it is barred, boarded or bricked up, and looks it.
- **Windows tell the hour.** Lit at dusk, dark after the house sleeps, shuttered in storms. A house whose people are gone has dark windows for good.
- **Every town shows what it makes.** Cinderwick has salt sacks, boiling pans and drying racks. The Kiln has jars everywhere. The Well has barrels and black stains. Hesk’s has market goods. Clutter is placed by trade, not scattered.
- **Signs are painted.** Every shop, inn and hall has a hanging sign, as The Dry Cup has in Cinderwick: a painted picture of its trade, with its name in gold on a band below. A lamp for the inn, a hammer and anvil for the smith, a steaming bowl for the healer, a sack and scales for goods, a jar for oil and pots, crossed guns for arms, a loaf for bread. A named trader’s sign carries their own name (Old Hal’s Forge, Tobin’s Salt); stalls, smithies and the city’s shops take plain trade names (The Red Anvil, The Warm Loaf, The Clay Jar).
- **Every town’s inn has its own name.** Cinderwick: The Dry Cup. The Lantern Well: The Sleeping Cat. Saint Hesk’s: the Lamplit Inn (Margery’s, in the quarters) and The Gate Bell (the inner ward). The Quiet Kiln: The Salt Cellar. Mourner’s Rest: The Mourner’s Cup. Gallowmere: The Long Night. Saltreach: The Crooked Kettle. Ember Hollow: The Banked Ember. Last Light: The Steady Flame. Hearthholm: The Warm Stone. Rimefold: The Ice Kettle. Lens Camp: The Clear Glass. Hatch Post: The Patched Dome. Shadewell: The Bone and Bowl. The Hanging Town: The High Ledge. Stillwater: The White Hearth. Hornring: The Horn Cup. (Shipped in the game, 26 December.)
- **Washing lines, stalls with goods, carts with loads.** A town without these looks like a set.
- **Ruins show what they were.** A ruined chapel still has its window shape; a ruined inn still has its sign bracket. Ruins are worn to the third layer and then some.
- **Imported models are repainted.** Any imported model that does not fit this tab is repainted in the painted style (which hides mixed sources) or replaced. Saint Hesk’s terraces keep their merged meshes for speed, with the trim sheet applied.

## 7. Light and air

The light budget keeps living towns at 60 fps on a mid-range card (the overhaul’s target), measured in Phase 0.

| Scene | Shadow-casting lights | Lights without shadows | Notes |
| --- | --- | --- | --- |
| Open land by day | 1 (the sun) | Up to 8 | Fog and grade do the work |
| A small town at night | 1 (moon) + 2 | Up to 24 (windows, lamps) | Windows are emissive, not lights, past 30 m |
| Saint Hesk’s at night | 1 + 4 | Up to 48 | Street lamps past 40 m become emissive cards |
| A vigil | 1 + the beacon | Up to 16 | The beacon is the only big shadow-caster |
| Interiors | 1 to 2 | Up to 6 | Firelight flickers; one warm key, one cool fill from the window |

- **Fog thickens at dusk** and lies in low ground. Volumetric fog is used only where the budget allows (towns at dusk, beacons, caves).
- **Chimney smoke at meal times** (dawn, midday, dusk), from the day books’ meals. A town with no smoke at dusk is in trouble.
- **Rain darkens roofs and stone** (a wetness value on materials), puddles shine, and the streets empty (the day books send folk under eaves).
- **The beacon pillar** is the brightest thing in the world and the only light seen across a whole land.

## 8. Interface

One UI kit for every screen: the HUD, the journal, menus, shops and the title.

**Type.** Two free fonts with open licences (SIL Open Font Licence), logged in ASSETS\_LICENSES.md: a book face for headings and lore, and a clear humanist sans for numbers, prompts and the HUD. The scale has five sizes only:

| Use | Size at 1080p |
| --- | --- |
| Title of a screen | 36 px |
| Section heading | 26 px |
| Body and dialogue | 20 px |
| Labels and buttons | 17 px |
| Small print (keys, counts) | 14 px |

**Frames.** One frame style: a dark, near-black panel with a painted gold ornamented edge, in two weights (light for tooltips, heavy for menus). The dark panel lets the colourful world stand out around it and keeps the HUD readable at night. No grey default panels anywhere.

**Icons.** One icon set drawn in the same painted style, 64 px source, readable at 32 px: every item already has its own drawn picture, and the menus’ icons join that set.

**Colour on screen.** Dark panel `#121110`, pale ink `#EDEBE0` for words and old gold `#DBCCA8` for the edge and headings; madder red for danger and loss; turquoise for gain; gold for the beacon road. Health, stamina, food, rest and dread each keep one colour across every screen.

**Sound.** One click per kind of action: page turn for the journal, a soft wood knock for buttons, a coin for buying, a deeper knock for confirming. No beep-like sounds.

**Less HUD, more world.** The HUD shows less by default and more when it matters (a wound, a danger, a tale step). The journal is the hub: tales, map, character, people met, bands known, the town’s day book.

**Easy to use, never overwhelming, nothing missing.** Every screen opens from one key and closes with Esc or pad B, which steps back once before it closes; its last button always reads Close (Back inside a submenu, or the player's own line, such as Farewell, in a conversation or story scene). A screen shows at most nine choices at once and folds the rest into named groups, with what matters now first, in gold. Every action and fact stays reachable within two steps of the world: nothing is cut to tidy a screen, it moves to a group, a tab or a tooltip. Each thing has one home. Every screen works with mouse, keys and controller, at 100% and 120% text.

## 9. The checks

Before any model, figure, building or screen ships, it passes these. A fail is fixed or the piece waits.

1. **The 50 m test.** Seen at 50 m in the land’s daylight, is it clear what it is and whose it is?
2. **The cheap test.** Close up, does every surface bigger than a hand show its material, a value break-up and wear? Any flat colour, single roughness, visible tile, stretched UV or floating contact is a fail.
3. **The one-hand test.** Put it beside three finished pieces from the same town. Does it look made by the same hand?
4. **The warm test.** At night, is safety warm and danger cold?
5. **The gun test.** Is the gun real enough to name its parts, and does its condition show?
6. **The budget test.** Does it stay inside its texture size, its triangle count and the scene’s light budget?
7. **The licence test.** Is its source made in-house or free (CC0 first), and logged in ASSETS\_LICENSES.md? There is no art budget.

## 10. The order of the work

1. Cinderwick and the first hour, to this tab (Phase 1): the town kit and trim sheet, more detailed figures and the Cinderwick clothing kit, Maud, Tobin, Wren and Pim, the first beacon, the UI kit.
2. Stefan signs off the look on Cinderwick.
3. The other home towns, Saint Hesk’s, then the far reaches, the isles and the Far Shores, each in its palette (Phases 2 to 5).
4. Forms and great ones are repainted land by land, with their emissive eyes kept to the warning hue.
