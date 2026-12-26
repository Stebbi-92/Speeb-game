# Review part 2: saves and core stability

Part 2 of the full code review (plan: the "Brelm full code review plan" Doc). Scope: `scripts/game.gd`,
`main.gd`, `level.gd`, `player.gd`, the save code in `world/wasteland.gd`, `world/inventory.gd`, and the
old-save tests. Reviewed at `main` @ cb4b11b (0.46.0).

Severity: **crash** (script error or lost save), **exploit**, **wrong** (works, but not as meant), **rough**
(clumsy, noisy or fragile, no harm yet).

## What was checked and holds

These were read closely and tested, and need no change:

- **Crash-safe writing** (`scripts/game.gd:490` `write_safe`, `:508` `save_texts`, `:522` `set_aside_damaged`).
  Text goes to `.tmp`, is read back and checked, the old save becomes `.bak`, then `.tmp` is moved into place.
  Every point the game could stop at leaves a readable copy: before the renames the save is whole; between
  them the finished `.tmp` is read before the `.bak`. A failed read-back (a full disk) removes the `.tmp` and
  keeps the old save. A rename refused on Windows leaves the `.tmp`, which the next write replaces. The
  `damaged` test covers the in-between case.
- **Newer or too-old saves** (`world/wasteland.gd:244` `save_unfit`). They are moved aside whole, never
  half-loaded. See R1 for one thing to decide here.
- **Autosave on a worker thread** (`world/wasteland.gd:11374` `save_all`). The data is deep-copied on the
  main thread first; every other writer of the pilgrim's file (`save_char_now`, the fall) waits for a
  save still being written; `_exit_tree` waits too. The `bgsave` test covers it.
