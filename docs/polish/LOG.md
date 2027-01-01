# Polish log

Branch `claude/project-thread-f9ar84`, from `main` @ d29ab4f (after PR 19). Not pushed. Newest at the bottom
of each section. `AUDIT.md` holds the ranked problems and the order of work.

## Setup and baseline (2026-12-10)

- Godot **4.3-stable** (`project.godot`, Forward+), GDScript. Co-op is host-authoritative ENet (`net.gd`:
  `call_shared` → host `_call_req` → broadcast `_call`). Tests: `tools/test.sh` (233 headless checks, each a
  `debug_*` call in a fresh save folder, grepped for its line; any SCRIPT ERROR fails), `tools/alpha_tests.sh`,
  the road bot, the soak test, save fixtures. Nothing replaced; checks are only added.
- In this cloud container each Godot needs ~4.7 GB, so only two checks run side by side (a third is killed).
  A full run takes about 2.5 hours on two runners.
- **Main needs import files that it never committed.** A clean checkout of `main` fails nearly every check
  (`No loader found for res://assets/models/ruins/ruins_falk.glb`, then a SCRIPT ERROR in `dress.gd:33`):
  62 `.import` files (kulshedra, nykur, gargoyle, ruins_falk, some audio) exist only as untracked files. The
  baseline was run on a worktree of `main` with those files copied in. Worth committing them on main.
- Baseline on `main`: 108 of 233 checks run before it was stopped in favour of the branch run (failures
  on the branch are then re-run on `main`). Failed on main: `great`, `patterns`, `steppe`, `hitbox`, `inn`,
  `dev`, `kin`; `update` and `ghosts` were lost to memory (a third Godot ran beside them), and `oldsaves`
  was skipped by a resume off by one. The 0.37 handover lists hitbox, inn, crouch, hudfit and hands as known
  failures on main, and wings, scanfoes, wind and coals as flaky under load. `dev` and `kin` were already known (alpha-audit);
  `great` and `patterns` pass on this branch and appear to fail under load.

## Changes

### 1. Audit (d567339)
`docs/polish/AUDIT.md` and the four inventories in `docs/polish/inventory/`.

### 2. A lost find can be found again; a joiner sees the fight under way (d343e75)
- **Why:** a tale whose step asks you to hand over an item had no way back if the item was sold, dropped or
  lost: the crate it came from was empty and the step could never finish (stuck state, AUDIT 2.1).
- **What:** when a talk, choose or deliver step wants an item that an earlier recover step found in a crate,
  opening that crate gives it again (once a day). At the talk step, "I've lost it." marks the crate on the map.
- **Co-op (AUDIT 1.2):** someone joining mid-vigil, mid-bowl-vigil or during a great one's night got no fight
  state and saw nothing until the next broadcast. The host now sends the fights under way to the joiner.
- **Tests:** `lostfind` (pass), `joinfight` (`tools/joinfight_test.sh`, host plus joiner: **not yet run to
  the end**, the container ran out of memory alongside the baseline; to be run before the next commit).

### 3. What a tale waits for is never lost to the dust (bf669dd)
- **Why:** dropped satchels age out after `SATCHEL_DAYS`. A herald's satchel, or any satchel holding an item a
  live tale wants, could vanish and strand the tale (AUDIT 2.2).
- **What:** satchels holding a wanted item don't age out; the herald's satchel is placed with `keep`.
- **Tests:** `questsatchel` (new, pass), `satchelage` (pass).

### 4. The people's daily work can be let go (802944b)
- **Why:** errands could not be dropped, so a stuck or unwanted one sat in the journal and the compass for good.
- **What:** "Let it go" (press twice) in the journal for non-main, non-story tales; host-run, shared to all.
  Main and story tales can't be dropped.
- **Tests:** `qdrop` (new, pass).

### 5. Springs and spits are gathered before they come (a3c53dc)
- **Why (AUDIT 3.1):** brute charges, rusher/spider/lurker leaps and spitter/elite spits started on the same
  frame they were chosen, with no tell. Damage felt random.
