# Review part 6: world, towns, UI and speed

Part 6 of the full code review (plan: "Brelm full code review plan", 26 December 2026). Code reviewed: `main` @ f5c0134
(0.46.0 plus PRs 197 and 198), on Godot 4.6.3 headless in the cloud container (4 cores, no GPU).

Files: `scripts/hud.gd`, `scripts/title.gd`, `world/wui.gd` (not the craft and trade screens), `world/town_*.gd`,
`world/towns.gd`, `world/city.gd`, `world/terrain.gd`, `world/sea.gd`, `world/weather.gd`, `world/lights.gd`,
`world/perf.gd`.

How bad: **crash**, **exploit**, **wrong** (works, but not as meant), **rough** (works, costs or reads worse than it should).
Line numbers are on `main` @ f5c0134.

## Findings and what was done

| # | Where | How bad | Finding | Done |
|---|---|---|---|---|
| 1 | `world/wui.gd:4716` `_update_fog` | rough (hitch) | The map's fog was painted one pixel at a time: 660 x 660 = 435,600 `set_pixel` calls, 71 ms of main-thread time a paint in the full game on the cloud CPU (`debug_uicost`; 20 ms in an empty script), every time the map opened and again every half second while it stood open and the player moved (each new cell seen sets `map_dirty`). | **Fixed.** The walked-map bytes go to the texture as they are (`Image.set_data`, FORMAT_L8) and a small canvas shader turns them into the dark over the unknown, blending the four cells about each point so the edge stays soft as before (checked drawn under a real Vulkan renderer). Now 3.5 µs a paint. |
| 2 | `world/wui.gd:909-913` `_process` | rough (every frame) | The clock strip was set to the line without the weather and then again with it, so the label's text changed twice every frame and it was shaped again every frame, all game long (the season is always on the line once seasons are staged). | **Fixed.** The line is built first and set once, only when it changes. |
| 3 | `world/towns.gd:371` `caravan_today` | rough (every frame) | Worked out from scratch three or more times a frame (the cart's tick and the compass, which asks twice): a shuffle of the roads, a copy of a road's up to 400 points and a walk along it each time, about 15 µs a call (`debug_uicost`). | **Fixed.** Kept for the frame, and worked out again when the day or any town's safety changes (the safety picks the road). Same answer as before. |
| 4 | `scripts/hud.gd:1059` `set_stamina` | rough (every frame) | Called every physics tick; made a new `StyleBoxFlat` and set it as a theme override each time, which makes the bar lay itself out again. | **Fixed.** Two kept boxes; the override is set only when winded turns. |
| 5 | `scripts/hud.gd:998` `set_fellowship` | rough | Four times a second, a new style box per row. | **Fixed.** Only when a row's colour changes. |
| 6 | `scripts/hud.gd:909` `Marks._process` | rough | The hit-marker layer made a new array and redrew every frame with nothing to show. | **Fixed.** Idle when there is no mark or arc. |
| 7 | `world/weather.gd:168` `_day_wind` | rough | A new random generator twice a frame for a number that changes once a day. | **Fixed.** Kept per day. |
| 8 | `scripts/hud.gd:2513-2690` settings sliders, name fields | rough (disk) | Every step of a slider drag and every letter typed in a name field wrote the settings file: written, flushed, read back and renamed twice, up to 60 times a second while dragging. | **Fixed.** Written once the slider rests (0.5 s), and at once when the settings close. Toggles and choices still write at once. |
| 9 | `scripts/hud.gd:1083` blessings line | wrong | "Riftwalk [V]" was fixed text; after rebinding, or on a pad, it named the wrong key. | **Fixed.** `Game.key_text("riftwalk")`. |
| 10 | `scripts/hud.gd:1927` Book of Emojis | wrong | Its close button said "[Tab]" whatever the key was. | **Fixed.** Names the bound key each time the book opens. |
| 11 | `scripts/hud.gd:2854, 2925, 2937`; `scripts/title.gd:100` | wrong | The deed chime, the trial results' ticks and bell, and the title drone played on Master, so the category sliders did not touch them. | **Fixed.** Deed, ticks and bell on Interface; the title drone on Music, as the tune under it already was. |
| 12 | `scripts/title.gd:929` `_pips`, `:1041` detail | exploit (local freeze), rough | A listed game's `max` drew one dot per place. The lobby worker clamps it to 8, but a LAN answer is taken as it comes (`net.gd:1586-1600`), so any machine on the network could answer with `"max": 100000000` and freeze the title screen making dots. Its `detail` line had no length limit and ran off the card. | **Fixed (display side).** Places kept to 1-16, players to 0..places, ping to 0-9999, detail to 60 characters on one line with an ellipsis, newlines out of names. The packet check itself is part 1's (below). |
| 13 | `world/town_kit.gd:145` `stream` | rough (memory) | A kit's pictures asked of the loader's threads and then not wanted (the player turned away before they came in) were never taken, so the loader held them for the rest of the session, and the next visit's ask stacked on the old one. | **Fixed.** Dropped asks are taken once they are in, and let go. |
| 14 | `world/wui.gd:4689` map | wrong (controller) | The map could only be moved and zoomed with a mouse. | **Fixed.** The walking keys and the left stick move it; + and - and the triggers zoom about its middle. The help line says so. Marking a spot still needs a right click (recommendation 3). |
| 15 | `scripts/hud.gd:2525` mouse sensitivity | rough | The only slider that shows no number beside it. | Fixed (Stefan's call, 26 December): shown as 1 to 20 beside the slider; the stored value is unchanged, so saved settings carry over. |
| 16 | lights, world-wide | rough (GPU) | 685 omni and spot lights are made; 412 of them never fade with distance (`debug_lightcount`). At dusk 35 stand lit within 700 m of Cinderwick (26 unfaded) and 93 near Saint Hesk's (53 unfaded), under Forward+'s 512 clustered-element limit, so none drop out. The unfaded ones are still clustered and shaded at any distance in view. | Fixed (Stefan's call, 26 December: fade past 250 m). `WWasteland.fade_far_lamps` gives every light under 12 m reach that had no fade a fade from 250 m over 30 m; beacons, lighthouses and lamps that already faded are left. After: 672 lights, 59 unfaded. |
| 17 | `world/terrain.gd` streaming, `world/sea.gd`, `world/town_doors.gd`, `world/town_roads.gd`, `world/towns.gd`, `world/city.gd` | none | Ground streaming still takes at most two worker jobs a frame and discards stale ones; doors reset their static tables on each world (`WTownDoors.setup`), their ids come from where they stand; weather, sea and lighthouse ticks are cheap or on timers. No bug found. | Nothing to do. |

## Frame time since the 0.36 audit

`bash tools/bench.sh route` (seed 1111, 300 s at 11 m/s through six lands), headless, CPU only. The 0.36 numbers were
taken on Godot 4.3; these are Godot 4.6.3, so the comparison is rough.

Measured alone on the machine (`/tmp/bench-main3`, main @ f5c0134). Two more runs beside a test suite (main and this
branch, side by side) gave the same averages within noise, as expected: the route opens no menu or map, so the fixes
above barely show on it (`debug_uicost` measures them instead).

| Metric | 0.36 audit, after its fixes (Godot 4.3) | Now (0.46 + 197, 198; Godot 4.6.3) | Change |
|---|---|---|---|
| Frame time avg / p95 / p99 | 6.9 / 9.3 / 10.3 ms | 7.5 / 10.7 / 19.7 ms | **p99 nearly doubled**; avg and p95 up about 1 ms |
| 1% low | | 51 fps | |
| Frames over 50 ms on the drive | 3 (53-89 ms) | 9 (51-209 ms) | All are first beasts and foe bands of a kind (`spawn:`, `beast:` marks), parts 3's ground |
| World ready | 45-53 s | **68.6 s** | **+16-24 s**, see below |
| Memory, static / RSS | 5.14 / 5.20 GB | 4.55 / 4.97 GB | Down about 0.6 GB |

Where the load time went (seconds since launch, audit then now): land raised 5.0 / 9.1, ground laid 8.9 / 15.5, sea
poured 13.6 / 20.4 (the world laid out a quarter wider since 0.41, GEN 5), **towns built 19.3 / 34.8** (the town stage
grew from about 6 s to about 14 s with the kit-built towns and Saint Hesk's), ruins 29.0 / 44.5, stores 37.0 / 52.6,
isles 40.3 / 55.1, dressing 42.8 / 57.5, halls 43.6 / 60.4, ready 48.4 / 67.8.

The p99 rise comes from some stretches, not all: each second's own p99 has a median of 10-12 ms in every land, but one
second in ten goes over 18-23 ms in the ash plains (the start, by Cinderwick), the salt flats and the dunes, against
11-13 ms in the basalt, marsh and forest. The
`costs` table points at whole-frame engine time ("engine between", 277 ms a second) more than at any one system of this
part; townsfolk cost 1.7 ms a second, the ground streaming does not show. Not pinned down here: recommendation 2.

## Tests

All runs headless, Godot 4.6.3. 38 checks for this part (the 30 the plan names for it, plus `caravanwalk`, `toasts`,
`guide`, `wind`, `signal`, `questmarks`, `meter` and the new `uicost`).

| | main @ f5c0134 | this branch |
|---|---|---|
| uirule tabsfit uiscale hudfit access townclip towndoors townsafe doorwalk gatewalk townkit heskstair townplans townlights kitstream tradesigns lights weather sea farsea drawcount gfx fog roads skycheck lands landways roofrain greattown | 29 pass | 29 pass |
| coast | **fail**: the check still expected world GEN 4; the world has been GEN 5 since 0.41 | pass (the pattern now expects GEN 5; nothing else in it changed) |
| caravanwalk toasts guide wind signal questmarks meter | not run | 7 pass |
| uicost (new) | (on main: caravan 15.7 µs a call, strip 41.5 µs, stamina 7.8 µs, **fog 71,262 µs**) | pass: caravan kept 0.8 µs, strip 34.4 µs, stamina 5.4 µs, fog 3.5 µs |

The fog shader was also drawn under a real Vulkan renderer (lavapipe) in a small scene: seen land shows through, the
unknown is the fog colour, and the edge between them is soft, as the old picture was.

`caravanwalk` failed once of four runs when run beside other games (a wheel 0.25 m off the ground where the cart
happened to stand after a slow frame; the check allows 0.2) and passed alone; it also never quit, so it waited out the
suite's 150 s limit every run: it quits now.

After merging the newest main (parts 1, 2 and 4): uicost, hudfit, uirule, coast, tabsfit, guide, settingsnull and
caravanwalk pass again.

Second round (lamp fade, map mark, sensitivity, load speed-ups, gates, wall, lanterns, star, nests): sea, farsea,
isles2, isleground, coast, isleshot, townkit, townclip, heskstair, townplans, then gateknock, nestlook, events,
towndoors, townsafe, gatewalk, greattown, doorwalk, kitstream, townlights, lights, uicost, hudfit and uirule: all
pass (30 checks, 0 fail).

New hooks: `debug_gateknock` and `debug_nestlook` (both in the suite), `debug_uicost` (in the suite), `debug_lightcount` (the light census in finding 16), `debug_mapfogpic` (the
map open, saved as a picture, for a run with a real renderer).

## Recommendations for Stefan

Stefan chose on 26 December: fade the far lamps past 250 m (finding 16, done), Y on a pad marks the map's middle
(done: a small cross shows the middle while a pad is in use, and Y marks or clears it, as a right click does), show
the mouse sensitivity as 1 to 20 (finding 15, done), and profile the load and the slow frames in the cloud (below).

### The load and the slow frames, profiled

Timed with temporary timers in one run (removed again; none of them are in this branch).

| Stage | Before | After | What was done |
|---|---|---|---|
| Kit houses' bevelled boxes (`WTownKit.Mesher.cbox`, every town) | 2.48 s | 1.41 s | The box's 44 triangles are worked out once into a template, and each box only scales it. A check of 300 random boxes against the old code gave the same corners, normals, pictures and colours, all 300. The triangle writer also stopped making small arrays for each corner. All kit houses: 4.17 s to 2.87 s. |
| Isles and Far Shores (`WTerrain.make_isles`) | 4.4 s (2.6 s heights, 1.8 s ground) | 2.8 s | The height grids and the ground's mesh arrays are worked out on the worker threads; the meshes and shapes are still made on the main thread, in the same order. The heights were checked cell by cell against the old serial loop: all 693,059 equal. |

Still in the load, and left for now: the merge of each town's meshes (`_batch_since`, 1.9 s, another part's
file), townsfolk (0.6 s), the city (0.6 s), and the tangents of the kit meshes (0.7 s, needed for their normal maps).
Cinderwick (1.2 s) and Saint Hesk's (1.2 s) are the dearest towns.

The worst frames on the 300 s ride are not this part's: every frame over 50 ms after the world is ready is a foe's
first spawn of its kind (25-38 ms each for a rusher, spitter, idol, wisp, pyre sack, spider, vigil or warden) plus
physics settling the new bodies (35-104 ms). See "For other parts". GPU time and first-use shader stutter still need a
PC: `tools/Brelm Benchmark.bat` and `tools/Brelm Town Benchmark.bat` give them.

### Asked for on 26 December

- **City gate knock.** The night gates' knock prompt was a sphere 2.2 m in front of the gate (2.6 m across); the look
  ray that finds what can be used never sees a shape it starts inside, so the prompt went as one walked up to the
  gate. The towns' palisade gates had the same sphere. Now a thin box over the shut leaves, both faces, so the gate
  is knocked at from up close and from inside too, and switched off while the gate stands open. New check
  `gateknock`: 6 of 6 spots at the city's gate and at a town's, from 0.75, 1.5 and 2.5 m on each side.
- **City wall and gates** (`world/city_wall.gd`, `WCityWall`). Drawn from Saint Hesk's own kit (its dressed stone,
  slate and the trim sheet's quoins, boards and iron), only where the town kits are on: a battered plinth, a
  string course, a breast wall with merlons, arrow slits and coping, a low wall on the walk's inner side, a buttress
  every third stretch; towers with plinth, slits, corbels, a crenellated parapet and a slate cone. The gates have
  dressed jambs, a shallow arch of voussoirs with a keystone, corbels and crenels over the arch, and plank leaves
  behind three iron bands with studs, hinge pins, ring knockers and a wicket with the grille the watch speaks
  through. By day the leaves stand swung in against the passage's sides (before, the gate was simply not there).
  The solid shapes are the old ones, hidden, so nothing walks differently. Pictures in the thread.
- **Glowing balls and boxes.** The ember balls on the towns' gate posts are iron lanterns with a small flame; the
  glowing boxes on the towns' lamp poles hang as lanterns from an arm; the city's gate towers carry braziers (bowl,
  legs, coals, fire); a beacon's bowl holds a heap of coals in place of a squashed ball (`world/fire_kit.gd`).
- **Fallen star.** A scorched crater with its rim thrown up, cracks glowing out across its floor, and the star
  itself, pale shards round a white heart that breathes, with motes rising. Solid as before.
- **Nests** (the red balls a "burn it out" step sends you to, `world/nest_look.gd`). A lumpy mound of husk with red
  veins that crawl with a pulse, sacs swelling on their own beat, a maw at its crown, spines of bone and roots
  across the ground. Its solid sphere, life and spawning are unchanged; new check `nestlook`.

## For other parts

- **Part 1 (network):** (done in PR 213: listings go through `Net.clean_listing`, checked by `listings`.) `scripts/net.gd:1586-1600` (1660-1675 on the newest main) takes LAN discovery answers as they come: name, max, players,
  level, version and detail are not checked or clamped (the lobby worker does clamp them, `tools/lobby/lobby-worker.js:130-139`).
  The title screen now clamps what it draws, but `Net.join_listed` still uses the raw values.
- **Part 2 (core):** sounds with no bus, which the category sliders do not reach: the prologue music
  (`scripts/main.gd:58`, `219`, played on Master at -8 dB, so Music at 0 still plays it), Brelm's kill lines
  (`scripts/level.gd:580`) and the Meowifestation voices (`scripts/level.gd:2352`), which belong on Voices.
- **Foes and spawning:** the first spawn of each kind of foe costs 25-38 ms (`spawn:<kind>` marks in the bench's
  hitches file), and the frames with spawns also spend 35-104 ms in physics. Instancing each kind once while the world
  loads (a warm-up spawn kept out of sight, or preloading their scenes and materials) would take those off the ride.