- **Leaving during a fall** cannot keep both the pack and the satchel: the emptied pack is written at once.
- **Pack size on load**: `apply_char` grows the pack from the skills before the items are put back, so
  Deep Pockets places are kept. (Pack-Cat's were not: finding 7.)
- **Old saves**: worlds, pilgrims and settings from 0.38, 0.39, 0.40 and 0.41 load with nothing lost
  (`tools/oldsave_test.sh`, 4 of 4).
- **Level switching** (`scripts/main.gd:194` `_swap`): the old level is freed before the new one is added,
  and its `_exit_tree` saves the waste, so going to the title or quitting from the menu keeps the world.
  `get_tree().quit()` frees the tree, which runs the same `_exit_tree`.
- **Pause**: in a fellowship the menu never pauses the tree (the world goes on); alone it does, and
  `show_title` and `start_level` unpause.

## Findings and fixes

| # | Where | How bad | What was wrong | Done |
|---|---|---|---|---|
| 1 | `scripts/game.gd:664` `load_save` | crash | Any value of the wrong kind in `brelm.save` stopped the load with a script error at that line: `int(null)`, `float(null)` and `bool(null)` are errors in Godot 4. Everything after that line stayed at its default, and the next `Game.save()` wrote the defaults over the real settings, profile level, binds and stats (two saves later the `.bak` is gone too). The easiest way to get such a value: `JSON.stringify` writes a NaN float as `null`. | Fixed: every value is read through `as_int`, `as_float`, `as_bool` and `as_list`, which give the default for a missing or wrong-kind value. Binds that are not numbers are dropped, not turned into key 0. New test `settingsnull`. |
| 2 | `world/wasteland.gd:11235` `set_world_name` | wrong | `names.json` (every world's name) was written straight over itself, so a crash or power cut mid-write lost all the names. | Fixed: written with `write_safe` and read with `save_texts`, like the saves. |
| 3 | `world/wasteland.gd:10490` `_perish` | exploit (small) | On a fall, the pack is kept at once with full health. Waking gives 40% (`WFalls.WAKE_HP`) and at least 10 food and rest. Quitting during the five-second countdown and loading again woke you with full health. | Fixed: the early save keeps what waking gives: 40% health, food and rest at least 10. |
| 4 | `world/wasteland.gd:8406` `safe_keep_pos`, `:11178` `apply_char` | crash (save stuck) | If the physics ever threw the body to a non-finite position, it was saved as it was, and every load put the pilgrim back in nowhere. | Fixed: a non-finite position is never kept (the last safe spot or the respawn point is kept instead), and one in an older save is not used on load. |
| 5 | `world/gun_icons.gd:125` `_finish` | rough | Every headless run printed `Parameter "t" is null` twice: it asked the dummy renderer for a picture. This is noise in every test log, and it hides real errors. | Fixed: headless runs skip the read and use the blank picture they already got. |
| 6 | `assets/audio/coins_1.ogg.import`, `coins_2.ogg.import` | rough | Two `.import` files were committed without their `.ogg` (PR 99). `prefetch_sounds` and `takes_of` find them, try to load them, and print six engine errors on every boot. Nothing plays "coins". | Not changed: `assets/` sound files are in flight for the gun-sound work. Recommend deleting both files once it lands (R4). |
| 7 | `world/wasteland.gd` `apply_char`, `world/skills.gd:653` `pack_size` | crash (items lost) | **A Pack-Cat pilgrim lost whatever was in the cat's 8 places on every load.** `pack_size()` counts those places only while `cat` is set. `apply_char` lets the cat go, and it is placed a moment later in `_cat_tick`, so when the pack is filled it has 24 + 4 × Deep Pockets places, and `Inventory.from_data` drops the rest. Placing the cat did not call `_apply_skills` either, so the places came back empty only at the next skill, meal or brew change. | Fixed: before filling the pack, `apply_char` grows it to the saved size (up to what Pack-Cat can give; the pack never shrinks in play either). Placing a saved cat now runs `_apply_skills`. New test `packcatload`. |
| 8 | `world/wasteland.gd` `apply_char` | wrong | The pilgrim's figures (`_apply_skills`) were worked out on load before the held shrine power was read. With the Eye power held, gun damage after a load was missing the Eye's +20% until something else changed the figures. | Fixed: `_apply_skills` runs again once the power is known. |
| 9 | `tools/fixtures/saves/` | wrong | There were no save fixtures after 0.41. `save_fixtures.sh` says to run it after each release, but 0.42 to 0.46 were never added, so `oldsave_test.sh` did not check five releases of saves. | Fixed: fixtures made from the 0.42.0 to 0.46.0 tags with the existing script and added (results in the PR). |

## Recommendations for Stefan

These change what the player sees or how the game behaves, so they are not in the PR.

- **R1. Opening a world saved by a newer Brelm starts a new world in its slot.** (`world/wasteland.gd:204`.)
  The newer save is moved to `world_1.dat.v5` and a fresh world begins and is saved as `world_1.dat`. After
  updating again, the player finds the fresh world, not theirs. Their world is only in a file the game never
  opens again. This could happen after a rollback, or on a machine with two installs. Recommendation: refuse to
  open that slot with the "made by a newer Brelm" line, and begin nothing. Or, when a newer Brelm finds a
  `.vN` file of its own format beside a younger world, offer to put it back.
- **R2. Saving from the crash notification.** (`world/wasteland.gd:11442`.) `NOTIFICATION_CRASH` runs
  `save_all()` from inside the engine's crash handler. The file cannot be damaged (`write_safe`), but the
  world being written may be half-changed. If a background save is running, `_save_wait` waits on a worker
  thread inside the crash handler, which can hang the dying game instead of letting it close. Recommendation:
  drop `NOTIFICATION_CRASH` from that list and keep the last autosave (at most `autosave_min` old, plus the
  pack saves on every trade and fall).
- **R3. Deleting a world leaves its pilgrims behind.** (`scripts/title.gd:474` `_delete_world`, part 6's
  file.) The world's `char_<uid>.dat` files (about 0.5 MB each) stay in `user://wasteland/` for good, and
  nothing can reach them. Recommendation: read the world's `uid` first and delete `char_<uid>*.dat` with it,
  since the prompt already says "for good".
- **R4. Delete the two orphan `coins_*.ogg.import` files** once the gun-sound work has landed (finding 6).
- **R5. Make the save fixtures part of cutting a release.** Add `bash tools/save_fixtures.sh <new tag>` to
  `tools/release.sh` (or its checklist), so finding 9 cannot happen again.

## For other parts

- **Part 1 (network):** `apply_world` also runs on a joiner with the host's data. It indexes `d.pieces[pid]`,
  `d.satchels[sid]` and `d.mined[id]` as arrays of a set length without checking, so a hostile or broken host
  can crash a joiner with a malformed world. A save on disk is the player's own, so this matters only for the
  network path.
- **Part 6 (UI):** R3 is in `title.gd`.
