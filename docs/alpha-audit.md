# Brelm alpha audit (performance and stability)

Status: **Phases 1-4 done** (survey, instrument + baseline, tests, fixes). Phase 5 (playability) next. See section 7 for the fixes and their before/after numbers.
Code surveyed: `main` @ dc1e2a4 (v0.35.0-alpha + PR 15). Baseline taken on `main` @ d908f0e (the 0.36 code). Engine: Godot 4.3-stable, Forward+, GDScript only.

Numbers in this file are marked **[cloud]** when measured in the headless cloud container
(4 CPU cores, 15 GB RAM, no GPU, dummy renderer) and **[PC]** when they come from a real PC.
Cloud numbers are proxies only: they say nothing about frame rate or GPU cost.

---

## 1. Architecture map

The open world is one level, `Wasteland` (`world/wasteland.gd`, 27k lines), a subclass of `Level`
(`scripts/level.gd`). About 60 helper classes in `world/` hang off it (`WQuests`, `WBuilder`, `WSea`, ...).

```
 main.gd (scene root, menus, cmdline test hooks: level= seed= call= host= join=)
   |
   +-- autoloads: Game (settings, profile, save helpers)  Net (ENet + WebRTC co-op)
   |              Updater (pck updates)  Presence (Discord)
   |
   +-- Wasteland (Level) ------------------------------------------------------+
        build()  ->  _make_world(seed)   (ALL of the world is raised here, once) |
        |   WTerrain.generate()   1025x1025 height grid from FastNoise (seeded) |
        |   WTerrain.build()      ONE HeightMapShape3D for all ground collision |
        |   towns, beacons, ~185 ruins, lairs, 3,600 resource spots, waysides, isles, |
        |   sea, halls, vaults, keeps, rare places ... all built as nodes now   |
        |   WBatch.merge()  static meshes merged per material                   |
        |   _fade_far()     visibility_range_end 420-700 m on everything        |
        |                                                                       |
        _process        ground tile streaming (the only streamed content)      |
        |               place sounds, town gates, militia, births, sub-ticks    |
        _physics_process clock/day-night (_apply_time every tick), host world   |
        |               tick (night waves, bands, quests, lairs, beasts),       |
        |               needs, sea, reveal/visit check every 0.5 s, autosave    |
        +-- Player (CharacterBody3D) + Weapon (guns built from code + glTF)    |
        +-- LesserSpeeb foes (enemy.gd), spawned near players, freed > 90 m    |
        +-- townsfolk, beasts, mounts, boats: self-cull ticking past ~90 m      |
        +-- HUD + WUI (menus, map, journal)                                    |
        +-------------------------------------------------------------------------+
   Save:  world_data() + char_data() -> var_to_str -> crash-safe write (Game.write_safe),
          autosave on a WorkerThreadPool task; the world is RE-GENERATED from its seed on
          load and only changes (pieces, crates, flags, quests ...) are stored.
```

