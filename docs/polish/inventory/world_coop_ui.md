# Brelm inventory: open world, co-op, UI/onboarding (polish pass)

Read-only research on the repo at /home/user/speeb-game (Godot 4.3, GDScript). This builds on `docs/alpha-audit.md`
(performance, stability) and does not repeat it. All paths are repo-relative; `file:line` refers to the tree as read.
The only things I ran were two existing headless checks (`debug_density` and `debug_roadwalk`, in temporary data dirs).
No repo file was changed.

---

## Top 12 problems, ranked by player impact

| # | Problem | Where | Why it matters |
|---|---|---|---|
| 1 | **A player who joins mid-vigil, mid-great-raid, during a bowl vigil or during the finale gets none of that state.** `world_data()` has no `vigils`, `fronts`, `great`, bowl-vigil or finale keys, and `_rq_hello` only catches the joiner up on boats, events and the open-sea event. | `world/wasteland.gd:10787-10806` (`_rq_hello`), `world_data` at `10890+`, `_w_vigil` at `2555` | The joiner sees a cold bowl with no flame, no timer and no banner while the others fight waves. `_w_vigil_end` arrives later "from nowhere". Co-op drop-in is the main use case. |
| 2 | **When the host leaves, everyone is sent to the title, and anything paid into a running vigil is lost.** There is no host migration. `vigils` and `vigil_paid` are host-only and never saved. A refund goes by `call_peer` to the payer, who may already have left. | `scripts/net.gd:394-395`; `world/wasteland.gd:2458`, `2468`, `6843-6846`; `world/wasteland.gd:2446` (oil taken on the client before the request) | Beacon oil takes a long crafting chain to make (2 lamp oil, 10 salt, 4 ash-bloom). If the host quits or crashes mid-vigil, or the payer drops, the oil is gone for good. This is the most painful "lost progress" case in co-op. |
| 3 | **The hidden playtest menu (Ctrl+F8) is in the shipped game for every player, co-op clients included.** It gives no-harm god mode, a full kit, every weapon, ammo and teleport. Only time, weather and foes are limited to the host. | `world/wui.gd:586`, `world/wui.gd:3800-3842`, `world/devmenu.gd:26-27`, `199-215` | Anyone can cheat on a public or dedicated server. A player who finds it by accident can skip the whole progression. It is not gated on a debug build or a command-line flag. |
| 4 | **A client can ask the host to broadcast almost any world change** (a deny-list, not an allow-list). `_call_req` passes on any `_rq_*`/`_w_*`/`_drop`... method not in `HOST_ONLY` (213 such methods in wasteland.gd). That includes `_w_vigil_end` (light any beacon), `_w_boss_down`, `_w_flag`, `_w_quest`, `_w_dawn`, `_w_clock` and `_w_vault_done`. Clients also roll their own kill loot and send the item list (`_rq_satchel`). `_rq_qadvance` advances any quest with no check. | `scripts/net.gd:697-717`; `world/wasteland.gd:9783-9787` -> `7503`; `world/wasteland.gd:11366`; `world/quests.gd:1397` | One modded or buggy client can wreck a shared or persistent world. With honest clients it works, but nothing contains a bug either. |
| 5 | **There is no catch-up for a gap in level.** Foes scale only by land tier (distance and biome) and by fellowship size. A character belongs to one world (`char_<uid>.dat`), so a newcomer starts at level 1. `drop_in_kit` stops at 6 beacons and tier-2 guns. XP is not shared, apart from a 40 m "assist". | `world/wasteland.gd:5043-5051` (`tier_at`), `5329-5340` (`spawn_at`), `11144`, `11161-11225`, `9849-9853`; `world/skills.gd` (levels to 42) | A friend who joins a late world (danger 4-5, foe HP x3-3.6) is close to useless for hours. Nothing scales foes down for them, and there is no shared-XP option. |
| 6 | **Crowd scaling counts the whole fellowship, wherever they are.** `WCrowd.hp` and `WCrowd.boss` use `count()` (all targets). So two players 2 km apart each face foes with more HP, and a boss fought alone gets +35% per absent friend. Night waves share one global cap, and targets are served in order with the host first. Once the cap is reached, players further down the list get nothing. | `world/crowd.gd:17-24`, `72-77`; `world/wasteland.gd:5338`, `5036`; `scripts/enemy.gd:521`; `world/wasteland.gd:9352-9366` | Split groups (common in an open world) get spongy foes and uneven nights. Vigil waves already use `scale_near` (`6809`), so the right pattern exists; it is just not applied everywhere. |
| 7 | **There is no pathfinding (no NavigationRegion or NavigationAgent anywhere).** Foes walk straight at their target and hop over walls. A foe that has had no line of sight to any player for 10 s (6 s for elites) teleports to a free spot 7-14 m from a *randomly chosen* player (`focus_pos`). | `scripts/enemy.gd:822-824`, `1080-1088`, `3713`, `3778`; `scripts/enemy.gd:2696-2713`; `scripts/level.gd:456-483`, `2190-2194` | In hills and dunes, foes that lose sight pop in beside you. In co-op, a foe chasing A can blink next to B far away. This reads as cheating spawns. |
| 8 | **Quests: whatever anyone takes up overrides everyone's compass, and step rewards go only to those online at that moment.** `_w_taken` sets `quests.tracked` for every peer, and a late joiner copies the host's choice. `step_done` gives `give` items (for example `beacon_oil`) to the players present then. Absent members of a persistent world never get them. | `world/wasteland.gd:11461-11473`, `10996-10998`; `world/quests.gd:1415-1435` | Players fight over the compass. On a dedicated persistent world, members who were offline fall behind on quest-given items while the shared quest moves on. |
| 9 | **The density rule is only loosely tested.** The bible says "something every 200-300 m". `debug_density` passes when at most 3% of all samples are more than 150 m from a spot. It does not assert per land or at the rim. My run: widest gaps of **420 m (basalt), 410 m (forest), 408 m (salt), 384 m (ash)**. The edge ring (1860-2000 m) had **12 of 54 samples (22%) far from anything**. The beacon road's worst blank was **390 m** (roadwalk). Waysides are skipped on slopes (normal.y < 0.86) and on water, so steep basalt keeps its holes. | `tools/test.sh:78`; `world/wasteland.gd:26816-26897`, `899-962` (`_plan_waysides`, slope/water reject `957`) | Long, empty walks in the hard lands and at the rim of the waste. The test cannot catch a single land getting worse. |
| 10 | **Townsfolk have no collision and glide through buildings.** Their height is set from the terrain heightmap only, inside 0.6 x the town radius, which is where the houses stand. Each peer runs them with local dice ("seen by each pilgrim alone"). | `world/townsfolk.gd:186-213`, `world/wasteland.gd:1443` | Visible clipping in every town, the place players spend the most time. |
| 11 | **"I'm stuck" has no cooldown and no context check.** It works mid-fight, in a vault, on a mount or on a boat. Automatic fall-through detection checks only the terrain heightmap (with exceptions for the hall and vaults); it does not see a player stuck in a building's collision. | `scripts/hud.gd:1431-1435`; `world/wasteland.gd:8581-8633` | It is a free escape from fights and vigils. On a boat or mount it may do nothing or desync the seat (`player.place` does not clear `vessel`/`mount`: `scripts/player.gd:147-159`). |
| 12 | **Some hints and audio ignore the player's settings.** "Press K" is hard-coded, although the `skills` action exists and `mouth.gd:397` uses `key_text("skills")`. "Press Q"/"Press V" in the blessings, and "[2]"/"[6]" hints, are also fixed text. The prologue music plays on **Master**, not the Music bus, at 0 dB, so the Music slider does not affect it. About 10 other players have no bus (UI bells, foe hums, townsfolk voices, kraken bell). | `world/wasteland.gd:9226`; `scripts/game.gd:16-17`; `scripts/relics.gd:581`; `scripts/level.gd:1845`, `1884`; `scripts/main.gd:58-60`, `219-221`; `scripts/hud.gd:2625`, `2696`, `2708`; `scripts/enemy.gd:625`; `world/townsfolk.gd:77`; `world/kraken.gd:137`; `world/wasteland.gd:6874`, `9453`; `scripts/level.gd:528`, `2155`, `2485` | Wrong prompts after rebinding or on a controller. A player who sets Music to 0 still hears the prologue at full volume. Sounds with no bus ignore the category sliders. |

