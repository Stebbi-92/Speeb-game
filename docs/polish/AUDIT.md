# Brelm polish audit (alpha 0.36/0.37)

Started 2026-12-10 on `main` @ d29ab4f (0.36 code + PR 19). Engine Godot 4.3-stable, GDScript, Forward+.
Source of truth: the story bible (Gameplay bible tab first). This audit builds on `docs/alpha-audit.md`
(performance and stability, phases 1-4 done) and does not repeat it.

The full inventories behind this file are in `docs/polish/inventory/`:
`quests.md` (every quest, step-type counts, clusters), `combat.md` (every weapon with DPS/TTK, feedback,
foes, progression), `world_coop_ui.md` (lands, density, co-op authority, UI), `assets.md` (licence audit).
They were made by reading the code; numbers in them are computed from the code, not measured in play.

## What the project is (short)

- One open-world level, `Wasteland` (`world/wasteland.gd`, 29k lines, about 16k of them `debug_*` test hooks),
  plus about 70 helpers in `world/`. Player, weapons and foes in `scripts/`.
- Co-op: host-authoritative ENet (WebRTC through a lobby worker); joiners get a snapshot and regenerate the
  world from its seed. Most shared actions are client requests (`_rq_*`) the host relays, plus host
  broadcasts (`_w_*`) through `Net.call_shared` (`scripts/net.gd:688-740`).
- Tests: `tools/test.sh` (233 named headless checks: boot with `call=debug_x`, grep the output),
  `tools/alpha_tests.sh` (9 hardening tests), `tools/coop_test.sh`, `soak_test.sh`, `server_test.sh`,
  `oldsave_test.sh` (17 releases of save fixtures), `roadbot.py` (a time simulation of a 130-hour
  playthrough over a world dump; it does not drive the game).
- Content: 1 main quest (23 steps), 54 one-time tales, 8 endless errand templates, about 119 wanted
  hunts, 14 roaming events, 4 sea events, 17 rare places, 11 great ones, 13 delves, 10 lighthouses,
  9 beacon vigils, 3 shrine-bowl trials, festivals. 14 guns, 8 blades, thrown arms, 3 called-in strikes.
  About 29 forms plus far-shore kinds.

## Baseline

See `docs/polish/LOG.md`, "Baseline". Recorded on an untouched worktree of `main` @ d29ab4f.

## The problems, ranked by player impact

Impact = how many players meet it x how badly it breaks the evening. "Ask" marks items that need Steve
before they are changed (core loop, progression, networking model, canon, cuts, saves).

### 1. Co-op evenings break in ways the players can see

| # | Problem | Where | Plan |
|---|---|---|---|
| 1.1 | A friend who joins while a vigil, a shrine-bowl vigil or the seventh-night raid is on sees nothing of it: a cold beacon while the others fight. None of these are in the world save, so the snapshot does not carry them. | `wasteland.gd` `_rq_hello`, `world_data()` | Catch the joiner up after the snapshot (**done this session**, `joinfight` test). |
| 1.2 | Foe health and boss scaling count the whole fellowship wherever they are, so a pair at a ruin fights foes sized for six. Night waves share one cap, served host first, so a far client can get nothing. | `world/crowd.gd:72-77`, `wasteland.gd:5338`, `enemy.gd:521`, `wasteland.gd:9352-9366` | Count the players near the fight (a `scale_near` already exists for vigils); share the cap per group. |
| 1.3 | Anyone taking up a tale moves everyone's compass to it. | `wasteland.gd:11461-11473` | Only the one who took it, unless others have nothing tracked. |
| 1.4 | Step rewards such as beacon oil go only to players online at that moment; a friend who was away falls behind on a persistent world. | `world/quests.gd:1415-1435` | Keep owed step rewards per character and pay on next join. |
| 1.5 | The host leaving ends the session for everyone (no migration; accepted) and the oil paid into a running vigil is lost if its payer left first. | `net.gd:394`, `wasteland.gd:2446-2458`, `6843` | Refund to the payer's saved character, or to the host if gone. |
| 1.6 | The playtest menu (Ctrl+F8: god mode, all arms, teleport) works for every client in co-op. | `world/wui.gd:586`, `3800-3842` | **Ask**: recommend host-only when online. |
| 1.7 | A changed client can ask the host to broadcast most world changes (`_w_vigil_end`, `_w_boss_down`, `_w_flag` ...) and rolls its own kill loot. Only 34 names are host-only. | `net.gd:697-717`, `wasteland.gd:9783`, `11366` | **Ask** (networking model): move to an allow-list per request with host checks. Not urgent for friends' games; it matters for public servers. |
| 1.8 | A newcomer starts at level 1 with tier-2 kit; there is no catch-up when friends are level 30. | `wasteland.gd:11144`, `11201-11225` | **Ask** (progression): recommend a drop-in kit that follows the fellowship's lowest tier, as the bible's "useful in ten minutes" rule says. |