| System | Where | How it works today | Notes for hardening |
|---|---|---|---|
| Game loop | `main.gd`, `level.gd`, `wasteland.gd` | Godot `_process` / `_physics_process` (60 Hz physics). Many sub-systems tick on their own timers (0.5 s, 1 s, 5 s, 10 s). | 57 scripts have per-frame callbacks. |
| World streaming | `world/terrain.gd` `stream_to()` | Only the **visible ground** streams: 256 m tiles, full detail < 420 m, 1/4 detail < 1250 m, none beyond. Mesh arrays are made on `WorkerThreadPool`; up to 2 new jobs a frame; the `ArrayMesh` + `MeshInstance3D` are made on the main thread. | Everything else (towns, ruins, props, NPC homes) is **built up front and kept in memory**, culled only by `visibility_range`. There are no "chunks" of entities to load/unload. |
| LOD / culling | `_fade_far`, `WBatch`, ground LOD | Two ground LODs with skirts; props fade by distance; static town pieces merged per material and per 24 m cell. | No mesh LOD on props (Godot auto-LOD on imported meshes only). |
| Entities | `enemy.gd`, `foe_body.gd`, `townsfolk.gd`, `beast.gd` | Foes spawn near players (night waves, bands, lairs, quests) and are freed past 90 m. Townsfolk and beasts skip their tick past ~90 m. Foe models are `load()`ed **synchronously** on spawn. | First foe of a kind = disk load + new materials on the main thread. |
| Physics | Godot physics (GodotPhysics3D) | One 1025x1025 heightmap for all land; static bodies for buildings; `CharacterBody3D` player and foes. | Fixed 60 Hz physics already. |
| Rendering | Forward+, MSAA 2x default, 82 dynamic lights created in code, directional shadow to 90 m, GPU particles for weather/air/fires | Shaders: ground, sky scrub, fire pool, fur, foe bars, etc. | Godot 4.3 compiles pipelines on first use (no ubershaders until 4.4): a classic cause of "first time I see X" hitches. |
| Weapons | `scripts/weapon.gd` (4.3k lines) | Each gun is built from code shapes, then a scanned glTF body is `load()`ed and instanced (`_scan_gun`, `_rig_gun`, `_anim_gun`). Models are cached per gun once made; `_warm_guns()` builds carried guns one per 3 frames after equip and draws them once tiny. Changing fittings frees **all** gun models and rebuilds them. | Known issue 2 lives here. |
| Day / night / weather | `_apply_time`, `weather.gd`, `air.gd` | Sky, sun, fog, land haze blended every physics tick. | Cheap per frame. |
| Save / load | `world_data`, `char_data`, `_load_world`, `Game.write_safe` | Text (`var_to_str`), crash-safe with backup. World file ~50 KB, character ~580 KB (the map fog grid). Autosave gathers + deep-copies on the main thread, writes on a worker. | Load = full regeneration of the world from seed, so **determinism is a save-compatibility requirement** (ids of nodes, ruins etc. come from the seeded order). |
| Fast travel | waystones (`wasteland.gd` ~6025) | Player is placed at the far stone; the ground streams the new spot in. | Rapid travel = many tile jobs at once. |
| Co-op | `scripts/net.gd` | Host-authoritative ENet (WebRTC via lobby worker); joiners receive a snapshot and raise the same world from the seed. Dedicated server mode exists. | |
| Asset pipeline | Godot import (`.godot/imported`), `tools/split_pack.py`, `tools/release.sh` | 603 MB of models, 102 MB textures; glTF scans; textures VRAM-compressed. Release splits the pack into hashed parts for the updater. | |

Coordinates: the playable map runs to about ±6,600 m (far shores). At that range float32 steps are
about 0.5 mm, which is fine for gameplay; origin rebasing is not needed. Ground tiles are 256 m; their
edges use skirts so LOD seams don't crack.

## 2. Existing test, lint and profiling setup

| What | Where | Notes |
|---|---|---|
| Headless check suite | `tools/test.sh` | 228 named checks (`check <name> debug_<x> "<expected output>"`). Each boots the game headless with `level=12 call=debug_<x>` in a fresh data dir and greps the output. Supports `ONLY=`, `FROM=`, `UPTO=`. 150 s timeout each. |
| Save compatibility | `tools/oldsave_test.sh`, `tools/fixtures/saves/<tag>/`, `tools/save_fixtures.sh` | Saves from 17 releases (0.17 to 0.35) are loaded and checked against `expect.txt`. |
| Co-op | `tools/coop_test.sh`, `tools/soak_test.sh`, `tools/server_test.sh`, `tools/link_test.sh` | Soak = headless host + bots playing for N minutes; fails on crashes, script errors, or node growth > 3,000. |
| Long-run pacing | `tools/roadbot.sh`, `roadbot.py` | Simulated 100+ hour playthroughs (content pacing, not performance). |
| Updater | `tools/update_test.sh` | |
| Route check | `debug_roadwalk` | Walk times along the beacon road (computed, not played). |
| In-game meter | playtest menu (`world/devmenu.gd`) | fps, 1% low, worst frame, draw calls, triangles, foes. On screen only; nothing is logged. |
| Lint / CI | none | No gdlint/format step. The only workflow is `release.yml` (build + publish). Tests run by hand. |
| Profiling | none scripted | Godot's editor profiler only. |