Lesser items appear in the sections below (each marked "minor").

---

## (a) The open world

### Lands, isles and far shores

The waste is a 4,096 m square (`world/places.gd:7-9`). The old middle reaches ±1,000 m and the far reaches go out to ±2,048 m. The sea, isles and far shores lie beyond that, to about ±6,600 m.

| Group | Members | Where defined / raised |
|---|---|---|
| Six biomes (the mainland "lands") | Ash Plains, Rust Dunes, Salt Flats, Dead Forest, Basalt Heights, Tar Marsh | `world/terrain.gd:12-16` (`BIOMES`, `BIOME_NAMES`). Picked by weighted centres in `terrain.weights()`/`biome_name()` (`terrain.gd:80-110`); near the start everything blends to ash (`HOME_R`). Danger by land: `wasteland.gd:5001` (`LAND_TIER`) |
| Settlements (mainland) | Cinderwick, Lantern Well, Saint Hesk's Crossing, Quiet Kiln, Mourner's Rest, Gallowmere; far: Saltreach, Ember Hollow, Last Light | `world/places.gd:12-50`; built in `_build_settlement` (`wasteland.gd` ~1443, towns loop at `wasteland.gd:259-264`) |
| Settlements (far shores) | Hearthholm, Rimefold (frost); Lens Camp (quiet); Hatch Post (domes); Shadewell, Hanging Town (sun); Stillwater, Hornring (steppe) | `world/places.gd:51-90`; placed by `WPlaces.lay_out_shores` (`places.gd:1138`) |
| Nine beacons | Restraint, Humility, Bounty, Swift Cast, Rift, Discernment, Wakefulness, Oath, Stillness | `world/places.gd:492-502`; `_build_beacon` (`wasteland.gd:270-271`) |
| Near isles (one off each face) | Hrafnsey (basalt), the Sunk Fen (marsh), Kalaja (dunes), Cogwright (salt) | `world/isles.gd:16-45`; `WIsles.plan()` (`isles.gd:97-115`), raised by `terrain.make_isles` (`wasteland.gd:245`) |
| Far lands | Quietglass (quiet), the Thousand Domes (domes) | `world/isles.gd:47-63` |
| Far Shores | the Frostmark, the Sunward Reach, the Pale Steppe | `world/isles.gd:65-90`; danger 5 after "the turn" (`wasteland.gd:5049`) |
| Underground | the Tenth Hall (under beacon 9, y = -300), deep vaults under each sealed vault | `world/hall.gd:3-8`, `world/vaults.gd:3-8`, `vaults.gd:28-38` |
| Sea | the Grey Sea, lighthouse chain and sea lanes, the open sea's rare places, the Grey Ferry, the Drowned Fleet, the Lamp-Eater, the Grey Wyrm | `world/sea.gd`, `world/lights.gd:1-12`, `world/open_sea.gd:140`, `world/deep.gd:3-13`, `world/kraken.gd` |