### 2. Quests that can get stuck for good

| # | Problem | Where | Plan |
|---|---|---|---|
| 2.1 | There is no way to abandon a side quest, and only 6 can be held. A stuck errand holds its slot forever. | `quests.gd:6`, `1823` | Add "Let it go" for errands and side tales (main road and story tales stay). |
| 2.2 | A dropped quest item goes into a satchel that is gone after 4 days, and the chest gives the item once only: the hand-in can never happen. | `wasteland.gd:7581-7606`, `quests.gd:1935-1937` | A quest chest gives its item again while the step waits and nobody holds it. |
| 2.3 | A herald's brass name-plate drops in an ordinary satchel and the herald stays dead: lose it and the Lay of the Ninth never opens. | `world/heralds.gd:130` | Same rule: the plate comes back (at Brynja's, or the herald's ground) if nobody holds it. |
| 2.4 | In co-op an item for a hand-in sits in one player's pack; if they leave, the step stalls. | `quests.gd` deliver/recover | Any player can complete a hand-in once the item has been found; covered by 2.2's rule. |
| 2.5 | Town "watch" steps (sabri1, "The Wall of X" errands) have no spawner; night waves skip the town's safe zone, so the step only fills from a thin ring outside. | `quests.gd` watch | Spawn the watch's own attackers at the wall. |

### 3. Fights are hard to read (pillar: Learn the waste)

| # | Problem | Where | Plan |
|---|---|---|---|
| 3.1 | The Bone Hauler's charge (4.2x speed, 57 harm and a launch) starts on the same frame as its roar; the bible's tell ("it sets its load down before it charges") has no gap. Leaps (rushers, spiders, lurkers, Ash Lions, striders), the Ash Lion's fire fan and the spitter's bolt have no wind-up. | `enemy.gd:1039-1048`, `875`, `1142` | Short wind-ups with a pose and a sound, tuned per kind (0.35-0.7 s). Check that `debug_combat` and `debug_knock` still pass. |
| 3.2 | Foes have no pathfinding: they steer straight and hop walls; one out of sight for 10 s teleports 7-14 m from a random player (in co-op, possibly a far-away friend); one past 90 m silently vanishes, so backing off erases a fight. | `enemy.gd:2696-2713`, `708`, `3714-3779` | Teleport only near the player it was hunting and out of their view; let a hunting foe follow to 140 m before it is let go. Real pathing: **Ask** (navmesh on a 1025x1025 procedural world is a big change). |
| 3.3 | Human-shaped foes show nothing when hit or staggered (their floating head, which carries the flash and wobble, is hidden); with blood off there is no impact effect at all; armour hits make a sound but no sparks. | `enemy.gd:577`, `730`, `2130-2141`, `2219`, `2339` | Flash the body, a short flinch on the body, sparks on armour, dust when blood is off. |
| 3.4 | Every foe dies with the same two sounds; Brelm also speaks a line on every kill (on by default), which repeats fast. | `enemy.gd:2499-2501`, `level.gd:524-538` | Per-kind last sound from the existing creature set; kill lines at most one in five kills and never twice in 20 s. |

### 4. Guns do not land hard enough (rule 2: the ten-second act feels good alone)

| # | Problem | Where | Plan |
|---|---|---|---|
| 4.1 | Impact sounds play 15-20 dB under the shot (-9 dB flesh, -6 metal, against +5 to +12); missed shots on the world are silent. | `weapon.gd:191-202`, `1148-1162`, `1440` | Raise the near-hit layer, add a quiet world-hit tick. Feel item: PLAYTEST. |
| 4.2 | No hit-stop on any gun; the bible asks 1-2 frames on heavy guns. | `weapon.gd:1760` | 1-2 frames (solo) for sniper, revolver, hand cannon, shotguns, carbine on a body hit. |
| 4.3 | Full-auto climb ignores each gun's kick and never stops growing (the minigun reaches about 68 deg/s by the end of its belt). | `weapon.gd:1324-1326`, `584` | Scale by kick and cap the climb rate. |
| 4.4 | Overlaps: the SMG matches the Machine Gun's DPS and is worse at everything, and unlocks later; the Auto Pistol (a sidearm) has the highest bullet DPS; the Autoshotgun outclasses the Pump; the far Carbine beats the sniper and MG, the War-pick every heavy blade. | `arms_db.gd:13-75` | Give each a role (SMG: hip spray and move speed; Pump: per-shell stagger; Auto Pistol: lower burst DPS). Numbers only; checks re-run. |
| 4.5 | Grenades, mines and called-in strikes never scale with danger (a frag no longer kills a rusher at danger 5); the gun run and gunship ignore armour and weakness. | `weapon.gd:1814`, `1845`, `streaks.gd:61-182` | Scale with the land's danger like foe health; pass a damage type. |
| 4.6 | On floating-head forms the head zone covers nearly the whole body, so almost every hit is a "headshot". | `enemy.gd:2815` | Shrink the zone to the head. |