- **What:** charges gather for 0.7 s with a ground lane mark (14 m) and a fixed direction, so a sidestep
  dodges; leaps gather 0.32 s; spits gather 0.5 s (spitter) / 0.65 s (elite) with three rising notes. Gathers
  are shorter on harder settings (`difficulty_scale("speed")`) and follow the existing wind-up rule
  (`WRules.windup()`). A stagger cancels a gather. Clients hear the tell when the synced wind flag rises.
- **Tests:** `tells` (new, pass: `charge=0.69 lane=true spared=true struck=true leap=0.31 spit=0.49
  gathered=1`). `combat knock foes patterns wings minds great boxcat` pass after the change.
- **Note:** this commit and the two before it were made after the checks they touch, not a full-suite run.
  The full suite on the branch is run below.

### 6. Gun feel
- **Why (AUDIT 4.1-4.3):** impacts were quiet under the shots (-9 dB); heavy single shots had no weight on a
  hit; automatic fire climbed without a cap (the minigun reached about 68 degrees a second), the same for
  every gun.
- **What:** impact sounds at -4 dB (-2 dB on metal); a short hit-stop for heavy guns when a round lands in a
  body (sniper and hand cannon 34 ms, revolver/shotgun/carbine 25 ms, autoshotgun 17 ms; x1.5 on a kill),
  never for light or automatic guns; auto climb capped (`CLIMB_MAX` 1.2) and scaled by each gun's kick.
- **Tests:** `gunfeel` (new, pass: sniper 34 ms, revolver 25 ms, machine gun and SMG none, kill 51 ms, climb
  capped, minigun climbs less a round than the machine gun). The first version fired real shots at a foe;
  shot spread made it pass or fail by chance, so the stop is given the struck foe directly and the firing
  path is covered by `recoil`/`practice`. `recoil sway blade practice combat knock foes` pass.

### 7. Foes: kill voice, last cries, struck bodies
- **Why (AUDIT 3.3, 3.4):** Brelm spoke a line over every kill, so the 20 lines repeated within a fight;
  every foe died with the same two sounds; human-shaped foes (the Unlit, the hollow, knights) never showed a
  hit, because their way of moving let the flash fade without showing it and their head (which carries the
  flash) is hidden; plate made a sound but no sparks; with blood off a hit showed nothing.
- **What:** kill lines never within 20 s and, inside a minute, only every fifth kill (a lone kill after a
  quiet spell is still spoken over); no line repeats within eight. Each kind has a last cry from the existing
  creature sounds (`LAST_CRY`). Body-built foes flash over the whole body (a kin's tint comes back after);
  plate and guard throw sparks; with blood off a blow raises a puff of dust.
- **Tests:** `killvoice` and `struck` (new, pass); `access` (which speaks a line directly) passes.

### 8. Co-op: sized for those near, fair nights, own compass, the road pays those away
- **Why (AUDIT 1.2-1.4):** foe health and roadside events counted the whole fellowship wherever they stood (two
  at a ruin met foes made for six); night waves served players in a fixed order against one cap (the host
  first, a far friend could get nothing); anyone taking up a tale moved everyone's compass; step gifts (the old
  oil) and tale-end rewards went only to those online at that moment.
- **What:** `WCrowd.hp_near` (120 m) for common foes and `scale_near` (360 m) for roadside events; great
  ones still count everyone. Night waves rotate who is served first. A friend's tale moves your compass only
  if you follow nothing live. Each character keeps `paid` (per main and told tale, the stages it was paid);
  on its next visit the rest is paid with a note. Errands are never back-paid (economy unchanged); a new
  character, or a save from before this, is reckoned from now (no flood of old rewards).
- **Tests:** `crowdnear`, `owed` (new, pass); `crowd` passes.

### 9. Foes come back out of sight; hunters follow further (AUDIT 3.2, the small part)
- A walled-off foe was put 7-14 m from a *random* player, in view. Now behind the one it hunted (fallback:
  near them). A hunting foe is let go at 140 m (was 90 m for all); calm ones still at 90 m. Real pathfinding
  is still a decision for Steve.
- **Tests:** `rescue` (new, pass).

### 10. Roadmap handover and squatter salvage
- 0.37 was released from the roadmap thread; its open items moved here. Main (0.37) merged into the branch
  with no conflicts.