Generation order is in `_make_world` (`world/wasteland.gd:207-372`). The order is fixed, and each later layer uses its own dice and ids so that older saves keep their ids (the audit's determinism point):
`WPlaces.lay_out` → `lay_out_far` → `lay_out_shores` → `_plan_ruins` (746) → `_plan_lairs` (13883) → `_plan_bays` (1226) → `plan_roads` (`places.gd:1069`) → terrain generate/build → isles → `_plan_far_lairs` (13906) / `_plan_far_ruins` (1131) → sea → towns → beacons → ruins → lairs → `_build_shrine_bowls` (3237) → `_plan_waysides` (899) → `_scatter_nodes` (7748) / `_scatter_isle_nodes` (7834) / `_scatter_ammo` (7798) → isle life → `_build_signposts` (1274) → `_scatter_decor` (8374) → `WDress.cover`, `WTrees.woods`, `WShells.outskirts`/`lone_barns` → hall, deep, lights, vaults, kraken, endings → `_scatter_landmarks` (14702) → `_plan_keeps` (802) → waysides built → `WRares.plan` (`rares.gd:131`) → `WIsleFolk.plan` (`isle_folk.gd:98`) → `WRares.plan_home` (`rares.gd:206`) + Hob the wayfarer → `WOpenSea.plan` → heralds, still star, trials, afterward, heaps.

### Kinds of points of interest and how they are placed

- **Ruins**: 44 near (`RUINS_N`, random in ±880 m, flat ground `terrain_probe <= 0.22`, at least 110 m from places) plus 140 far (`RUINS_FAR`) plus named ruins (`wasteland.gd:746-794`). Kinds: wreck, shrine, tower, camp, vault, stones (`OLD_RUIN_KINDS`, 679). There are three looks per kind, at least 320 m apart (`RUIN_LOOKS`, `LOOK_APART`, 686-687). Ruin kinds and their loot tables: `world/places.gd:886-933` (about 40 kinds, most of them far-land kinds).
- **Far-land ruins**: per-land counts (`FAR_RUINS`: quiet 8, domes 9, frost 40, sun 40, steppe 42; `wasteland.gd:1041`), with each land's own kinds (`FAR_KINDS` 1056) and delves (barrow, archive, bunker, kurgan, cistern: `FAR_DELVES` 1066). Rejected on slopes below 0.86 and at sea (`1131-1150`).
- **Isle hearts**: one ruin per isle that keeps a lost book (`wasteland.gd:247-252`).
- **Lairs / great ones**: `_plan_lairs`, `_plan_far_lairs` (13883, 13906).
- **The Order's keeps** (3): laid last, on level ground at danger 3-4 (`wasteland.gd:797-802`).
- **Rare places**, far and home (`WRares`); the six "Round" stations walked by Hob (`WWayfarer`).
- **Waysides** (cairn, handcart, fallen pilgrim, cache): put anywhere more than `WAYSIDE_GAP` = 150 m from anything, on a 60 m jittered grid, in shuffled order. Rejected on water, on slope (normal.y < 0.86), within 110/60 m of places and within 40 m of builds (`wasteland.gd:871-962`). Each has a tall rag pole as a far-off marker and one crate.
- **Resource spots**: 900 near (`NODES_N`) plus 2,700 far (`NODES_FAR`) (`wasteland.gd:10-12`, `7748`). Ammo piles, decor, signposts, landmarks, barns, outskirts.
- **Shrine bowls** (the Far Shores' bowls), lighthouses, sea rare places, heaps, the Still Star spot, afterward places.
- **Dynamic**: caravan events (`world/events.gd`), ruin events (`ruin_events.gd`), festivals, wanted (bounties), births/settlers, the Drowned Fleet at sea.

### The density rule and its tests

- The bible's rule 4 ("something every 200 to 300 m") is quoted in the comment at `wasteland.gd:872-873`. Waysides implement it with a 150 m radius, which means gaps of about 300 m.
- `debug_density` (`wasteland.gd:26816-26897`, check `tools/test.sh:78`) samples a 50 m grid over the waste and the isles. It counts as "far" any sample more than 150 m from a settlement, beacon, ruin, lair, shrine bowl, wayside or isle trace. **It asserts only `DENSITY all ... far=[0-3]%`.** It prints per-land and per-ring numbers but checks neither. Resource spots, signposts, landmarks, barns and rare places do not count as spots (rares do count if they are in `ruins`).
- `debug_roadwalk` (`wasteland.gd:26333+`, check `test.sh:73`) measures walk and run times along start → nearest town → beacons nearest-first, plus `worst_blank` (the longest stretch with nothing within 80 m sight). It asserts only `legs=10 ... under10=true`.
- `debug_tarpools` (`wasteland.gd:24999`, `test.sh:36`) checks that tar pools sit on the ground (gap <= 0.35 m). It is a placement check, not a density check.
- `debug_playlog` (`test.sh:176`) checks that a "gap" (time between goals) is logged.
- **My run (default seed, headless):**
  ```
  DENSITY marsh widest=338m far=0%   dunes 312m 0%   salt 408m 1%   basalt 420m 2%   ash 384m 1%   forest 410m 1%
  DENSITY frost 344m 1%   sun 342m 0%   steppe 352m 0%    all samples=9331 far=1% spots=710
  DENSITY rings in [1225,6] mid [456,1] out [3590,58] edge [54,12]   far_ruins=147 waysides=302
  ROADWALK legs=10 total=11572m walk=57min run=33min worst_blank=390m (1.1 min run) under10=true
  ```
  Overall it passes, but four mainland lands have holes of 380-420 m, and the rim band (1860-2000 m) is 22% "far". Suggestions: assert per land (`widest <= 340`) and per ring; let waysides fall back to gentler ground near a steep sample instead of skipping it.

### Navigation and collision

- **No Godot navigation at all.** There is no `NavigationRegion3D`, `NavigationAgent3D` or `NavigationServer` in `scripts/` or `world/`.
- **Foes** (`scripts/enemy.gd`) are `CharacterBody3D`s that steer straight at `level.nearest_target()` (`enemy.gd:702-713`) and call `move_and_slide`. On `is_on_wall()` they get upward velocity: generic foes `velocity.y += 60*delta` (`822-824`); spiders and cats climb (`1086-1088`); others get 3.5 (`3713`, `3778`). Plus `_claw_at_wall()`.
  - **Rescue** (`enemy.gd:2696-2713`): every 0.5 s, if no target has a clear ray to the foe (`level.reachable`, `level.gd:456-463`) for 10 s (6 s for elite or saucer), it is moved to `open_spot_near(focus_pos(), 7, 14)` (`level.gd:467-483`). `focus_pos()` picks a **random** target (`level.gd:2190-2194`).
  - **Unmade** when below `kill_y` (-400 in the waste, `wasteland.gd:133`) or more than 90 m from the nearest target (`enemy.gd:706-710`).
  - Tunnelling and flicker forms hide underground through `FoeTraits` (`foe_traits.gd:59`, `enemy.gd:493`, `650`).
- **Beasts** (`world/beast.gd:640-681`): wander, flee or charge by velocity plus `move_and_slide`, with no stuck or fall handling. (The audit's fix about their first `move_and_slide` applies here.)
- **Townsfolk** (`world/townsfolk.gd:186-213`): no physics. They lerp toward a random point within their radius and snap Y to `terrain.height_at`, so they pass through houses and walls and ignore floors. They tick only within 90 m of the local player.
- **Mounts and kits** (`world/mount.gd:352-356`, `379-386`): when more than 90 m behind, they reappear just out of sight. A whistle brings them.
- **Player fall-through / stuck** (`world/wasteland.gd:8575-8633`):
  - `_stuck_tick` (called at `594`): if the player is more than 3 m under the heightmap (not inside the hall or vaults, which are below y = -240) or below -400 for 1.5 s, and not on a vessel or mount, `unstick(true)` puts them back on the surface.
  - Every 3 s on firm, dry ground it keeps a trail of 6 safe spots.
  - `unstick(false)` (the pause menu's **"I'm stuck"**, `scripts/hud.gd:1431-1435`) goes to the newest safe spot more than 4 m away, or else next to the nearest town.
  - `safe_keep_pos()` makes sure a save never records a position under the ground.
  - The player is killed below `kill_y` in trial levels only (`level.gd:316`).
  - Audit Phase 3 `alpha_edges` covers frame stalls, 10 fps and the world's rim.
- **TODO/FIXME/HACK about collision or navigation: none.** See the grep section.
- Minor: the foe sync radius is 170 m (`scripts/level.gd:2197`). A client cannot see or hit foes beyond that, which the host can (relevant for scoped rifles).

---

## (b) Co-op

### Authority model

- **Host-authoritative for the world, client-authoritative for each player's own body, hits and character.** `Net.authority()` = offline or server (`scripts/net.gd:135-136`). A dedicated server is a ghost player (`level.gd` `_ghost`).
- **The host runs**: all foe AI (clients see puppets fed by snapshots), spawns, night, vigils, quests, containers, pieces (builds), weather, the clock, beasts, boats, the world save.
- **Each client runs**: its own movement (poses are sent, nothing is checked), its own hits on foes (`Net.hit` → `_hit` with amount clamped to 5000: `net.gd:937-947`), whether it is downed (`_downed`), its inventory, XP, skills and character save (`char_<uid>.dat` on the client: `wasteland.gd:11144`, `11233-11252`), kill credit (`on_enemy_slain`, `wasteland.gd:9753-9790`), and **the loot rolled for its kills** (`9783-9787` → `_rq_satchel`).
- Damage to a client: the host's foe → `hurt_target` → `Net.hurt` → the client applies it (`level.gd:2272-2280`, `net.gd:863-871`).

### Every RPC in `scripts/net.gd` (all 36 RPCs are in this file)

| RPC | Mode | Purpose | Sender check |
|---|---|---|---|
| `_settled_peer` 375 | any_peer, reliable | joiner's land is ready; host makes the link brisk | host-only body |
| `_hello` 431 | any_peer, reliable | protocol/version/password/slot/ban check, then roster, `_welcome`, `_rules`, `_begin` | yes |
| `_refused` 505, `_welcome` 511, `_rules` 561, `_roster` 566, `_begin` 614, `_lobby` 631, `_credits` 645 | authority, reliable | session control | n/a |
| `_look` 538 | any_peer, reliable | appearance (cleaned) | `players.has` |
| `_choose` 604 | any_peer, reliable | leader picks a trial or land | `== leader` |
| `_event_req` 675 / `_event` 682 | any_peer → authority call_local | trial interactions | `net_event_allowed` |
| `_call_req` 697 / `_call` 736 | any_peer → authority call_local | **all shared world doings** (`level.shared()`) | `players.has`, prefix allow-list, `HOST_ONLY` deny-list, `by` rewritten only if the first arg is named `by` |
| `_snap_part` 770 | authority, reliable, channel 2 | world snapshot in 32 KB zstd parts | size sanity checks in `_w_snap_part` |
| `_call_one` 787 | authority, reliable | host → one peer | n/a |
| `_ask_checkpoint` 801 / `_place` 815 | any_peer / authority | trials: late arrival placement | host-only body |
| `_beat` 833 | authority, unreliable | host heartbeat, 1 Hz | n/a |
| `_pose` 843 | any_peer, unreliable_ordered ch 1 | player pose broadcast | `level.net_pose` checks `Net.players.has` |
| `_fx` 857 | any_peer, unreliable ch 2 | shots and prayers seen by others | none (cosmetic) |
| `_hurt` 868 | authority, reliable | host → client damage | n/a |
| `_downed` 879 | any_peer, reliable | I am down / up | sender id used |
| `_revive` 890 | any_peer, reliable | revive a peer; **`by` comes from the args** (can be spoofed), strength clamped | minor |
| `_wipe` 901 | authority, call_local | everyone down | n/a |
| `_foes` 919 | authority, unreliable_ordered ch 3 | foe states for each peer: within 170 m (bosses x2.5), 48 at most, 12 per packet (`level.gd:2197-2228`) | n/a |
| `_foe_died` 931 | authority, reliable | death plus killer | n/a |
| `_hit` 944 | any_peer, reliable | client hit on a foe (one RPC per hit) | `players.has` |
| `_bolt` 955, `_trial_state` 966, `_eye` 978, `_eye_result` 1000 | authority | trial things | n/a |
| `_eye_seen` 989 | any_peer, reliable | trials | **no host or sender check** (minor) |
| `_server_word` 1405, `_difficulty` 1557 | authority | dedicated server messages and difficulty | n/a |

Shared methods: 213 `_rq_*`/`_w_*` in `world/wasteland.gd`, 9 in `world/build.gd`, 9 in `scripts/level.gd`. There are 306 `shared("_w_...")` call sites. `HOST_ONLY` (`net.gd:717`) lists 34. Everything else a client may request, for example `_w_vigil_end`, `_w_boss_down`, `_w_great_spoils`, `_w_flag`, `_w_quest`, `_w_qstep`, `_w_dawn`, `_w_clock`, `_w_weather`, `_w_vault_done`, `_w_settler_paid` and `_w_spend_short`. Some of these are legitimately sent by clients (`_w_slain`, `_w_safety`, `_w_squad_kill`, `_w_boss_down` from the killer: `wasteland.gd:9764-9780`; `_w_flag` from `townsfolk.gd:136`, `heaps.gd:128`, `settlers.gd:206`), so the gap cannot be closed simply by moving to an allow-list.

Other request handlers whose identity comes from client args (they are not named `by`, so they are not rewritten): `_rq_beast_hit(id, amount, by)` (`wasteland.gd:5823`), `_rq_fuel(pid, n)`, `_rq_board(bid, by)`, `_rq_leave(bid, by)`, `_rq_station(bid, by, to)`, `_rq_boat_hp(bid, change)` (a client says how much a boat's HP changes: `10102`), `_rq_nest_hit(qid, amount)` (`11563`), `_rq_qadvance(qid, stage)` / `_rq_qchoose` (`11366-11375`; no check that the asker did the step), `_rq_lair_call(id)`, `_rq_dread(at, tier)` (host-guarded inside `dread.host_spawn`), `_rq_satchel(_by, p, items, ...)` (the items are whatever the client sends: `7503`).

### Join in progress

1. `_hello` → host checks → `_welcome`, `_rules`, `_begin`.
2. The joiner's wasteland `_ready`/`intro` (not authority) sends `_rq_hello`, and repeats it every 12 s while nothing has arrived (`wasteland.gd:10807-10815`).
3. Host: if its world is not ready, the request queues (`_waiting_hello`). Otherwise `Net.send_snapshot(world_data())`: zstd, 32 KB parts on channel 2 (`net.gd:752-773`). The host also sends who is aboard which boat, the active caravan events and the open-sea event (`wasteland.gd:10787-10806`).
4. The joiner raises the whole world from the seed again (another ~45-50 s, per the audit), then `apply_world`, then `Net.settled()`. Shared calls that arrive meanwhile are queued (`snap_wait`/`snap_queue`, `net.gd:743-747`) and replayed afterwards (`wasteland.gd:10846-10851`).
5. The character: if this world has no `char_<uid>.dat` on the joiner's disk, it is a new character, placed beside the others (`_rq_near`), shown the guide, and given `drop_in_kit` (`11161-11225`).
6. **Not sent:** active vigils (`vigils`, timers, wave counters), second fronts, the great raid (`great`), bowl vigils, ember carrying, the finale, boss fights, the current night's theme (unverified). See top problem 1.

### Disconnects

- **A client leaves**: `_on_peer_disconnected` → roster → `net_left`: the avatar is removed, they are taken off boats, autosave (`net.gd:403-427`, `wasteland.gd:10877-10884`, `level.gd:2456-2463`). The client saves its own character on exit (`_exit_tree` → `save_all`, `wasteland.gd:440-443`), so **quest items held by that client leave with them** and come back when they rejoin that world (the character belongs to the world uid). A "recover" step waits until someone holds the item (`quests.gd:1376-1383`).
  - Container takes in flight: the item is removed from the container first, then `call_peer(by, "_w_give")` (`wasteland.gd:7328-7344`). If the taker has just dropped, the item is lost (minor).
  - Vigil oil refund to a departed payer is lost (`6843-6846`).
- **The host leaves**: clients get `_on_server_gone` → "The host has left. The fellowship is broken." → title (`net.gd:394-395`, `main.gd:377-383`). There is no migration. A running vigil is not saved (only `lit` is) and the paid oil is not refunded (top problem 2). The host's world is saved on exit.
- **Silence**: the host beats at 1 Hz. An avatar silent for more than 10 s is hidden and stops being a target. A client shows "The host is not answering" after 4 s (`level.gd:2325-2345`).
- A persistent dedicated server pauses when empty and saves when the last player leaves (`net.gd:416-422`).

### Per-player vs shared

| Thing | Model | Where |
|---|---|---|
| Quests and stages | shared, kept by the host | `world/quests.gd:1-4`, `1397-1413` |
| Quest step rewards (`give`) | duplicated to **every peer online at that moment** | `quests.gd:1415-1435` |
| Tracked quest (compass) | **shared**: whoever takes one up moves everyone's compass | `wasteland.gd:11461-11473` |
| Containers, crates, ruin chests | shared, first come (host authoritative) | `wasteland.gd:7050`, `7328` |
| Kill drops | rolled by the killer's client; one satchel visible to all | `wasteland.gd:9783-9790` |
| Great one, event and vault loot | one satchel per pilgrim, rolled separately | `wasteland.gd:7514-7520` (`drop_for_each`); vault shares `_w_vault_done` |
| Beacon credit | everyone within 250 m when it catches, plus fighters at the second front | `wasteland.gd:6833-6840`, `3791` |
| XP / levels / skills | per character; the killer gets kill XP, others within 40 m get "assist"; quest steps give XP to everyone online | `wasteland.gd:9210-9227`, `9849-9853`, `11415-11420`; `world/skills.gd:1-6` |
| `kindled` (beacons I lit) | per character; a new character starts at [] | `wasteland.gd:11180` |
| Map fog and known places | per character | `char_data` (`revealed`, `known`, `visited`) |
| Map marks | shared, 16 max for the whole fellowship | `wasteland.gd:89`, `7394-7404` |
| Town friendships (`friend_flag`) | world flag, so shared | `townsfolk.gd:136` |
| Difficulty | the host's (`_welcome` overrides; restored on leave) | `net.gd:511-518`, `net.gd:329-331` |

### Difficulty scaling

- **By player count** (`world/crowd.gd`): `weight_of(n)` = n up to 4, then +0.5 per player; foes ×(1 + 0.35·(w−1)); HP ×(1 + 0.07·(w−1)); bosses ×(1 + 0.35·(w−1)); 90 alive at most.
  - `scale_near`/`share` count only players within 70-90 m. They are used for night waves per target (`wasteland.gd:9365`) and vigil waves (`6809-6814`).
  - `count()`, `hp()` and `boss()` count everyone, used in `spawn_at` (`5338`), `crowd_great` (`5036`) and enemy bosses (`enemy.gd:521`).
  - Second fronts open with 5 or more pilgrims (`FRONT_AT`, `wasteland.gd:2464`, `2516-2545`).
  - A dev "pretend fellowship" exists (`crowd.gd:13`).
- **By player level: none.** Foes are "as strong as the land" (`wasteland.gd:5329-5340`, `TIER_HP/HARM/XP` at `5001-5004`). The only catch-up is `drop_in_kit` (gear) for new characters.

### Likely desync and authority bugs (beyond the top 12)

- `_rescue` uses a random target (`level.gd:2194`). See #7.
- Night waves: the host's own player is always served first, under a global cap (`wasteland.gd:9352-9366`). See #6.
- Townsfolk positions differ on each peer (local RNG, `townsfolk.gd:48`). Harmless by design, but two players talking to "the same" townsman see him in different places.
- Kill credit is decided on the client and XP is local. An honest client gets it right; nothing validates it.
- Client loot rolling (`_gen`) for kills means drop rates depend on the client's skills (`skills.drop_bonus()`, `9783`). That is intended per character, but not host-checked.
- One reliable `_hit` RPC per hit: an automatic weapon at range sends tens a second (reliable, channel 0, sharing the lane with `_call`). Possible head-of-line delay for shared calls under packet loss (unverified).
- `_revive` takes `by` from args; `_eye_seen` has no checks (both minor).

### Is there any metric of host/client disagreement?

**No.** Nothing compares host and client state: no checksums of quests, flags, lit beacons, containers or foe positions, and no drift counters. The only cross-checks are:
- `coop_test` (the snapshot arrives whole: `day=42 pads=6000`);
- the soak test's `same_day` (each bot's final `day` equals the host's);
- `alpha_tests` `seed` (same seed, same world fingerprints, single process).

A cheap metric would be: every N seconds the host broadcasts a hash of (`lit`, `flags.size()`, quest stages, `day`, `containers` hash); each client logs a mismatch, and `soak_test` fails on any.

### Co-op test tools

- **`tools/coop_test.sh`** (31 lines). (1) **snapshot**: headless host (`debug_snaphost`, big world: day 42, 6,000 pads), headless joiner (`debug_snapclient`, `wasteland.gd:12690`); passes if `ready=true day=42 pads=6000 waiting=false brisk=true`. (2) **kick**: the host sends a joiner away; the same name (case-insensitive) is refused again.
- **`tools/soak_test.sh`** (46 lines). A headless host (`debug_soakhost`, `12707`) plus N bots (`debug_soakbot`, `12754`) for SOAK_MIN minutes.
  - The host: god mode, stays put, spawns rusher, spitter and idol near each bot every 20 s (fewer than 40 foes), forces a dawn every 90 s, and logs nodes, orphans, memory, foes, avatars, satchels and pieces.
  - The bots do random restless input: walk, run, jump, dash, crouch, fire, reload, swap, melee, gather the nearest node, search and take from the nearest crate, open the pack, heal, smoke, and coop/chicken actions. They stay within 120 m of their start.
  - Fails on: a crash, a script error, a bot not connected at the end, `most < bots+1`, nodes grown by more than 3,000, or a bot's day ≠ the host's.
  - **No bot plays quests, kindles beacons, joins mid-vigil, rides boats, enters vaults, or leaves and rejoins. No state other than `day` is compared.**
- **`tools/server_test.sh`** (40 lines). Dedicated persistent world: raised and paused when empty, holds its clock while paused, runs while a player is in, saves and pauses again when they leave; a banned name is refused. With `api`: the server window's commands (overrides, options, save, make or load worlds, refuse, restart). Lines `SERVERWORLD`/`SERVERAPI` (`test.sh:261-262`).
- **`tools/link_test.sh`** (40 lines). Local lobby worker (wrangler) plus a host forced to the WebRTC relay: the snapshot must arrive over the link (`link=true`, no fallback to the address). Then a second host and a "walker" (`debug_linkrate`, `13382`) walks about for 40 s and reports bytes over the link (`LINKRATE`). Requires Node and wrangler. The audit notes it can be OOM-killed when run alongside other tests.

---

## (c) UI and onboarding

### HUD (`scripts/hud.gd`)

- Title card and banner, narration and subtitles, interact prompt with a hold bar, objective, **quest card** (`_quest`, top left), meter (vigil and trial progress), toast/notify queue, kill feed, boss bar, crosshair with spread ticks, hit marker, damage direction, health / armour / stamina bars, hotbar (relics), ammo and kit labels, scope overlay, streak label and streak menu, deeds popup, relic hint, blessing label, reveal box, **fellowship list** (top right, with HP, distance and squad tags: `hud.gd:913-970`), the loading screen with stages and tips, the results panel (trials). Vars at `hud.gd:8-69`.
- The waste's own overlays live in `world/wui.gd`: compass (`set_hazard`, `set_needs`, `set_boons`, XP gain `xp_gained`), save mark, build bar. Hazard/needs at `wui.gd:197-251`.
- Land notices: entering a land shows "Name (danger X of Y)" plus flavour text plus a warning (`wasteland.gd:10725-10741`).
- Known failing check: `hudfit` ("HUDFIT layouts=32 all=true", `tools/test.sh:188`), so the HUD does not fit in every layout the test checks. Also failing on main: `inn` (90), `hitbox` (84), `crouch` (107), `hands` (249).

### "What now", the journal, the map

- `what_now()` (`wasteland.gd:23773+`) gives three goals: NEXT (the beacon road, with the oil you carry and how to render it), NEARBY (events, pleas, a friend's trade), GROW. They appear across the top of the journal (`wui.gd:3339-3368`) with the distance and compass word. A test (`wasteland.gd:23879`) ensures there are always three.
- Journal (`wui.gd:3332-3480`): day, beacons and nights; the What now row; then smoke, survey, finds, hunts, festivals and kept lines (up to 5 paragraphs of text **above** the quest list, which may push the list down on small screens: polish); the quest list and a side panel with "Follow on the compass".
- Map (`wui.gd:3488+`, `prepare_map` 37): fog of war per character (20 m cells), right click to mark (shared, 16 max), zoom, colour-blind option, unseen land drawn as dark ash with a grid (`wui.gd:3635`).
- Travel (`open_travel` 3843), boons (3896), skills (`open_skills` 268), trade, brew, bench, planter, coop, cat, portal, page and ending screens.

### The first-steps guide (`world/guide.gd`)

- 11 steps (`guide.gd:17-29`): walk → dodge (deferred until a foe is near) → gather → pack → make a bandage → build a campfire → follow the compass to Cinderwick → talk to Maud → open the map → open the journal → live through the night. Keys come from the bindings and controllers are handled (`_keys`, `98-106`, but only the walk step has stick wording). It sits under the quest card and hides behind open screens except pack and make. It can be turned off in Settings. Its step is saved with the character.
- **Gaps:** nothing teaches combat (fire, aim, reload), eating and resting (the needs), kindling a beacon or rendering oil (left to the quest text and What now), skills (K), riding, boats or co-op (reviving: notifications only, `level.gd:2575`, `wasteland.gd:10638-10640`).
- In co-op the "talk" step passes as soon as the shared main quest has moved on (`guide.gd:127-128`), so a late joiner skips it.
- First-person arms are switched off "for now (Steve, 2026-11-23)" (`scripts/fp_hands.gd:10`). This is an unfinished visible feature.

### Settings (`scripts/hud.gd:2210+`, `show_options`)

- Screen: window mode, resolution, frame rate limit, graphics quality (Low/Standard/High), render scale (FSR), vsync. Brightness, FOV. Mouse sensitivity, aim/scope sensitivity, invert. Controller look speed and invert. **Key rebinding** and controller button rebinding (`game.gd:246`, `307`). Holding keys. Head bob, guiding embers. First-steps guide, auto-take satchels. Blood. Error reports. Game files. Subtitles, colour-blind map colours, "Brelm speaks over the fallen".
- **Audio buses:** `Guns`, `Creatures`, `World`, `Interface`, **`Music`** are created in code (`scripts/game.gd:41-42`, `826-846`, Music defaults to 0.8), with a slider for each plus "Everything" (`hud.gd:2349`). The waste's music player uses the Music bus (`world/music.gd:40`), as does the title tune (`title.gd:114`). **The prologue music in `main.gd` has no bus** (`main.gd:58-60`, `219-221`), and so do several other players (see #12).

### Unfinished or debug-looking things players can reach

- The **Ctrl+F8 playtest menu** (#3), titled "New forms (0.10)" and "Empty-field test (5 min)", is developer wording (`wui.gd:3830-3838`).
- Hard-coded key hints (#12).
- `fp_hands` off (above).
- Development prints, such as `print("BRIGHT ...")` at `wasteland.gd:15050-15124`, are inside test helpers, not in player paths. No `hud.notify` with debug text was found outside `debug_*` (for example "A test." at `wasteland.gd:13290` is inside `debug_ghosts`).
- No placeholder art (no files named placeholder, temp, dummy or todo under `assets/`).
- Maintainability, not player-facing: **15,790 of 29,383 lines in `world/wasteland.gd` are `debug_*` test functions** (324 of them), shipped in the game script.

---

## Grep: TODO | FIXME | HACK | XXX | placeholder in scripts/ and world/

**There are no TODO, FIXME, HACK or XXX comments in either directory.** The only hits are UI `placeholder_text` hints (not unfinished work):

- `scripts/ui_theme.gd:94` `font_placeholder_color` (theme)
- `scripts/hud.gd:2509` `e.placeholder_text = hint`
- `scripts/title.gd:605` `e.placeholder_text = hint`
- `scripts/server_panel.gd:213` `e.placeholder_text = hint`
- `world/wui.gd:2778` "Name this chest"
- `world/wui.gd:4152` "A brand name"
- `world/wui.gd:4494` "Name your cat"
- `world/wui.gd:4587` "Or a name of your own"
- `world/wui.gd:4619` "A name"
- `world/wui.gd:4693` "Search   /"

A wider search ("stub", "for now", "not yet", "temporar", "wip") found only game text, plus one real deferral: `scripts/fp_hands.gd:10` ("off for now ... until they hold the guns well").
