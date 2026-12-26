# Review, cross-part pass

The last step of the review plan: the six findings files read together, on `main` @ 8328e14 (0.47 code with
PRs 201 to 214). It checks that every "For other parts" note was picked up, fixes what fell between parts, and
lists what is left for Stefan.

## The handoffs

| From → to | Note | Where it stands |
| --- | --- | --- |
| 1 → 5 | `_rq_qadvance` moves any quest for any peer | Done on main: steps the host counts itself (kills, nests, fires, trials, choices) are refused from a joiner; the rest are a joiner's own sighting by design. |
| 5 → 1 | `_w_beacon_out` any peer may send | On the joiner allow-list (`JOINER_W`, PR 213), as Ruth's put-out is a pilgrim's own deed. |
| 6 → 1 | LAN listings unchecked | Done in PR 213 (`Net.clean_listing`, check `listings`). |
| 2 → 6 | Sounds on Master | Done in PR 204 and PR 208. |
| 3 → 1 | `harm_arm` lost over the network | Done in PR 201. |
| 2 → 1 | `apply_world` on a joiner indexes the host's arrays unchecked: a broken or hostile host crashes the joiner | **Fixed here** (A). |
| 1 → 2 | `Game.write_safe` writes wherever it is told | **Fixed here** (B). |
| 3 → 1 | `Companion.pose` takes a pose as sent | **Fixed here** (C). |
| 4 → 3 | The thief's "unrob" drops what a full pack cannot hold | **Fixed here** (D). |
| 2 → 3, 5 | `reach` alpha test fails on main | **Fixed here** (E), a test fault. `prowl` passes on main now. |
| 5 → 3 | `debug_wanted` flaky (a Cinderwick champion in the marsh) | **Fixed here** (F). |
| 5 → 6 | `gun_icons.gd:125` "Parameter t is null" in headless runs | Not seen in any run on this main (it went with the icon work in PR 208). Nothing to do. |
| 4 → 1 | `_rq_unbuild` (and build, move, restyle) take any piece for any peer, with no check of reach or whose base it is | Done here, reach only, as Stefan chose (R1). |
| 4 → 1 | `stock_pay` on a joiner makes the thing before the host takes the goods | Still open: a rare race between two pilgrims at one chest, harmless among friends. |
| 6 → foes | First spawn of each foe kind costs 25 to 38 ms | Done here (R3). |
| 3 → 2 | A dodge turns aside bile, steam and fire underfoot | Already part 3's R7, Stefan's call. |

## Fixed here

| # | Where | How bad | What was wrong | Done |
| --- | --- | --- | --- | --- |
| A | `world/wasteland.gd` `apply_world` | crash (co-op) | The joiner reads `mined`, `pieces` and `satchels` from the host as arrays of a set length and shape, with no check. A host on a broken or changed copy could stop a joiner's world from loading. | An entry of the wrong shape is passed over. Saves and good hosts read exactly as before. |
| B | `scripts/game.gd` `write_safe` | hardening | Every save, the settings, the world names and the server's bans go through it, and it wrote any path it was given. The one network path into it (a pilgrim's uid) was closed in PR 201, but nothing stopped the next one. | Refuses any path outside Brelm's own data folder, or with `..` in it, and says so in the log. |
| C | `scripts/companion.gd` `pose` | crash (co-op) | A friend's pose is taken from the network into typed fields. A word of the wrong kind (a string for the position) was a script error on every machine that saw it, 20 times a second. | The first seven words are checked for their kind and for being finite numbers; a pose that fails is dropped and the last good one stays. |
| D | `world/wasteland.gd` "unrob" | bug | Slaying a thief gave the stolen rounds back with `inv.add` and dropped what did not fit. With a full pack they were lost. | Goes through `give()`, which leaves what does not fit on the ground, as everything else given does. |
| E | `world/alpha_tests.gd` `alpha_reach` | test | The test's pilgrim stood in the campfire it had just built and burned to death during the snug sleep (`fire_pool.scorch`), so the last check found them fallen and no dusk mark. Not a game bug: a sleeping pilgrim is only in a fire if they lay down in it. | The pilgrim is kept from harm after the broken-sleep checks, which are the only ones that look at rest. |
| F | `world/wanted.gd` `_walk_spots` | wrong | A walking named one's spots were drawn near ruins of the town's land, but the step off the ruin was checked loosely, so a ruin by a land's edge could put the named one in the next land (the notice said the ash plains, the foe stood in the marsh). | The step is checked strictly, as a standing one's is. Notices already posted are saved and do not move. |

## Stefan's choices, 26 December, done here

- **R1, reach check only.** The host builds, moves, restyles, raises or takes down a piece at a joiner's word only
  when that joiner stands within 14 m of it (`WBuilder.within_ask`, `ASK_REACH`: the 9 m build reach, with room for a
  piece's size, a storey or two up and a pose a moment old). A move must be in reach at both ends. What was paid
  comes back when it is refused. The host's own asks, and play alone, are not checked. Anyone may still change any
  piece close by, so shared bases work as before.
- **R2, the host times the race.** Turning the glass sends `_rq_fest_start`; the host starts its own clock for that
  runner, and the finish is timed from it (`WFestivals.start_run`, `do`). The runner's own time is no longer used.
  A finish with no start heard (a rejoin mid-run) is not counted, and the runner may run again.
- **R3, foes warmed at load.** `warm_foes` makes each kind of foe once, far overhead, silent and known to no one
  else: the kinds of the land the pilgrim wakes in while the world opens, then one more kind every 3 s while no foe
  stands within 90 m, until all 71 are made. Measured here (`debug_spawncost`, the spawn call alone): a cold first
  spawn's worst 27 ms (median 3.6 ms), a warmed one's worst 5.7 ms (median 2.3 ms). The load is not made longer:
  the first kinds are made over the first frames under the opening fade, the rest in quiet moments. Each of those
  costs this machine about one 25 ms frame, at a time when nothing is fighting.
- While checking it: a form freed within 0.4 s of being made left a timer whose lambda logged "Lambda capture was
  freed" (`enemy.gd` `_ready`). It is a bound call now, which is simply dropped.

## Still open

Combat R1 to R7, crafting R1 to R4, network R4 to R6, and the quest road's 6th to 9th fire targets. Each part's
file has the numbers.

## Tests

Headless, Godot 4.6.3, on this branch:

| Check | Covers | Result |
| --- | --- | --- |
| `alpha_tests.sh` reach | E | pass (failed on main: `dusk_mark ok=false []`) |
| `alpha_tests.sh` prowl | (part 2's note) | pass on main and here |
| `wanted` (2 runs, fresh seeds), `wanted11` | F | pass |
| `coop_test.sh`: snapshot, kick, foe gunfire | A, C (a joiner takes the host's world and sees the host's pose) | pass |
| `bgsave`, `settingsnull`, `deleteworld`, `newersave`, `oldsaves` | B (every save and settings write goes through `write_safe`) | pass |

| `build`, `tiers`, `buildstyles`, `econfix` | R1 (the host's own asks pass as before) | pass |
| `festivals`, `fest_coop.sh` | R2 (the guest's run is timed by the host and counted, and the prize paid) | pass |
| `spawncost` (new) | R3 | pass: cold worst 27,303 µs, warmed worst 5,721 µs |
| `coop_test.sh` again after R1 to R3 | | pass |

No check drives a joiner's building over the network, so R1's refusal is checked by reading only. D has no check of its own: the thief test (`debug_combat` family) gives back into an empty pack, where nothing changes.
