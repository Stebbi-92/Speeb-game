# Brelm alpha audit (performance and stability)

Status: **Phase 1 (survey) done**. Baseline numbers (Phase 2) not yet recorded.
Code surveyed: `main` @ dc1e2a4 (v0.35.0-alpha + PR 15). Engine: Godot 4.3-stable, Forward+, GDScript only.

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

## 3. First measurements [cloud, headless]

One cold run of `level=12 seed=1111` (new world, nothing cached but the import):

| Metric | Value | Target |
|---|---|---|
| Time from launch to world ready | **~267 s** [cloud] | ≤ 8 s |
| Peak resident memory | **4.6 GB** [cloud] (climbs steadily during the raise, flat after) | ≤ 2 GB after 30 min |
| Process exit after quit | did not exit cleanly within 130 s; thousands of `mesh_get_surface_count: Parameter "m" is null` errors at teardown | clean exit |

These are proxies: the cloud CPU is slow and the dummy renderer still keeps mesh data, but they are far
enough from the targets that they will matter on a PC too. Steve's PC numbers will come from the
benchmark script in Phase 2.

## 4. Findings so far (hypotheses to prove or drop in Phase 2 and 4)

Ranked by how likely they are to explain what players feel. None is fixed yet; each needs a measurement.

1. **Known issue 1, stutter crossing into new regions.** Suspects, all on the main thread:
   - first foe of a new land's kinds: `load()` of its glTF, skins and moves at spawn time (`enemy.gd`, `foe_body.gd`), then first-use pipeline compiles for its materials;
   - the land's particle effects (marsh spores, forest/marsh mist) starting for the first time: new particle shaders;
   - places coming into their 420-700 m visibility range for the first time (new materials, first draw);
   - the region change itself: title card, notice, award, music change (a track load);
   - ground tiles: arrays are built off-thread, but each finished tile makes an `ArrayMesh` and node on the main thread (up to 2 per frame).
2. **Known issue 2, stutter on new weapons.** `weapon.gd` builds guns synchronously: code shapes + `load()` of the scanned glTF + material setup on the first switch to a gun. `_warm_guns()` hides this only for guns already carried, and only spreads the same sync loads over frames. Changing fittings frees all built guns and rebuilds them. First draw of a new gun material = pipeline compile (Godot 4.3).
3. **Load time.** The whole world (all towns, ~185 ruins, ~3,600 resource spots, isles, halls) is raised from the seed every time a world is opened, on the main thread with a frame yield between stages. Nothing is cached between sessions.
4. **Memory.** Everything in the world exists as nodes all the time; only the ground mesh streams. 4.6 GB in the cloud is a strong hint that props and models are kept far beyond what is drawn.
5. **Autosave hitch.** `world_data().duplicate(true)` and `char_data().duplicate(true)` (~600 KB of data) run on the main thread before the worker writes.
6. **Teardown.** Leaving the world floods errors from freed meshes; quitting does not finish in the headless run. Risky for "quit to title then load again".
7. **Engine.** Godot 4.4+ adds ubershaders and pipeline precompilation, which removes most first-use shader stutter, plus monitors that count pipeline compiles. Moving from 4.3 is a larger change than this pass should make on its own; it is listed as a decision for Steve, not done.

## 5. Plan for Phase 2 (instrument and baseline)

- A `perf` debug flag (command line `perf=<file>`, off in normal play) that logs, every frame or second:
  frame time avg/p95/p99/max, hitches > 50 ms with what was happening, static memory, video memory,
  draw calls, nodes/orphans, active foes, ground tiles loaded, tile jobs queued, and load-stage timings.
  GDScript has no garbage collector (reference counting), so "GC pauses" are not measurable as such;
  the hitch log covers the same ground.
- `tools/bench.sh`: a scripted run through the world crossing several lands (fixed seed, fixed route,
  ≥ 5 min) writing a CSV + summary; and `SOAK_MIN=30 tools/bench.sh soak` for leak checks.
  Steve runs the same script on his PC for real frame times (Windows `.bat` + instructions).
- Record the baseline here before any fix.

## 6. Decisions for Steve (later, not now)

- Engine upgrade 4.3 to 4.4+ for ubershaders (fixes a whole class of stutter, but touches every shader and the export templates).
- Whether "initial load ≤ 8 s" means a cold first world or loading a saved world; today both regenerate everything.
