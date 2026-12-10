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
- Baseline on `main` (in progress when this was written; see "Full suite" below for the final count).
  Failures so far: `great`, `patterns`, `dev`, `kin`. `dev` and `kin` were already known (alpha-audit);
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

## Full suite

(to be filled after the run on the branch)

## Open questions

See the "Ask" section in `AUDIT.md` and the decision put to Steve in the thread. Licences: `ASSETS_LICENSES.md`.

## Bible edits

None yet.