Known state of the suite (from earlier runs, to re-check): `hitbox`, `inn`, `crouch`, `hudfit`, `hands`
fail on `main` too; `wings`, `scanfoes`, `wind` can flake under load.

## 3. Instrumentation and benchmark (Phase 2)

Everything here is debug-only. Nothing runs unless the game is started with `perf=` or `bench=`; each hook in
game code is a single `if WPerf.on` check.

| Piece | What it does |
|---|---|
| `world/perf.gd` (`WPerf`) | Writes one CSV row a second: frame count, avg/p95/p99/max frame time, hitches so far, Godot static memory, process RSS (Linux), video memory, draw calls, objects, triangles, nodes, orphan nodes, live foes, ground tiles near/far, tile jobs queued, tiles built, active physics bodies, position, land. Every frame over 50 ms goes to `<file>.hitches.txt` with what happened in it: physics/process/other split, node delta, named marks (foe spawns, gun builds, ground tiles, saves, region changes, slow foe/beast/player ticks with their ms), and on Linux the main thread's own CPU time and waits. Load stages are timed too. A `<file>.summary.json` closes the run. |
| `bench=route` | Raises the same world (seed 1111, its own save slot `bench`, deleted first) and rides the player at 11 m/s (a cat's gallop) from the start, past the nearest town, to the beacons nearest-first, at a fixed hour, unable to die. 300 s by default: 3.3 km through 4 lands. |
| `bench=soak` | The same route back and forth for `soak_min` minutes (30 by default), logging memory and nodes every minute. |
| `bench=arms` | Builds every gun for the first time, one per frame, as taking it up does, and times each. |
| `bench=hesk` | (Overhaul Phase 0.) Saint Hesk's Crossing at noon, clear: the market, round the outer ring street, in to the inner ring and round it, at 4 m/s. 240 s. The CSV's `folk_near` counts townsfolk within 60 m. |
| `bench=storm` | (Overhaul Phase 0.) The route at 23:00 in an ash storm (`weather=` for another), the night's forms coming on. 300 s. |
| `bench=raid` | (Overhaul Phase 0.) A fellowship's great raid: the host waits for `guests=` (1) guests, goes to a camp 300 m off Cinderwick, lights a fire, and the seventh night falls. The three waves and their leads are left standing. 330 s from the raid's start. `bench=guest` is the guest's side: it joins and keeps by the host. |
| `res=`, `windowed=1` | Every bench with a window draws the 3D at `res` (1920x1080), fullscreen, with vsync and the frame cap off. The CSV and summary add the GPU's time per frame (`gpu_ms`, `gpu_avg_ms`, `gpu_p95_ms`) and the CPU's side of drawing. |
| `tools/bench.sh [route\|soak\|arms\|foes\|hesk\|storm\|raid]` | Linux/cloud runner, headless, in its own data folder. Prints the summary. `raid` starts a headless guest too. |
| `tools/bench.ps1 [-Mode suite\|hesk\|storm\|raid\|route\|...]` | Windows PC runner with a real GPU, own user folder (your saves are never touched). Downloads the Godot the project names once (`-Engine` for another). `suite` (the default) runs hesk, storm and raid, samples the process's memory as Windows counts it, and writes `out\report-<time>.md` against the budget (60 fps average, 1% low 45 fps, under 4 GB). |
| `tools/Brelm Benchmark.bat` | Double-click: `bench.ps1 -Mode suite`. |

GDScript frees memory by reference counting, so there are no garbage-collector pauses to measure; the hitch list covers the same ground.

**The overhaul's three scenes on the PC:** clone or download this branch anywhere, double-click
`tools\Brelm Benchmark.bat`, leave the PC alone for about 25 minutes, and send back the report it names. Run it twice
the first time (the first run compiles shaders).

**Running the route on the PC:** clone or unzip this branch to `D:\BrelmBench\game`, then in PowerShell
`powershell -ExecutionPolicy Bypass -File D:\BrelmBench\game\tools\bench.ps1 -Mode route`, twice (the first run also
compiles shaders). Then `-Mode arms`, and `-Mode soak` when the PC can be left alone for 35 minutes. Results land in `D:\BrelmBench\out\`.

## 4. Baseline [cloud, headless] (main @ d908f0e, seed 1111)

Machine: 4-core Xeon @ 2.3 GHz, 15 GB, no GPU. Headless means nothing is drawn: frame times here are CPU (script,
physics, loading) cost only, draw calls and video memory read 0. They catch CPU hitches well and say nothing about GPU cost.

| Metric | Target | Cloud baseline | Notes |
|---|---|---|---|
| World ready (new world, warm disk) | ≤ 8 s | **48-58 s** (12 runs) | The very first run after an import took ~4.5 min (cold disk). |
| Frame time avg / p95 / p99 while riding | p95 ≤ 16.7 ms | 7.2 / 9.9 / 11.1 ms | CPU only. |
| Worst frame on the 5-min route | no hitch > 50 ms | **1,161 ms** | |
| Frames over 50 ms on the 5-min route | 0 | **52**: 21 in the first seconds after load, 31 while riding | |
| Memory after 30 min | ≤ 2 GB | **4.6 GB** Godot static, 4.7 GB RSS | Flat for 30 min: **no leak** found (nodes 101,013 → 101,259, static memory within ±60 MB). Headless keeps mesh data in RAM that a PC partly moves to the GPU, so the PC number will differ. |
| 30-min soak | no leak | flat; 219 frames over 50 ms, worst 2.66 s | 19.8 km through 6 lands. |
| Nodes in the world | | 101,000 | Everything is built at load (see section 1). |
| Ground tiles | | up to 18 near + 82 far, ≤ 1 job queued | Streaming keeps up easily. |
| First build of each gun | no hitch > 50 ms | **27-529 ms** (flamer 507-529, smg 393-436, pistol 308-447, lmg 201-272, minigun 189-283, sniper 166-225) | CPU only; first-draw shader compiles come on top on a PC. |

Load stages (seconds since launch, typical run): land raised 5.0 → ground laid 8.9 (height grid) → sea 13.6 (collision
heightmap) → towns 19.3 → ruins 29.0 (the longest stage, ~10 s) → resource spots 37.0 (~8 s) → isles 40.3 →
dressing 42.8 → halls 43.6 → world ready 48.4 (keeps, rare places, isle folk, open sea, warm-up).

### Where the hitches come from

Right after the world is ready, about 30 frames in a row take 100-170 ms: the map picture is drawn 16 rows a frame
on the main thread (`WUI.prepare_map`, each row asks the terrain for 1,024 points). The player feels this as the
first seconds of play stuttering.

While riding (5-min route, every frame over 50 ms once the drive began):

| Cause | Hitches | Worst | Evidence |
|---|---|---|---|
| **Wild beasts' `move_and_slide()`** (goats, kids, hares, tuskers) | 23 of 31 | 1,161 ms | `beast_slide=` marks: one call takes 36-532 ms. Several beasts in one frame stack up. Not the stride measure (1 ms, cached). |
| Foe spawns (`level.spawn_at`) | 3 | 439 ms | One new foe takes 75-300 ms to make (`spawn:warden=292ms`, `spawn:rusher=217ms`); bands of 3-5 arrive in one frame. |
| Other world tick work | 5 | 304 ms | Inside `Wasteland._physics_process`, not yet split further. |
| Ground tile streaming | 0 | | Tiles are built on worker threads; placing one never showed in a hitch. |
| Autosave | 0 | | No save mark in any hitch frame. |

## 4b. Tests for the risky systems (Phase 3)

Run all: `bash tools/alpha_tests.sh` (about 12 minutes here, two games at a time; `ONLY="smoke seed"` for some).
Each test raises a fresh world (seed 1111) in its own data folder and drives the real game headless
(`world/alpha_tests.gd`, started with `call=alpha_<name>`).

| Test | What it proves | Today |
|---|---|---|
| `streaming` | Riding 1.5 km at 11 m/s, the ground tile underfoot and the one 100 m ahead are always in full detail; no tile is laid twice; every kept tile has one node; far tiles are let go and near/far detail matches distance; foes left 250 m behind are unmade; no dangling foe references; no new orphan nodes. | **FAIL (real bug)**: in solo play dead foes are never removed from `level.foes` (4-7 stale entries per run; it grows all session). Everything else passes. |
| `save_write` + `save_check` | Changes inventory, flags, standing, known places; moves 860 m away and saves while ground tiles are still being made (mid-stream); the files hold exactly what was kept; after a reload, the whole world and pilgrim data match the files, field by field (only the hour, weather countdown, hunger, weariness, map fog, guide step and health may run on, and health by less than 5). | pass |
| `seams` | Fine tiles share their edges exactly; a fine tile beside a coarse one never opens a gap deeper than the skirt; the collision matches `height_at` everywhere tested (middle, tile borders, far corners, isles); a pilgrim standing on level ground 2.7 km out and on a far isle doesn't creep. | pass |
| `seed` | The same seed twice gives the same ground, roads, towns, beacons, ruins, lairs, resource spots, crates, isles and waysides (fingerprints); another seed gives a different world. | pass |
| `edges` | A 1.5 s frame stall while running (no fall-through, no fling); 10 fps for 3 s (still moves, still on the ground); tab out and back (the world is kept, play goes on); five window sizes (the HUD follows); 20 fast travels in 20 frames across the waste and isles (the ground settles around the last only, nothing stray); standing at the world's rim and past the far shores (on ground or sea bed, never under). | pass |
| `smoke` | Boots, loads into the world, walks forward 3 s, quits; the exit must be clean (exit code 0 and no engine errors after quitting). | **FAIL (real bug)**: walks fine, but quitting prints ~24,000 `Parameter "m" is null` errors. |

## 5. Findings, ranked (as found in Phases 1-3; section 7 says what became of each)

1. **Known issue 1, stutter crossing into new regions: mostly not streaming.** The ground streams smoothly. The
   stutters line up with the wildlife and foes of the land you ride into: each wild beast's `move_and_slide()` can
   take 36-530 ms on this CPU, and a new foe takes up to ~300 ms to make. Both happen on the main thread. The beast
   cost is far above what a single character body should need, so the next step is to find what it collides with
   (the one 1025x1025 ground heightmap is the first suspect). Region change itself (notice, title card) never
   showed in a hitch.
2. **Known issue 2, stutter on new weapons: reproduced.** Building a gun for the first time takes up to ~530 ms of
   CPU (glTF load + build), before any shader compile. `_warm_guns()` spreads this over frames but still pays it on
   the main thread, and any loadout change (`equip_loadout`) frees every built gun and builds them again.
3. **Load time ~50 s** against an 8 s target: the whole world is raised from the seed every time, mostly ruins
   (~10 s) and resource spots (~8 s). Hitting 8 s would need caching the raised world, which is a large change.
4. **Memory ~4.6 GB** against a 2 GB target, flat (no leak). 101k nodes live all the time. Needs the PC number
   (static + video memory) before deciding anything.
5. **Quitting from the world** prints ~65,000 `mesh_get_surface_count: Parameter "m" is null` errors and
   "86 resources still in use at exit" on every run; in the first run the exit took over 2 minutes. To reproduce
   as a test in Phase 3 (quit to title and back in is the risky case for players).
6. **The first seconds after load stutter**: drawing the map picture takes 100-170 ms a frame for ~30 frames
   (`WUI.prepare_map`, 16 rows a frame). Cheap to fix by drawing fewer rows a frame or off the main thread.
7. **Autosave** gathers and deep-copies ~600 KB on the main thread; no hitch seen from it in the cloud, so low priority.
8. **Engine:** Godot 4.4+ has ubershaders that remove most first-use shader stutter (likely part of issue 2 on a PC).
   An engine upgrade is a decision for Steve, not part of this pass.

## 6. Decisions for Steve (later, not now)

- Engine upgrade 4.3 to 4.4+ for ubershaders (fixes a whole class of stutter, but touches every shader and the export templates).
- Whether "initial load ≤ 8 s" means a cold first world or loading a saved world; today both regenerate everything.

## 7. Fixes (Phase 4) [cloud, headless, seed 1111]

One cause per commit, each reproduced first with the perf log or a bench mode, then measured again.
`bash tools/bench.sh route|foes|arms` reproduces every number here.

### Before / after (5-minute route, same seed, same machine)

| Metric | Target | Baseline | After Phase 4 | Note |
|---|---|---|---|---|
| Frames over 50 ms (whole drive) | 0 | **52** | **3** | 21 after load + 31 riding before; the 3 left are 53-89 ms, all the first beast or foe of a kind. |
| Worst frame | ≤ 50 ms | 1,161 ms | **89 ms** | |
| Frame time avg / p95 / p99 | p95 ≤ 16.7 | 7.2 / 9.9 / 11.1 ms | 6.9 / 9.3 / 10.3 ms | CPU only. Run-to-run noise is about ±0.3 ms on p95. |
| Change of arms (3 guns, worst frame) | ≤ 50 ms | 369-381 ms | **1.0-1.3 ms** | `bench=arms` |
| A foe after its kind's others are gone | ≤ 50 ms | 117-238 ms | **3-13 ms** (one 69 ms) | `bench=foes` |
| First foe of a kind | ≤ 50 ms | 50-475 ms | 7-100 ms | 5 kinds still over 50 ms (unseen 100, unlit_brute 83, stranger 60, warden 56, serpent 50). |
| First build of a gun put straight in hand | ≤ 50 ms | 23-400 ms | unchanged | A gun read in the background first (carried guns) is made in 2-4 ms. |
| World ready | ≤ 8 s | 48-58 s | 45-53 s | Not worked on (see 8). |
| Memory (static / RSS) | ≤ 2 GB | 4.63 / 4.75 GB | 5.14 / 5.20 GB | **+0.39 GB** from keeping foe and beast models (trade-off, see fix 4). Still flat over time. |
| Soak (30 min riding the route round and round) | no leak, no hitch | flat memory; 219 frames over 50 ms, worst 2.66 s | flat (5.14 GB from minute 1 to 30, nodes 101.0-101.4k); **17** frames over 50 ms; worst **2.78 s** | Run right after a machine restart (cold disk): the worst frame waited on a tusker model still being read in the background (wall 2.7 s, CPU 0.15 s). See section 8 item 4b. |
| Exit | clean | 24,000 errors + 86 leaked resources | 0 errors with a real renderer | Headless still prints the dummy renderer's own error (not the game's). |

### What was fixed, and why it happened

1. **Wild beasts' collision step (the top riding hitch)** `34cff4a`. A beast was added to the world at the origin
   and then moved to its spot. Godot 4.3 takes a moving (kinematic) body's first move as real motion and grows its
   broadphase box over the whole path, so the beast's first `move_and_slide()` tested heightmap cells along
   kilometres: 36-530 ms each. Found with a standalone probe: the cost grew with the heightmap's size (N² : 3 / 12
   / 52 ms for 256 / 512 / 1024), was the same 20 m above flat ground, and vanished when the body was placed before
   it entered the tree. Fix: set the position before `add_child`. Riding hitches 31 -> 7.
2. **Dead foes kept in `level.foes` in solo play** `0080bab`. Only an online host erased them. Caught by
   `alpha_streaming`; it passes now.
3. **Foe models read again for every new band** `d333a04`. `load()` lets a model go when the last foe holding it
   goes, so each new band of a kind read it from disk again (100-240 ms). `FoeBody.kept()` holds them for the
   session.
4. **Beast models, the same** `5c78c6f`; and **every wandering foe's and beast's model read in the background
   after load** `54e43c6` (`FoeBody.prefetch_all`, `WBeast.prefetch_all`; the great ones are not read ahead).
   This took the route from 4 to 3 hitches and the worst from 317 to 89 ms, at **+0.39 GB** of memory. If memory
   matters more than the first-of-a-kind hitch, revert `54e43c6` alone: fix 3 still stops the repeats.
5. **The "new weapon" stutter** `e1d72ab`. Every change of arms (`equip_loadout`, used by every menu that changes
   what you carry) frees all carried guns and makes them again; their models had been let go, so each was read
   from disk again, one 50-380 ms frame per gun. Gun models are now kept (`Arms.kept`) and `_warm_guns` reads
   carried guns on a background thread (`Arms.prefetch`) before making them.
6. **Stutter in the first seconds after load** `1d30008`. The map picture was drawn 16 rows a frame (100-170 ms a
   frame); now rows are drawn until 3 ms have passed each frame. Opening the map early still finishes it at once.
7. **Leaks at exit** `57fbe34`. The ammo pack's instance sat in a static var outside the tree; 86 resources, 74
   meshes, 37 render instances and 9 textures were reported leaked on every exit. Released in `Main._exit_tree`.
   The ~24,000 `Parameter "m" is null` errors are Godot's headless dummy renderer's own
   (`tools/headless_mesh_error.sh` shows one from a single box mesh headless and none with a real renderer);
   `smoke_clean_exit` sets aside only errors raised in that dummy file. `SMOKE_GPU=1` runs the smoke test with a
   real renderer: 0 errors after quitting.

Instrumentation added alongside (all behind `WPerf.on`): `bench=foes`, the change-of-arms and background-read
timings in `bench=arms`, and a `beast:<kind>` mark for each beast made.

### Checks after the fixes

| Check | Result |
|---|---|
| `bash tools/alpha_tests.sh` | **9 of 9 pass** (streaming and smoke_clean_exit failed before) |
| `SMOKE_GPU=1 ONLY=smoke bash tools/alpha_tests.sh` | pass, 0 errors after quitting |
| `oldsaves` (every save fixture in tools/fixtures/saves loads) | pass |
| Gun/foe/beast checks: blade gunparts foes armour slidesight gunicons newfoes questfoes beasts5 newarms scanfoes sightline warmup isleshot gunskill fixes | pass |
| Whole suite `bash tools/test.sh` (233 checks, two halves at once) | 220 pass. The 13 that fail: `hitbox inn hudfit hands` (known to fail on main), `great fargear late9 dev kin scanfoes raidcamp front` (re-run on main @ b4b7a76: fail there too; `dev` and `kin` count more forms than their patterns allow since new content), `link` (its three games were killed for memory beside the other half; passes alone). **None from this work.** |

## 8. Not fixed, ranked by impact x effort

1. **Load 45-53 s vs 8 s** (high impact, large effort): the whole world is raised from the seed on every load.
   Needs a cached raised world or a much smaller first stage; a large change, so a decision for Steve.
2. **Memory 5.1 GB vs 2 GB** (unknown impact until measured on a PC: headless keeps mesh data in RAM that a GPU
   build moves to video memory). Needs `tools/bench.ps1` numbers first. 101k live nodes are the likely bulk.
   **0.53 (4 GB cards):** `call=debug_vram` counts what the world holds on the card headless. The bulk was shapes:
   round pieces made in code kept Godot's 64 sides whatever their size (an 18 cm berry was 4,224 triangles), about
   57 million triangles and 2.4 GB in all. `WBatch.lean` cuts each round to the sides its size needs (within 1.5 mm of
   true) and joined meshes drop repeated points: 20 million triangles, about 1.0 GB. 339 pictures out of .glb files
   and the drawn props were raw RGBA8 (Godot's 3D detection only runs in the editor); `tools/vram_textures.py` sets
   them VRAM compressed with mipmaps: about 495 to 345 MB held in the world. Things under 25 cm joined on their own
   are drawn to 60 m and cast no shadow. Headless raid: world ready 65 to 60 s, memory 4.1 to 3.1 GB. The PC's
   numbers: `tools/Brelm Benchmark - 4 GB card.bat`.
3. **First gun put straight in hand** (medium impact, small-medium effort): still read at once (50-400 ms on this
   CPU). Showing it a few frames later, once read in the background, would end it; that is a visible behaviour
   change, so it waits for Steve.
4. **First of five foe kinds** still 50-100 ms (low impact, medium effort): the rest is one-time CPU work
   (measuring skinned bounds), which could be stored in the model data.
4b. **Cold disk right after load** (medium impact on a slow disk, medium effort): if a foe or beast of a kind
   appears before its background read is done, the frame waits for that read (2.7 s once on the soak run made
   right after a machine restart; 4 more frames of 0.4-2.2 s in its first 50 s were disk waits too). The cure is
   to hold that spawn back until its model has arrived, which changes when foes appear, so it is Steve's call.
   Five variant kinds (mourner, drowned, rust_stalker, box_cat, warden) still cost 150-370 ms when first met.
5. **First-use shader compiles on a PC** (unknown impact, measured only on a GPU): Godot 4.4+ ubershaders.
6. **ObjectDB warning at exit** (4 nodes, 1 image, 1 paused coroutine): harmless, cosmetic.

## 9. Playability pass (Phase 5) [cloud]

What can be judged without a screen, from the tests, the bench drives and their logs. Feel, look and frame rate
need a PC run (`tools/bench.ps1 -Mode route`, then a short play).

| Severity | Finding | Done |
|---|---|---|
| High (fixed) | Stutter riding into new land, on new weapons, and the first seconds after load | Fixed in Phase 4 (section 7). |
| High | Load takes 45-53 s here; the loading screen names each stage, so it does not look stuck, but it is long. | Not cheap; section 8 item 1. |
| Medium | The first gun put straight in hand still costs one 50-400 ms frame. | Behaviour change needed; section 8 item 3. |
| Low | After a fresh load nothing over 50 ms remains; a ride shows at most 3 frames of 53-89 ms, each the first beast or foe of a kind. | Left. |
| Low | Edge cases hold: frame stalls, 10 fps, tab out, five window sizes, 20 fast travels in a row, the world's rim (`alpha_edges`). | Nothing to fix. |
| Low | A long ride stays flat in memory and nodes (soak, section 7). | Nothing to fix. |

No cheap polish fix was found that is safe to make blind: every remaining item either needs Steve's eyes on a PC or
changes behaviour.

## 10. Beta priorities and risks

**Priorities for beta, in order**

1. A PC baseline with `tools/bench.ps1 -Mode route` (twice) and `-Mode arms`: frame times, video memory and
   first-use shader stutter on a real GPU. Everything in this file is CPU-only until then.
2. Decide on load time (section 6): a cached raised world is the only way near 8 s.
3. Memory: the PC number first; if it is far over 2 GB, the 101k always-live nodes are the place to look
   (stream places like the ground already is).
4. Engine 4.4+ for ubershaders, if the PC run shows shader stutter.
5. Show a newly taken gun once it has been read in the background (small change, Steve's call).

**Risks**

- The models kept for the session (`FoeBody.kept`, `WBeast._kept`, `Arms.kept`) never let go until quit. Bounded
  by the game's own model set (about +0.4 GB here with every wandering kind read ahead); revert `54e43c6` to keep
  only the kinds met.
- Background reads use `ResourceLoader.load_threaded_request`. Fine headless and under a software Vulkan
  renderer here; not yet run on Windows with a real GPU.
- Beasts are now in place when their `_ready` runs (before, at the origin). `_net_to` starts at their real spot,
  which is what a joiner's copy wanted anyway; nothing else in `_ready` reads the position.
- Cloud numbers are CPU-only and noisy by about ±0.3 ms on p95 and ±1 hitch per run.