- Review 3's last open fix: a fed squatter names a salvage heap at the nearest other ruin (world flags
  `salvtip_`/`salvage_`, shown in What Now, 8-12 scrap once). **Tests:** `salvage` (new, pass); `beasts5`
  and `nights11` pass.
- Wiki: Combat, Places, Playing-Together, Tales edited by hand (`tools/wiki.gd` not run).

### 11. The quest bot (AUDIT section 8)
- **What:** `world/questbot.gd` (WQuestBot) and `debug_questbot`. It takes up the main road, every told tale and
  one errand of each kind, and plays each step as a player would: goes to the step's place, opens its chest
  through the host (`_rq_open`) and takes the thing out, speaks the line offered, kills where kills count,
  burns the nest, keeps the night until dawn. Things it cannot do as a player does are done by the game's own
  host call and counted as **stood in** (23 steps: a beacon lit for the main road, the shores, a herald's
  fall, a piece made at a bench, a bowl trial). It fails on any stuck tale, and on budgets.
- **Feel numbers** (estimates: distance at 5.8 m/s plus fixed costs per kind of step, the road bot's model):
  tale duration p50/p90, share of time walking, time between rewards, longest run of one verb, tales that
  share their exact step shape. **Co-op:** `tools/qbot_coop.sh` runs it on a host with a friend joined; after
  each tale the host asks the friend what they see (stage, state) and counts disagreements.
- **First results (solo / with a friend):** 62 tales played, 1 absent in that world (way2), **0 stuck, 0
  disagreements**. p50 5 min, p90 20/25 min, walk p50 56/59%, gap p90 19/25 min. Worst walking: the herald
  tales (keeper_steppe 20 km, keeper_sun 14 km, 96-97% walking: the hand-in is across the sea at
  Gallowmere). 43 of 62 tales share their exact step shape with another (the repeat count to bring down).
- **A bot mistake, not a game bug:** the first run reported 28 stuck tales. The bot's own pack filled over 60
  tales and took nothing more in; it now starts each tale with an empty pack.
- **Budgets** (`QBOT_BUDGET`): stuck 0, desync 0, p90 35 min, gap p90 30 min, walk p50 65%, same-shape 43.
  **Tests:** `questbot` (3 min) and `qbotcoop` (two Godots, about 9 min) added to `tools/test.sh`; both pass.

### 12. Four of the six isle-fetch tales get a twist (AUDIT section 5, cluster C1a)
- **olives:** the cask is now a choice: Orla, who remembers the ships (reputation), or Marro the Factor, who
  pays coin and says Orla will not thank you.
- **seairon:** something has nested in the hull; burn it out before the iron can be had.
- **moss:** Tamsin makes the first dressing and sends it to Wren on the wall at Cinderwick (a deliver step).
  Wren is "she", per the bible.
- **lens:** after the lens is in, hold Lastlight through the lamp's first night (watch, 6), and hear at dawn
  that a light answered from the water.
- ferry1 (it opens the Lena chain) and coal are left as they are. The herald tales are not touched while
  Steve decides on merging them.
- **Tests:** the quest bot plays all four to the end, solo and with a friend; `tales fartales questmarks
  questfoes isles2` pass.

### 13. "I'm stuck" rules (AUDIT 6)
- It was a free escape from any fight or vigil, with no cooldown. Now: at most once a minute; refused with a
  hunting foe within 30 m or a vigil within 60 m; it leaves a boat seat or the cat first.
- **Tests:** `unstickrules` (new, pass). Leaving the boat seat is not covered by the check.

### 14. A charge that reaches you always lands
- Found while steadying `tells`: a brute's charge struck only if its bite's wait (`_attack_cd`) had run out, so
  now and then it ran straight through a pilgrim in its lane unharmed (older than this pass). It now lands once
  whenever it reaches.
- `tells` was itself wrong 1 run in 4: it spawned the second brute at the pilgrim's height, and on a slope the
  brute fell through its whole charge. It now spawns on the ground. 6 of 6 runs pass. `combat knock foes
  patterns great wings boxcat` pass.

## Full suite (branch, 2026-12-10)

246 checks were run on the branch in two runners, paused and resumed around the quest bot work. Of 245 with a
result: **236 pass, 9 fail**.
- **Fail on main too** (re-run on main @ d29ab4f): `dev`, `kin`, `inn`, `hudfit`, `scanfoes`, `fargear`.
  The 0.37 handover lists inn and hudfit as known failures on main and scanfoes as flaky.
- **`tales`**: failed once in the full run ("way2 unplaced", a world that had no room for it). It then passed
  4 of 4 on the branch and 2 of 2 on main. It depends on the world, and is not caused by this branch.
- **`tells`** (mine): fixed (section 14).
- **`update`**: killed for memory in the full run (the exported game ran beside the other runner). Re-run on its
  own on the final code: **pass**.
- **`oldsaves`**: skipped by the resume; re-run on its own on the final code: **pass** (every save fixture
  loads, so no save is broken).
- Not every check ran on the final code: checks 1-59 and 121-152 ran before sections 11-14. The checks those
  sections touch were re-run after them (listed in each section).

## Open questions

- Waiting on Steve (thread card and message): the GPL jet sound and the sounds with unclear terms; the AI music,
  TTS kill lines, voice and prologue files and OFL fonts; the dev menu for co-op clients (1.6); a client
  request allow-list (1.7); catch-up kit for late joiners (1.8); pathfinding (3.2); merging the herald tales (5).
- The herald tales are the worst for walking (14-20 km, 96-97%: the hand-in is across the sea at Gallowmere).
  Handing in where the tale was given would fix it, but that touches the Lay's beat, so it waits on the merge
  decision.
- 43 of 62 tales share their exact step shape with another: the next cluster work is the far-land pairs.
- Not done yet: world density (AUDIT 6), presentation (7), explosive scaling, head zones and weapon roles (4.4-4.6).

## Bible edits

- 2026-12-10, Gameplay bible tab: added the section "Alpha polish rules (10 December 2026)". It records the
  rules set in this pass: wind-ups on every charge, leap and spit; heavy-gun weight; hits shown on every body;
  sparing kill lines; foes sized for the players near them; your own compass; rewards kept for those away;
  no tale lost for good; foes that don't vanish mid-fight; squatter salvage. These are clarifications, with
  no change to canon.

## 15. Release 0.38.0-alpha (12 December 2026)

- Steve asked for a build and release after PR 22 merged. The version is now 0.38.0-alpha, with NEWS.txt and the wiki Versions page written by hand.
- Before the commit: oldsaves passed (948 s). On its first run, update failed the code and textures cases with "textures fetched" / "can_patch=false". That run was the first export after switching the checkout to the new main, and Godot reimported textures between the two exports it compares, so their parts differed. On a second run with no change, code and textures passed, and whole had already passed on the first run. Nothing in the test was changed.

## 16. Release 0.39.0-alpha (20 December 2026)

- Stefan reported bugs from a playtest and asked for them to be fixed together and released as 0.39. The fixes: a squatter that vanished, pinging shotgun sounds, a wind drone, the pistol's weapon light, a key to store matching items in a chest, and gunshot acoustics (indoors, through walls, suppressed, distance). NEWS.txt and the wiki Versions page were written by hand.
- Before the commit: oldsaves passed (18 fixtures, all=true), and update passed its code, textures and whole cases on the first run.

## 17. Release 0.40.0-alpha (21 December 2026)

- Stefan collected playtest bugs and features for 0.40 in one branch, had a second thread review it, and asked for the release when the fixes were done. The additions: weapon mastery and handling (fire modes, chambered round, wear and jams, shots through cover, lean, Grip-pod), hearing protection, sleep deprivation, darker nights, tougher starter foes. NEWS.txt and the wiki pages were written by hand.
- Before the release: all alpha tests, the co-op test and all three update cases (code, textures, whole) passed. The save test now leaves out what the first tick after a load changes by itself (the pilgrim settling onto the ground, a stage's card).
- Old saves are checked from 0.38 on from now on, at Stefan's word (`FROM=` in tools/oldsave_test.sh checks further back). 0.38 and 0.39 passed, and so did eleven fixtures from 0.17 to 0.31 checked before that.
- Not in it: the rings in the sky (cause unknown), and the techniques planned for mastery ranks 3, 6 and 9.

## 18. Release 0.41.0-alpha (22 December 2026)

- Two threads' work: the mastery techniques (three for each gun, at ranks 3, 6 and 9, in `Arms._learnt` and where each acts), and the towns and the city (PR 29 and PR 30: `world/towns.gd`, `world/city.gd`, `world/cityblock.gd`).
- Found while the two were tested together: the day turns at midnight, so in the small hours the new day's caravan was counted as already in, and after any night spent awake it was never set upon nor paid. A world loaded after a caravan came in paid again. Both fixed, with checks in `alpha_towns`.
- Also fixed: rocket hits now count as practice, and a flinched first shot goes as wide as the crosshair shows.
- Added before the release: the colours (PR 31) and the wider waste (PR 33, `GEN` 5: worlds begun from 0.41 are about 5 km across, older ones keep their size). Frame rate on a real graphics card was not measured, and a new world holds about twice as many resource spots.
- Read through before the release, and fixed: the pit and the night at the wall could not be fought (guns on safe and foes harmless anywhere in a town); a camp from an older world on the city's new ground had houses raised over it and hung off the ground; the night gate held a stranger in till dawn; and `SAVE_FORMAT` is 4, so 0.40 refuses a 0.41 save instead of raising a wide world on the old measure.
- The rings in the sky are still unexplained.

## 19. The rings in the sky (23 December 2026)

- They are drawn on see-through puffs (mist, foe smoke, fire smoke, dust, steam), not on the sky. The engine's proximity fade is `smoothstep` with its first edge above its second, which shaders leave undefined; `LesserSpeeb.soften` had put it on every puff since 0.29. With that one line's clamping taken away on purpose, the software renderer draws the same overlapping black and white arcs as Stefan's screenshot of 20 December. Not seen on a 3070 itself: Stefan's card has to confirm it.
- `soften` now gives `world/soft_puff.gdshader`, with the edges in order and the thickness held from 0 to 1. On the software renderer the picture is the same to the pixel as the engine's own. Five other shaders had `smoothstep` the wrong way round and are put right. `tools/sky_check.sh` looks for both.
- **Correction, 25 December:** this was not the cause. 0.42 has the change above and Stefan's sky still flooded. See the last section.

## 19. Release 0.42.0-alpha (24 December 2026)

- Many threads' work since 0.41 (about 100 commits): death that matters, skills by kind, the Armoury, town kits for every town, town sounds and townsfolk chatter, the UI kit, the folk's textures, tales that teach, night prowlers, vigils, grenades in the pack, Godot 4.6.3 and Jolt.
- Built at Stefan's word so he can bench the raid on the released game (raid passes: PR 70, 79, 89, 100).
- The engine moved from 4.3 to 4.6.3, so packs are now `godot4.6-rtc1`: a 0.41 game finds no pack for itself and fetches the whole game once.
- Before the release: old saves from 0.38 on load; known failures on main (beasts5, coast, tells) are unchanged.

## 20. The flat colours and rings in the sky, found (25 December 2026)

- Stefan's recording of 0.42 shows round sheets of flat yellow, blue, red and cyan, facing the eye and hundreds of metres across. They are particles that are switched off.
- A `CPUParticles3D` that has not yet run draws its whole buffer, and so does one at rest whose `amount` is set. Nothing has been written to that buffer, so a real card draws what was left in its memory. The software renderer has zeros there, so it never showed here.
- `WAir._set_drift` set a new `amount` on the marsh's drifting lights at every border between lands, while they were off. Their shader keeps the particle's own size and did not hold its thickness to 1, so each stray one could cover the sky and flip its colours. With junk put in the buffer, the game's own air node draws the same picture as the recording; the engine does this in 4.3 and in 4.6.3.
- `Game._still_particles` hides every resting `CPUParticles3D` as it enters the tree, the marsh lights keep one `amount`, and `weather_fleck.gdshader` bounds size, colour and thickness. `tools/sky_check.sh` crosses the lands with junk in the buffers and fails if anything shows.
- Rule: never set `amount` on a `CPUParticles3D` at rest. `GPUParticles3D` is safe (checked).
- The junk was put there by hand; what Stefan's card holds in that memory cannot be seen from here.

## 21. Release 0.43.0-alpha (25 December 2026)

- The work since 0.42 (PRs 103 to 120): smelting, ways of building, twenty gun ranks, the code-drawn Ash Stalker, town buildings and their streamed pictures, footsteps, hearing protection, caravans, the UI pass.
- Reviewed before the release. Fixed: town window glass was wound to face the room and so culled from the street; the hearth's smoke column and a spring's steam had been cut to meal times; furnace recipes were hidden with a cookpot or stove near; a turned-down restyle kept what was paid; a way of building on an older save could be lost when the roads grew worse. The Ash Stalker's three (far legs' time, its crowd after a restart, its fall) went in with PR 120.
- Not fixed, minor: Cinderwick's salt sacks use the trim sheet's "cloth" strip, which that town's sheet paints as its eave.
- Checks: 45 picked for what changed (the whole suite takes about five hours, longer than the machine stays up). All pass but `newarms`, which fails the same way at 0.42.0 (its blade numbers are stale), and `foes`, which passed on a second run. `kitstream` now waits for the loader's threads before it looks.
- The raid was not benched with the new stalker against `forms=old`: Stefan chose to release without it.

## 22. Release 0.44.0-alpha (25 December 2026)

- For Stefan's playtest that night. The work since 0.43 (PRs 122 to 142): every foe drawn in code, the foes' voices, darker nights, the towns' day books, farmsteads from the town kits, clear windows up close, the loading screens, the raid's frame work.
- Reviewed for what would spoil a playtest (crashes, saves, co-op): nothing found. PR 142 leaves no reference to the models it removes.
- Checks: about 25 picked for what changed, among them oldsaves, update, the co-op joins, greatraid, sculptform, crowd and nights. Results are in the PR.
- Not measured before the release: the day books' cost and the raid after PR 139 and 142 on Stefan's PC. The last bench: the slowest 1% at 31 fps alone, 46 fps with a co-op guest.
- Known on main: `kin` expects 37 kin and more have been added; `newarms` has stale blade numbers.

## 23. Release 0.45.0-alpha (26 December 2026)

- The work since 0.44 (PRs 143 to 182), with stage 1 of the recorded voices in their own update parts (PR 157).
- Checks on main with PRs 175 and 176: oldsaves, update (with the voice parts), figjoin, dropin, hostleave, joinfight, festcoop, alpha ears, daybook, residents, speechtext, voices, festivals, ale, storeys, smelt, lamphorse, simshots, sculptform, crowd, crowdnear, greatraid, greattown, heskcrowd, heskstair, lands, landways, townkit: all pass (daybook passed alone, with a longer time limit).

## 24. Release 0.46.0-alpha (26 December 2026)

- PRs 184 to 194, held at Stefan's word until the raid fix (194), the town clipping (191) and the bullet impacts (192) were in.
- Checks on main: oldsaves, update, figjoin, dropin, hostleave, joinfight, festcoop, combat, foes, greatraid (alone), sculptform, crowd, crowdnear, simshots, heskcrowd, doorwalk, towndoors, townclip, folkclip, pouch, lands: all pass.
- Not benched on Stefan's PC before the release: the raid after PR 194.

## 25. Release 0.47.0-alpha (26 December 2026)

- PRs 196 to 199: rockets, grenades, mines and the gunship with code-made blasts, seven audio profiles, cheaper posing of drawn foes (197) and far townsfolk (198).
- Checks on main: oldsaves, update, figjoin, dropin, hostleave, joinfight, festcoop, greatraid, sculptform, crowd, drawcount, rocketdrop, blasts, audioprofile, ballistics, simshots, combat: all pass. combat failed once (no wind-up in its first 40 frames) beside the updater check and passed twice alone.
- Not tried before the release: the gunship and blasts in a playing window or over the network.

## 26. Release 0.48.0-alpha (26 December 2026)

- PRs 201 to 216: the updater on Godot 4.6 (210), foe and beast anatomy, wound care, limp falls, blood and hurt townsfolk (212), the shooting range (214), hearing that tires (206), the flamethrower (209), the six review parts and their follow-ups (201 to 205, 208, 211, 213, 215), and signed releases with Stefan's key (216).
- Save fixtures made for 0.48.0 and for 0.47.0, which had gone without one.
- Checks on the release branch: oldsaves (0.47 and 0.48 included), newersave, deleteworld, settingsnull, update, figjoin, dropin, hostleave, joinfight, festcoop, woundcoop, link, listings, coast, hudfit, uicost, greatraid, sculptform, crowd, range, anatomy, wounds, limp, blood, stain, bile, raidhurt, gateknock, nestlook, flamer, foes, simshots, ballistics, rocketdrop: all pass. wounds, limp and woundcoop failed once beside another runner and passed alone. combat fails (`wind frames=0`) as it does on main. After the key (216) and the cross-part review (215) were merged in: update, oldsaves and the co-op joins again.
- Not benched on Stefan's PC before the release (Stefan's choice): the raid after the anatomy work.


