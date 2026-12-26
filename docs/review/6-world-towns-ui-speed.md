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
| 15 | `scripts/hud.gd:2525` mouse sensitivity | rough | The only slider that shows no number beside it. | Left: the raw value (0.0005-0.006) means nothing to a player. Recommendation 4. |
| 16 | lights, world-wide | rough (GPU) | 685 omni and spot lights are made; 412 of them never fade with distance (`debug_lightcount`). At dusk 35 stand lit within 700 m of Cinderwick (26 unfaded) and 93 near Saint Hesk's (53 unfaded), under Forward+'s 512 clustered-element limit, so none drop out. The unfaded ones are still clustered and shaded at any distance in view. | Recommendation 1 (changes how towns look from afar at night). |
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

New hooks: `debug_uicost` (in the suite), `debug_lightcount` (the light census in finding 16), `debug_mapfogpic` (the
map open, saved as a picture, for a run with a real renderer).

## Recommendations for Stefan

1. **Fade the far lamps.** 412 lights never fade with distance (house lamps inside the old towns, beacons, camp
   fires and others). Giving the small ones (range under 12 m) a fade from about 120 m would cut the GPU's light
   work at night in and near towns, but towns would stop twinkling from far off. Worth a look on a PC at dusk first.
2. **Find the p99 and load-time growth, and measure on a PC.** Frame p99 is about twice the 0.36 figure and the world
   takes 16-24 s longer to raise (mostly the wider world and the kit-built towns). A profile of a slow frame on a PC
   would say whether it is engine work or ours. Every number here is CPU only. `tools/Brelm Town Benchmark.bat` and `tools/Brelm Benchmark.bat`
   give GPU time, video memory and first-use shader stutter, which the cloud cannot.
3. **Mark the map from a pad.** A spot can only be marked with a right click. A button (say Y) that marks the middle of
   the map would make the map fully usable on a controller.
4. **Show the mouse sensitivity as a number** (for example 1 to 20), so players can tell each other their setting.

## For other parts

- **Part 1 (network):** `scripts/net.gd:1586-1600` (1660-1675 on the newest main) takes LAN discovery answers as they come: name, max, players,
  level, version and detail are not checked or clamped (the lobby worker does clamp them, `tools/lobby/lobby-worker.js:130-139`).
  The title screen now clamps what it draws, but `Net.join_listed` still uses the raw values.
- **Part 2 (core):** sounds with no bus, which the category sliders do not reach: the prologue music
  (`scripts/main.gd:58`, `219`, played on Master at -8 dB, so Music at 0 still plays it), Brelm's kill lines
  (`scripts/level.gd:580`) and the Meowifestation voices (`scripts/level.gd:2352`), which belong on Voices.
