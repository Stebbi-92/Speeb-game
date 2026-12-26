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

BENCH_TABLE

## Tests

TEST_TABLE

## Recommendations for Stefan

1. **Fade the far lamps.** 412 lights never fade with distance (house lamps inside the old towns, beacons, camp
   fires and others). Giving the small ones (range under 12 m) a fade from about 120 m would cut the GPU's light
   work at night in and near towns, but towns would stop twinkling from far off. Worth a look on a PC at dusk first.
2. **Measure on a PC.** Every number here is CPU only. `tools/Brelm Town Benchmark.bat` and `tools/Brelm Benchmark.bat`
   give GPU time, video memory and first-use shader stutter, which the cloud cannot.
3. **Mark the map from a pad.** A spot can only be marked with a right click. A button (say Y) that marks the middle of
   the map would make the map fully usable on a controller.
4. **Show the mouse sensitivity as a number** (for example 1 to 20), so players can tell each other their setting.

## For other parts

- **Part 1 (network):** `scripts/net.gd:1586-1600` takes LAN discovery answers as they come: name, max, players,
  level, version and detail are not checked or clamped (the lobby worker does clamp them, `tools/lobby/lobby-worker.js:130-139`).
  The title screen now clamps what it draws, but `Net.join_listed` still uses the raw values.
- **Part 2 (core):** sounds with no bus, which the category sliders do not reach: the prologue music
  (`scripts/main.gd:58`, `219`, played on Master at -8 dB, so Music at 0 still plays it), Brelm's kill lines
  (`scripts/level.gd:580`) and the Meowifestation voices (`scripts/level.gd:2352`), which belong on Voices.