## 27. Release 0.49.0-alpha (27 December 2026)

- PRs 218 to 233: the Rag-Bag airship and painted boats and machines, finer anatomy (the brain, the spine's levels, gut shots) and limp falls, wounds heard and spoken, foes that fight with their heads and beasts by their nature, the Hearthless, weave armour and armour you can see, foe looks and guns of their own, smoother raids, and each land its own hours and stone (233).
- Save fixture made for 0.49.0.
- Checks on the release branch: oldsaves (0.47 to 0.49), update (all five parts), newersave, settingsnull, deleteworld, figjoin, dropin, hostleave, ragbag: all pass. ragbag failed once beside the update check (a dry Rag-Bag had not sunk a metre in its three seconds) and passed alone, as it does on main before 233.
- Not benched on Stefan's PC before the release: the lands' wind-cut stones and painted rocks.

## 28. Release 0.50.0-alpha (28 December 2026)

- PRs 235 to 266: settler towns (name a base, a hamlet, a village with its Watch-fire, farmers, guards and traders), ten new base pieces and mending, the Guild Post and the post box, bandits who see to their wounded, use the road's cover, break and can be spared (and the spared one's return), cover by what it is made of and the waste's leavings, townsfolk news, each land's own sound, rain by land, and the sculpted townsfolk pilot (off by default).
- Voices: the last 16 wound and fear lines and 26 named people's lines recorded since the last upload; all 5,222 current clips are in.
- Save fixture made for 0.50.0. The wiki gains the Guild Post, and Versions the entries PRs 251, 260 and 265 had left out.
- Checks on the release branch: oldsaves (0.38 to 0.50), update (code, textures, whole, old, forged; the voice parts all fetched), newersave, settingsnull, deleteworld, figjoin, dropin, hostleave, voices, wounds, lostvoice, and the 39 checks of PRs 249 to 266: all pass. wearfit, sparedcoop and update whole were killed once for lack of memory beside other runs and passed alone. The update voices case reads 0/20 without the fake clips it is meant to run with; every voice part was fetched.
- Not tried before the release: PRs 251 to 266 by hand, the land sounds on real speakers, the raid bench and the Townsfolk Benchmark.