### 5. Quests that play the same (rule: varied tasks, no padding)

From `inventory/quests.md`: 72% of all quest steps are reach, recover or talk.
- **"Reach, open the chest, bring it back"**: 18 tales and an endless errand, six of them the same isle-wreck fetch.
- **"Hold a spot one night"**: 7 tales, and vigils and lighthouses play the same on a timer.
- **"Reach, kill N, open the chest, return"**: 8 tales. The three herald-keeper tales are copies.
- Far-land tale pairs (8 of 10) all play reach, recover, talk.
- "well" is one step: bring ten ash-bloom. Herald tales are handed in across the sea from where they are given.

Plan: give each cluster member one distinct verb or decision using step types that exist (choose, escort,
trial, watch, nest, hunt on the cat), keeping the story. Rewrites within the story are routine; **Ask**
before merging the three herald tales into one or cutting any tale.

### 6. The open world has gaps

Density run (seed 1111): the whole-map share of far samples passes (1%), but there are blanks of 420 m
(basalt), 410 m (forest), 408 m (salt) and 384 m (ash), the rim band is 22% far, and the beacon road's worst
blank is 390 m, against the bible's 200-300 m. Townsfolk walk through buildings (no collision). "I'm stuck"
has no cooldown, works mid-vigil, and does not clear a boat or mount seat.

Plan: tighten the density check to the bible's rule on the beacon road first and fill the gaps there with
existing wayside kinds; then the rim. Stuck: cooldown, refuse in a fight, clear seat.

### 7. Presentation

Hard-coded key hints ("Press K", "Press Q/V") are wrong after rebinding or on a pad; the prologue plays on
Master at 0 dB (Music slider ignored) and about 10 sound players have no bus; the 11-step guide never teaches
fighting, needs, beacon oil or skills.

### 8. Tests do not play quests

No quest is played end to end by a bot (the closest, `debug_fartales`, teleports and fakes events); no co-op
quest test; no host/client disagreement metric; no budgets. The road bot is a time model, so its hours are
estimates. Plan: a quest bot (section "Order of work", step 5) that runs every quest solo and with a
joiner, records the feel metrics and fails on budgets.

### 9. Assets and licences

See `ASSETS_LICENSES.md`. Not allowed under the new rule and in use: the jet flyby (OpenGameArt page says
**GPL 3.0**). Unclear: 4 OpenGameArt sound pages not reachable from here, 3 pages with no licence field
("free to use", "public domain" in text only), the 9 Speeb reveal voice files and the prologue (no source),
`mag_grab_1-2`. AI-made: 4 music tracks (Gemini) and 20 kill lines (Kokoro TTS). Fonts are OFL. Five CC-BY
credits name the wrong author. **Ask** before removing anything.

## Order of work

Smallest risk and largest effect first; each step lands with its own regression check.

1. Co-op catch-up for a joiner (1.1). *Done this session.*
2. Stuck quests: quest items come back (2.2-2.4), herald plates (2.3), abandon (2.1).
3. Fight tells and foe clean-up: wind-ups (3.1), teleport and despawn (3.2 small part), hit reactions (3.3), kill sounds and lines (3.4).
4. Gun feel: hit-stop (4.2), auto climb (4.3), impacts (4.1), explosive scaling (4.5), head zones (4.6), roles (4.4).
5. Quest bot: every quest solo and with a joiner, with metrics and budgets (section 8).
6. Co-op scaling and rewards (1.2-1.5).
7. Quest clusters reworked (section 5), one cluster at a time, bot-checked.
8. Density on the beacon road, then the rim (section 6); "I'm stuck".
9. Presentation (section 7).
Decisions waiting on Steve (1.6, 1.7, 1.8, 3.2 pathing, 5 merges, 9 licences) are worked around until answered.