## 29. The first hour, played from the title (1 January 2027)

- Played from the title screen as a new player with `tools/first_hour.sh` (real clicks, keys and pad buttons under Xvfb, Forward+ on the software Vulkan driver; a screenshot per beat). About 20 minutes a run here, at 1 to 3 frames a second.
- The worst thing a new player saw: a dark cloud over the crosshair for the first seconds. `_warm_up` draws a blast, a flame, a burst and a ring 5 m before the eye so their shaders compile under the loading screen, but the blast's smoke lives 2.2 s and the screen lifts 0.4 s after the world is raised. What it lays down is now freed two frames after it is drawn. On the software renderer the game runs so slowly that the cloud stayed for most of a minute, which is how it was found.
- Fixed beside it: the land's name (grey, no shadow) was lost against the sky; the loading verse and the narration left one word alone on their last line; two loading pictures had a beacon's floating name baked in (painted out); Maud's name hung over her face at speaking distance; the Trades card (red, an alarm's style) covered the talk window on the first word with her and stayed over the map after; with a pad, the keys row and several lines named K for the Skills, which no pad button opened (now on the Back wheel); the guide's map step spoke of right clicks on a pad. Two title stills with placeholder shapes in them are gone.
- Not changed (other threads own them): the pack, journal, map and trade screens, foe bodies and fight AI.
