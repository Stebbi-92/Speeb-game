# Brelm combat inventory (gun-feel / combat polish pass)

Read-only survey of `/home/user/speeb-game` (Godot 4.3). No repo file was changed. File:line references are to the tree as it was read.
Key files: `scripts/arms_db.gd` (all weapon numbers), `scripts/weapon.gd` (class `Arms`: firing, recoil, melee, hit-stop, blasts, rockets, slugs, grenades), `scripts/streaks.gd` (called-in air support), `scripts/enemy.gd` (class `LesserSpeeb`: every foe, AI, hurt/die), `scripts/foe_traits.gd`, `scripts/foe_body.gd`, `scripts/slump.gd`, `scripts/hud.gd`, `scripts/player.gd`, `scripts/level.gd`, `world/wasteland.gd` (danger tiers, spawns, debug tests), `world/warms.gd` (crafting, parts, work steps), `world/skills.gd`, `world/crowd.gd`, `world/rules.gd`.
`assets/lesser.json` is only cosmetic (82 emoji faces with names and "decrees"). It holds no combat data. Foe stats are in `enemy.gd`.

---

## 0. How damage is computed (needed to read the TTK tables)

* **Gun shot** (`weapon.gd:1297-1452`): `dmg × pellets`, then `× damage_mult × tier_mult × (0.92 if suppressed) × station_mult` (`weapon.gd:1394`). Inside 25 m (`NEAR`, `weapon.gd:1457`) the shot is a hitscan ray. Beyond that it becomes a `Slug` projectile with muzzle speed and drop (`weapon.gd:3924-3995`, `MUZZLE` at 1518, `CALIBER` gravity at 1521).
* **Falloff** (`weapon.gd:1429`, `3974`): `clamp(1.4 - dist/falloff, 0.35, 1.0)`. Damage is full out to 0.4×falloff and reaches the 35% floor at 1.05×falloff. `falloff 0` means no falloff.
* **Head shot**: ×`HEAD_MULT` 1.6 × part `crit` (`weapon.gd:1456`, `1433-1436`). Slugs use a head radius 15% larger than hitscan (`weapon.gd:3980`), so a head shot is easier past 25 m than inside it.
* **Weak/tough by harm kind** (`enemy.gd:2168-2173`): `shot` (pellets>1), `bullet`, `blast`, `fire`, `blade`, `blunt` (blunt falls back to blade).
* **Plate** (`enemy.gd:2130-2141`, `2186-2188`): bullets/shot let through `0.35×pierce²` (blades `0.5×pierce`), the rest is soaked until the plate breaks. Head shots skip plate. Fire and blast also skip plate.
* **Poise** (`enemy.gd:348-352`, `2227-2244`): the poise pool is 40% of max HP (60% for heavies), or `WRules.stagger_at()/0.3` of that in the waste. Blades wear it ×1.5, heavy/blunt/blast ×2, hand cannon ×1.8, a shotgun within 6 m ×1.3. When it breaks, the foe staggers for 1.5 s and takes ×1.3 harm.
* **Danger tiers** (`world/wasteland.gd:5002-5004`): `TIER_HP = [1.0, 1.5, 2.2, 3.0, 3.6]`, `TIER_HARM = [1.0, 1.3, 1.6, 1.9, 2.1]`, `TIER_XP`. Applied at spawn (`wasteland.gd:5328-5345`). Plate is scaled by the same factor. Difficulty adds HP ×0.75/1.0/1.3 (`game.gd:142-143`). Fellowship size adds +7% HP per extra player (`world/crowd.gd:9`). About 1 in 15 foes at danger 3+ is a champion with ×2 HP (`wasteland.gd:5326`, `enemy.gd:2286-2316`).

---

## 1. Weapons

### 1a. Guns (`scripts/arms_db.gd:13-61`)

| id (name) | slot / mode | dmg × pellets | rate (s/shot) | mag | reload | spread (rad, base) | kick | range / falloff | ammo (`world/items.gd:506`) | unlock (trials lvl) / waste recipe (`world/warms.gd:116-142`) | intended role (text) |
|---|---|---|---|---|---|---|---|---|---|---|---|
| shotgun (Pump Shotgun) | primary / pump | 12×8 | 0.70 | 6 | shell 0.45/each | 0.075 | 1.0 | 45 / 25 | shells | 1 / start kit | forgiving close-range one-shot |
| autoshotgun | primary / semi | 9×8 | 0.32 | 7 | shell 0.42/each | 0.085 | 1.1 | 40 / 22 | shells | 9 / scrap 65… | fast close-range shotgun, slow to fill |
| smg | primary / auto | 14 | 0.075 | 30 | mag 2.6 | 0.016 | 0.2 | 85 / 40 | rounds | 7 / scrap 45… | light, steady, short reach |
| machine_gun | primary / auto | 17 | 0.095 | 30 | mag 2.1 | 0.020 | 0.22 | 140 / 70 | rifle | 3 / scrap 60… | climbing stream, short bursts |
| lmg (Belt Gun) | primary / auto, slow 0.85 | 21 | 0.11 | 100 | mag 5.0 | 0.030 | 0.3 | 160 / 80 | rifle | 8 / scrap 75… | suppression, heavy |
| sniper | primary / bolt, zoom 8 | 135 | 1.25 | 5 | mag 2.6 | 0.0 | 1.6 | 400 / none | rifle | 6 / scrap 50… | one heavy round at range |
| rocket | primary / rocket, r 5.5, 38 m/s | 170 (blast) | 0.9 | 1 | mag 2.4 | 0 | 1.4 | 300 / none | rockets | 10 / scrap 80… | splash; self-damage 30% |
| minigun | primary / spin 0.7 s, slow 0.6 | 10 | 0.042 | 200 | mag 4.2 | 0.040 | 0.12 | 110 / 60 | rifle | 12 / scrap 90… | hose |
| flamer | primary / flame, cone 0.88 | 7 /tick (+ground fire) | 0.07 | 100 | mag 3.2 | — | 0 | 10 | fuel | 14 / scrap 55… | short-range area denial |
| pistol | secondary / semi | 18 | 0.16 | 12 | mag 1.3 | 0.012 | 0.35 | 90 / 45 | rounds | 1 / start kit | backup |
| pistol9 (Auto Pistol) | secondary / auto | 13 | 0.05 | 18 | mag 1.5 | 0.022 | 0.28 | 70 / 35 | rounds | 4 / scrap 30… | close-range spray |
| revolver | secondary / semi | 52 | 0.45 | 6 | mag 2.0 | 0.008 | 0.8 | 110 / 60 | rounds | 5 / scrap 24 | slow and sure |
| carbine (Sunglass Carbine) | primary / semi, far | 50 | 0.20 | 15 | mag 2.0 | 0.005 | 0.45 | 240 / 120 | rifle | far only (book_sun) | marksman semi-auto |
| hand_cannon | secondary / semi, far | 17×7 | 0.30 | 2 | mag 1.7 | 0.055 | 1.3 | 40 / 22 | shells | far only (book_domes) | sidearm shotgun; staggers heavies |

Magazine is ×1.5 with ext_mag and +15% per work step (`weapon.gd:251-256`).

**Spread and bloom** (`weapon.gd:541-557`): hip multiplier ×1.3 (pump), ×2.6 (bolt), ×1.9 (all others). ADS multiplier comes from the sight's `spread` (`arms_db.gd:SIGHTS`): iron 0.6, red dot 0.35, scope 0.15, and so on. Red-dot family and foregrip each ×0.85. Moving faster than 3 m/s ×1.4. Autos also ×(1+0.6·_climb), and every gun ×(1+bloom·(1-0.8·aim)). Bloom grows by `kick×0.12` per auto shot or `kick×0.45` per semi shot, capped at 1.6 (`weapon.gd:1334`), and decays at (2.2+2·aim)/s (`weapon.gd:585`). Gun skill multiplies spread by 1.45 at rank 0 and 1.0 at rank 9 (`world/skills.gd:319`, `352`).

**Recoil** (`weapon.gd:1316-1333`):
* Visual kick on the gun model: `_kick += kick` (×0.35 on autos).
* Camera trauma: `shake(0.18·kick·(1-0.5·aim)·steady)`. The shotgun adds +0.05 (`1338`).
* Pitch climb, semi/pump/bolt: `0.045·kick·(1-0.5·aim)·steady` rad per shot.
* Pitch climb, auto/spin: `(0.008 + 0.006·_climb)·steady`, where `_climb += 0.1` per shot and decays at 1.5/s (`584`). **This ignores `kick` entirely** (see the issues below).
* Yaw: a fixed per-gun pattern, `pattern[i]·kick·0.011·(1-0.45·aim)` (`weapon.gd:560-568`, `1331`).
* Recovery: only `_pull`, capped at 0.4 rad, is returned, and only at 60% (`weapon.gd:591-595`).
* Foregrip makes `steady` 0.65 and crouching takes off 15%.

Sway: `weapon.gd:1061-1079`. Scope breath hold: `1038-1059`.

### 1b. Blades (`arms_db.gd:65-75`, `weapon.gd:1666-1790`)

| id | dmg | rate (cooldown s) | reach | arc (lower = wider) | pierce | harm | unlock / recipe | role |
|---|---|---|---|---|---|---|---|---|
| knife | 26 | 0.24 | 2.2 | 0.75 | 1 | blade, back ×2.5 | 2 / scrap 6 | backstab |
| hatchet | 42 | 0.60 | 2.6 | 0.6 (default) | 1 | blade | 1 / start | starter |
| machete | 40 | 0.38 | 2.8 | 0.5 | 1 | blade | 4 | swarm clearing |
| sword | 66 | 0.48 | 3.0 | 0.55 | 1 | blade | 6 | general |
| sledge | 100 | 1.10 | 2.9 | 0.6 | 2.0 | blunt | 9 | anti-plate |
| glaive | 120 | 0.85 | 3.6 | 0.45 | 1.5 | blade | 16 | reach + plate |
| battle_axe | 125 | 0.95 | 3.2 | 0.30 | 1 | blade | 11 | widest sweep |
| war_pick (far) | 150 | 0.90 | 3.0 | 0.4 | 2.5 | blunt + freezes a lesser foe for 0.6 s per hit (`enemy.gd:2163`) | far only | anti-plate |

* A heavy swing needs the button held 0.4 s. It does ×2.2 damage, +0.4 reach, a 0.1 wider arc, ×1.5 cooldown, and costs 24 stamina against 8 for a light one (`weapon.gd:1666-1712`).
* The hit lands 0.12 s (light) or 0.24 s (heavy) after release.
* Guard: hold aim. A perfect guard in the first 0.25 s parries the blow.

### 1c. Thrown and kits (`arms_db.gd:77-86`, `weapon.gd:1792-1851`)

| id | dmg | radius | other | unlock | scales with tier? |
|---|---|---|---|---|---|
| frag | 150 blast (edge ×0.25) | 6 | 2.2 s fuse, carry 2 | 1 | **No**: only `damage_mult` (`weapon.gd:1814`) |
| incendiary | 14/tick fire pool | 5 | burns 7 s | 7 | No |
| mine | 140 blast | 4.5 | armed after 1.5 s | 8 | No (`weapon.gd:1845`) |
| flare / bandages | — | — | reveal / heal 40 | 4 / 2 | — |

### 1d. Called-in weapons: kill streaks (`scripts/streaks.gd`, readied in `level.gd:127-137`)

| streak | kills without falling | effect | numbers |
|---|---|---|---|
| Airstrike | 15 | 2 jets, 8 bombs along a line, 6 m apart | `Arms.blast` r7, 220 each (`streaks.gd:61`) |
| Gun Run | 25 | 34 impacts along 60 m; harm on every 2nd | 95 to each foe within 3.2 m (`streaks.gd:91-97`), harm kind "" (skips weak/tough **and plate**) |
| Gunship | 40 | 32 s orbit, r 26 m | cannon 26 per 0.22 s (≈118 DPS) on the foe nearest the mark (`streaks.gd:173-175`); missile r5, 160 every 5 s (`182`) |

Streak damage is flat: no `damage_mult`, no tier scaling. A danger-5 Ash Lion has 1152 HP and a danger-5 knight has 864 HP + 576 plate, so the 220-damage airstrike falls off sharply late in the game. In the waste, the rule `air == 0` turns streaks off (`level.gd:129`).

### 1e. DPS and time-to-kill

Method: body shots, every pellet lands (which really holds only within about 5 m at hip spread; see the 30 m table), base numbers (no skills, work steps, parts or crits). Weak/tough and plate are applied. TTK = (shots-1)×rate + reloads (shell guns reload shell by shell); minigun adds its 0.7 s spin-up. Cells are `seconds (shots)`.
Foe HP is the `enemy.gd` value × `TIER_HP`. `*` marks plated foes (plate ×tier). `idol(side)` assumes a shot from the side (a frontal shot does ×0.12). Calculator: `/tmp/inv_calc/ttk.py`, outside the repo.

#### Sustained/burst DPS (base, close, body, x1 multipliers)

| weapon | dmg/shot | burst DPS | sustained DPS (incl. reload) | mag time | falloff full-dmg to / floor at |
|---|---|---|---|---|---|
| shotgun | 96 | 137 | 83 | 4.2s | 10 m / 26 m |
| autoshotgun | 72 | 225 | 97 | 2.2s | 9 m / 23 m |
| smg | 14 | 187 | 87 | 2.2s | 16 m / 42 m |
| machine_gun | 17 | 179 | 103 | 2.9s | 28 m / 74 m |
| lmg | 21 | 191 | 131 | 11.0s | 32 m / 84 m |
| sniper | 135 | 108 | 76 | 6.2s | none |
| rocket | 170 | 189 | 52 | 0.9s | none |
| minigun | 10 | 238 | 159 | 8.4s | 24 m / 63 m |
| flamer | 7 | 100 | 69 | 7.0s | none |
| pistol | 18 | 112 | 67 | 1.9s | 18 m / 47 m |
| pistol9 | 13 | 260 | 98 | 0.9s | 14 m / 37 m |
| revolver | 52 | 116 | 66 | 2.7s | 24 m / 63 m |
| carbine | 50 | 250 | 150 | 3.0s | 48 m / 126 m |
| hand_cannon | 119 | 397 | 103 | 0.6s | 9 m / 23 m |
| knife (light/heavy) | 26/57 | 108/75 | stamina-limited | — | reach |
| hatchet (light/heavy) | 42/92 | 70/71 | stamina-limited | — | reach |
| machete (light/heavy) | 40/88 | 105/91 | stamina-limited | — | reach |
| sword (light/heavy) | 66/145 | 138/130 | stamina-limited | — | reach |
| sledge (light/heavy) | 100/220 | 91/107 | stamina-limited | — | reach |
| glaive (light/heavy) | 120/264 | 141/158 | stamina-limited | — | reach |
| battle_axe (light/heavy) | 125/275 | 132/151 | stamina-limited | — | reach |
| war_pick (light/heavy) | 150/330 | 167/189 | stamina-limited | — | reach |
#### Danger 1, close range (all pellets hit, full damage, body shots, no skills/tiers)

| weapon | swarm | box_cat | spitter | saltbone | spider | hollow | rusher | unlit_gun* | howler | unlit_blade* | idol(side) | brute | knight* | elite | colossus |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| shotgun | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.70s (2) | 0.70s (2) | 2.10s (4) | 3.50s (6) | 2.80s (5) | 2.80s (5) |
| autoshotgun | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.32s (2) | 0.00s (1) | 0.32s (2) | 0.64s (3) | 1.28s (5) | 5.18s (8) | 1.60s (6) | 1.92s (7) |
| smg | 0.00s (1) | 0.07s (2) | 0.07s (2) | 0.30s (5) | 0.22s (4) | 0.22s (4) | 0.30s (5) | 0.38s (6) | 0.22s (4) | 0.67s (10) | 0.45s (7) | 1.35s (19) | 2.10s (29) | 1.65s (23) | 6.20s (49) |
| machine_gun | 0.00s (1) | 0.00s (1) | 0.10s (2) | 0.29s (4) | 0.29s (4) | 0.29s (4) | 0.29s (4) | 0.38s (5) | 0.19s (3) | 0.67s (8) | 0.47s (6) | 1.43s (16) | 2.19s (24) | 1.71s (19) | 5.90s (41) |
| lmg | 0.00s (1) | 0.00s (1) | 0.11s (2) | 0.33s (4) | 0.22s (3) | 0.22s (3) | 0.22s (3) | 0.33s (4) | 0.22s (3) | 0.66s (7) | 0.44s (5) | 1.32s (13) | 2.09s (20) | 1.65s (16) | 3.52s (33) |
| sniper | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.25s (2) | 2.50s (3) | 2.50s (3) | 8.85s (6) |
| rocket | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 3.30s (2) | 3.30s (2) | 3.30s (2) |
| minigun | 0.74s (2) | 0.74s (2) | 0.78s (3) | 0.95s (7) | 0.91s (6) | 0.91s (6) | 0.91s (6) | 0.99s (8) | 0.87s (5) | 1.25s (14) | 1.04s (9) | 1.79s (27) | 2.34s (40) | 2.00s (32) | 3.56s (69) |
| flamer | 0.00s (1) | 0.07s (2) | 0.35s (6) | 0.35s (6) | 0.21s (4) | 0.28s (5) | 0.56s (9) | 0.56s (9) | 1.12s (17) | 0.84s (13) | 0.84s (13) | 2.03s (30) | 2.38s (35) | 4.55s (66) | 3.64s (53) |
| pistol | 0.00s (1) | 0.00s (1) | 0.16s (2) | 0.48s (4) | 0.48s (4) | 0.48s (4) | 0.48s (4) | 0.64s (5) | 0.32s (3) | 1.12s (8) | 0.64s (5) | 3.54s (15) | 4.82s (23) | 4.02s (18) | 9.98s (39) |
| pistol9 | 0.00s (1) | 0.05s (2) | 0.10s (3) | 0.25s (6) | 0.20s (5) | 0.20s (5) | 0.20s (5) | 0.25s (6) | 0.15s (4) | 0.50s (11) | 0.30s (7) | 2.50s (21) | 3.00s (31) | 2.70s (25) | 5.60s (53) |
| revolver | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.45s (2) | 0.45s (2) | 0.45s (2) | 0.45s (2) | 0.45s (2) | 0.00s (1) | 0.90s (3) | 0.45s (2) | 2.25s (6) | 5.15s (8) | 4.70s (7) | 9.85s (14) |
| carbine | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.20s (2) | 0.20s (2) | 0.20s (2) | 0.20s (2) | 0.20s (2) | 0.00s (1) | 0.40s (3) | 0.20s (2) | 1.00s (6) | 1.40s (8) | 1.20s (7) | 2.60s (14) |
| hand_cannon | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.30s (2) | 0.30s (2) | 2.30s (3) | 4.60s (5) | 2.60s (4) | 4.60s (5) |
| knife | 0.00s (1) | 0.00s (1) | 0.24s (2) | 0.00s (1) | 0.24s (2) | 0.48s (3) | 0.48s (3) | 0.48s (3) | 0.48s (3) | 1.20s (6) | 0.48s (3) | 1.20s (6) | 3.60s (16) | 2.88s (13) | 5.52s (24) |
| knife heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.76s (2) | 0.76s (2) | 0.76s (2) | 1.52s (3) | 0.76s (2) | 1.52s (3) | 4.56s (7) | 3.80s (6) | 7.60s (11) |
| hatchet | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.60s (2) | 0.60s (2) | 0.60s (2) | 0.60s (2) | 0.60s (2) | 1.80s (4) | 0.60s (2) | 1.80s (4) | 5.40s (10) | 4.20s (8) | 8.40s (15) |
| hatchet heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.30s (2) | 0.00s (1) | 1.30s (2) | 5.20s (5) | 3.90s (4) | 7.80s (7) |
| machete | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.38s (2) | 0.38s (2) | 0.38s (2) | 0.38s (2) | 0.38s (2) | 1.14s (4) | 0.38s (2) | 1.14s (4) | 3.42s (10) | 2.66s (8) | 5.32s (15) |
| machete heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.97s (2) | 0.00s (1) | 0.97s (2) | 3.88s (5) | 2.91s (4) | 5.82s (7) |
| sword | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.48s (2) | 0.48s (2) | 0.96s (3) | 0.00s (1) | 0.96s (3) | 2.88s (7) | 1.92s (5) | 4.32s (10) |
| sword heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 2.24s (3) | 2.24s (3) | 4.48s (5) |
| sledge | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.10s (2) | 2.20s (3) | 3.30s (4) | 5.50s (6) |
| sledge heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 2.05s (2) | 2.05s (2) | 4.10s (3) |
| glaive | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.85s (2) | 1.70s (3) | 1.70s (3) | 3.40s (5) |
| glaive heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.67s (2) | 1.67s (2) | 3.35s (3) |
| battle_axe | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.95s (2) | 0.00s (1) | 0.95s (2) | 2.85s (4) | 1.90s (3) | 3.80s (5) |
| battle_axe heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.82s (2) | 1.82s (2) | 3.65s (3) |
| war_pick | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.90s (2) | 1.80s (3) | 2.70s (4) |
| war_pick heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.75s (2) |

#### Danger 3 (HP x2.2), close range

| weapon | swarm | box_cat | spitter | saltbone | spider | hollow | rusher | unlit_gun* | howler | unlit_blade* | idol(side) | brute | knight* | elite | colossus |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| shotgun | 0.00s (1) | 0.00s (1) | 0.70s (2) | 0.00s (1) | 0.70s (2) | 0.70s (2) | 0.70s (2) | 1.40s (3) | 0.70s (2) | 2.10s (4) | 2.10s (4) | 8.30s (9) | 14.50s (14) | 9.00s (10) | 9.70s (11) |
| autoshotgun | 0.00s (1) | 0.00s (1) | 0.32s (2) | 0.00s (1) | 0.32s (2) | 0.32s (2) | 0.32s (2) | 0.64s (3) | 0.64s (3) | 1.28s (5) | 1.28s (5) | 6.14s (11) | 11.32s (18) | 7.10s (14) | 10.36s (15) |
| smg | 0.07s (2) | 0.15s (3) | 0.30s (5) | 0.75s (11) | 0.60s (9) | 0.60s (9) | 0.67s (10) | 0.82s (12) | 0.53s (8) | 1.57s (22) | 1.05s (15) | 5.67s (42) | 9.85s (63) | 6.35s (51) | 15.83s (108) |
| machine_gun | 0.10s (2) | 0.19s (3) | 0.29s (4) | 0.76s (9) | 0.67s (8) | 0.67s (8) | 0.67s (8) | 0.85s (10) | 0.57s (7) | 1.61s (18) | 1.04s (12) | 5.24s (34) | 6.95s (52) | 6.00s (42) | 12.56s (89) |
| lmg | 0.11s (2) | 0.11s (2) | 0.22s (3) | 0.66s (7) | 0.55s (6) | 0.55s (6) | 0.66s (7) | 0.77s (8) | 0.44s (5) | 1.54s (15) | 0.99s (10) | 2.97s (28) | 4.51s (42) | 3.63s (34) | 7.81s (72) |
| sniper | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.25s (2) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.25s (2) | 0.00s (1) | 2.50s (3) | 1.25s (2) | 5.00s (5) | 10.10s (7) | 8.85s (6) | 18.95s (12) |
| rocket | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 6.60s (3) | 6.60s (3) | 6.60s (3) | 9.90s (4) |
| minigun | 0.78s (3) | 0.83s (4) | 0.91s (6) | 1.29s (15) | 1.20s (13) | 1.20s (13) | 1.25s (14) | 1.37s (17) | 1.12s (11) | 1.92s (30) | 1.50s (20) | 3.09s (58) | 4.35s (88) | 3.64s (71) | 7.00s (151) |
| flamer | 0.07s (2) | 0.21s (4) | 0.77s (12) | 0.84s (13) | 0.42s (7) | 0.63s (10) | 1.26s (19) | 1.26s (19) | 2.52s (37) | 1.82s (27) | 1.96s (29) | 4.62s (67) | 5.25s (76) | 13.21s (144) | 11.32s (117) |
| pistol | 0.16s (2) | 0.16s (2) | 0.48s (4) | 1.28s (9) | 0.96s (7) | 0.96s (7) | 1.12s (8) | 1.44s (10) | 0.80s (6) | 3.86s (17) | 1.76s (12) | 7.72s (33) | 12.88s (49) | 10.14s (40) | 21.08s (84) |
| pistol9 | 0.10s (3) | 0.10s (3) | 0.20s (5) | 0.55s (12) | 0.45s (10) | 0.45s (10) | 0.50s (11) | 0.60s (13) | 0.35s (8) | 2.60s (23) | 0.75s (16) | 5.20s (45) | 7.85s (68) | 7.20s (55) | 14.80s (117) |
| revolver | 0.00s (1) | 0.00s (1) | 0.45s (2) | 0.90s (3) | 0.90s (3) | 0.90s (3) | 0.90s (3) | 1.35s (4) | 0.45s (2) | 2.25s (6) | 1.35s (4) | 6.95s (12) | 11.20s (17) | 9.85s (14) | 21.05s (30) |
| carbine | 0.00s (1) | 0.00s (1) | 0.20s (2) | 0.40s (3) | 0.40s (3) | 0.40s (3) | 0.40s (3) | 0.60s (4) | 0.40s (3) | 1.00s (6) | 0.60s (4) | 2.20s (12) | 5.40s (18) | 2.80s (15) | 10.00s (31) |
| hand_cannon | 0.00s (1) | 0.00s (1) | 0.30s (2) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.30s (2) | 0.30s (2) | 2.30s (3) | 2.30s (3) | 6.90s (7) | 11.50s (11) | 7.20s (8) | 9.20s (9) |
| knife | 0.24s (2) | 0.24s (2) | 0.72s (4) | 0.48s (3) | 0.72s (4) | 0.96s (5) | 1.20s (6) | 1.20s (6) | 1.20s (6) | 2.64s (12) | 1.20s (6) | 2.64s (12) | 7.92s (34) | 6.48s (28) | 12.00s (51) |
| knife heavy | 0.00s (1) | 0.00s (1) | 0.76s (2) | 0.00s (1) | 0.76s (2) | 1.52s (3) | 1.52s (3) | 1.52s (3) | 1.52s (3) | 3.80s (6) | 1.52s (3) | 3.80s (6) | 11.40s (16) | 9.12s (13) | 17.48s (24) |
| hatchet | 0.00s (1) | 0.00s (1) | 0.60s (2) | 0.60s (2) | 1.20s (3) | 1.20s (3) | 1.80s (4) | 1.80s (4) | 1.80s (4) | 4.20s (8) | 1.80s (4) | 4.20s (8) | 12.00s (21) | 9.60s (17) | 18.60s (32) |
| hatchet heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.30s (2) | 1.30s (2) | 1.30s (2) | 1.30s (2) | 1.30s (2) | 3.90s (4) | 1.30s (2) | 3.90s (4) | 11.70s (10) | 9.10s (8) | 18.20s (15) |
| machete | 0.00s (1) | 0.00s (1) | 0.76s (3) | 0.38s (2) | 0.76s (3) | 1.14s (4) | 1.14s (4) | 1.14s (4) | 1.14s (4) | 2.66s (8) | 1.14s (4) | 2.66s (8) | 7.98s (22) | 6.46s (18) | 12.16s (33) |
| machete heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.97s (2) | 0.97s (2) | 0.97s (2) | 0.97s (2) | 0.97s (2) | 2.91s (4) | 0.97s (2) | 2.91s (4) | 8.73s (10) | 6.79s (8) | 14.55s (16) |
| sword | 0.00s (1) | 0.00s (1) | 0.48s (2) | 0.00s (1) | 0.48s (2) | 0.48s (2) | 0.48s (2) | 0.96s (3) | 0.96s (3) | 1.92s (5) | 0.96s (3) | 1.92s (5) | 6.24s (14) | 4.80s (11) | 9.60s (21) |
| sword heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.12s (2) | 1.12s (2) | 2.24s (3) | 0.00s (1) | 2.24s (3) | 6.72s (7) | 4.48s (5) | 10.08s (10) |
| sledge | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.10s (2) | 1.10s (2) | 1.10s (2) | 1.10s (2) | 1.10s (2) | 1.10s (2) | 3.30s (4) | 5.50s (6) | 7.70s (8) | 14.30s (14) |
| sledge heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 2.05s (2) | 4.10s (3) | 6.15s (4) | 10.25s (6) |
| glaive | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.85s (2) | 0.85s (2) | 0.85s (2) | 0.85s (2) | 1.70s (3) | 0.85s (2) | 1.70s (3) | 4.25s (6) | 4.25s (6) | 8.50s (11) |
| glaive heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.67s (2) | 3.35s (3) | 3.35s (3) | 6.70s (5) |
| battle_axe | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.95s (2) | 0.95s (2) | 0.95s (2) | 1.90s (3) | 0.95s (2) | 1.90s (3) | 6.65s (8) | 4.75s (6) | 9.50s (11) |
| battle_axe heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.82s (2) | 0.00s (1) | 1.82s (2) | 5.47s (4) | 3.65s (3) | 7.30s (5) |
| war_pick | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.90s (2) | 0.90s (2) | 0.00s (1) | 1.80s (3) | 2.70s (4) | 3.60s (5) | 7.20s (9) |
| war_pick heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.75s (2) | 3.50s (3) | 5.25s (4) |

#### Danger 5 (HP x3.6), close range

| weapon | swarm | box_cat | spitter | saltbone | spider | hollow | rusher | unlit_gun* | howler | unlit_blade* | idol(side) | brute | knight* | elite | colossus |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| shotgun | 0.00s (1) | 0.00s (1) | 1.40s (3) | 0.70s (2) | 0.70s (2) | 0.70s (2) | 0.70s (2) | 2.10s (4) | 1.40s (3) | 3.50s (6) | 3.50s (6) | 14.50s (14) | 22.80s (22) | 15.90s (16) | 17.30s (18) |
| autoshotgun | 0.00s (1) | 0.00s (1) | 0.64s (3) | 0.32s (2) | 0.64s (3) | 0.64s (3) | 0.64s (3) | 1.28s (5) | 0.96s (4) | 1.92s (7) | 5.18s (8) | 11.32s (18) | 20.72s (29) | 15.54s (22) | 16.18s (24) |
| smg | 0.22s (4) | 0.30s (5) | 0.45s (7) | 1.27s (18) | 1.05s (15) | 1.05s (15) | 1.12s (16) | 1.43s (20) | 0.82s (12) | 5.15s (35) | 1.72s (24) | 10.22s (68) | 15.45s (103) | 11.35s (83) | 26.20s (177) |
| machine_gun | 0.19s (3) | 0.29s (4) | 0.47s (6) | 1.33s (15) | 1.04s (12) | 1.04s (12) | 1.14s (13) | 1.43s (16) | 0.85s (10) | 2.66s (29) | 1.80s (20) | 7.32s (56) | 12.18s (85) | 10.57s (68) | 22.18s (146) |
| lmg | 0.22s (3) | 0.22s (3) | 0.44s (5) | 1.21s (12) | 0.99s (10) | 0.99s (10) | 1.10s (11) | 1.32s (13) | 0.77s (8) | 2.53s (24) | 1.65s (16) | 4.95s (46) | 7.48s (69) | 5.94s (55) | 17.87s (118) |
| sniper | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.25s (2) | 1.25s (2) | 1.25s (2) | 1.25s (2) | 1.25s (2) | 1.25s (2) | 3.75s (4) | 2.50s (3) | 10.10s (7) | 17.70s (11) | 12.60s (9) | 30.30s (19) |
| rocket | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 3.30s (2) | 3.30s (2) | 3.30s (2) | 3.30s (2) | 3.30s (2) | 3.30s (2) | 9.90s (4) | 9.90s (4) | 13.20s (5) | 19.80s (7) |
| minigun | 0.87s (5) | 0.91s (6) | 1.08s (10) | 1.67s (24) | 1.50s (20) | 1.50s (20) | 1.58s (22) | 1.83s (28) | 1.37s (17) | 2.72s (49) | 2.04s (33) | 4.65s (95) | 6.71s (144) | 5.53s (116) | 15.23s (247) |
| flamer | 0.21s (4) | 0.35s (6) | 1.33s (20) | 1.40s (21) | 0.77s (12) | 1.05s (16) | 2.10s (31) | 2.10s (31) | 4.20s (61) | 3.01s (44) | 3.22s (47) | 10.69s (108) | 11.81s (124) | 22.85s (236) | 16.43s (190) |
| pistol | 0.32s (3) | 0.48s (4) | 0.80s (6) | 3.38s (14) | 1.60s (11) | 1.60s (11) | 1.76s (12) | 3.70s (16) | 1.44s (10) | 6.76s (27) | 4.02s (18) | 13.52s (53) | 20.60s (81) | 16.58s (64) | 36.22s (138) |
| pistol9 | 0.15s (4) | 0.20s (5) | 0.35s (8) | 2.40s (19) | 0.75s (16) | 0.75s (16) | 0.80s (17) | 2.50s (21) | 0.60s (13) | 4.85s (38) | 2.70s (25) | 9.60s (73) | 14.50s (111) | 10.40s (89) | 24.45s (190) |
| revolver | 0.00s (1) | 0.45s (2) | 0.45s (2) | 1.80s (5) | 1.35s (4) | 1.35s (4) | 1.80s (5) | 2.25s (6) | 1.35s (4) | 6.05s (10) | 4.70s (7) | 14.10s (19) | 20.15s (28) | 15.90s (23) | 35.15s (48) |
| carbine | 0.00s (1) | 0.20s (2) | 0.20s (2) | 0.80s (5) | 0.60s (4) | 0.60s (4) | 0.80s (5) | 1.00s (6) | 0.60s (4) | 1.80s (10) | 1.20s (7) | 5.60s (19) | 7.60s (29) | 6.60s (24) | 15.80s (50) |
| hand_cannon | 0.00s (1) | 0.00s (1) | 0.30s (2) | 0.00s (1) | 0.30s (2) | 0.30s (2) | 0.30s (2) | 2.30s (3) | 2.30s (3) | 4.60s (5) | 4.60s (5) | 11.50s (11) | 18.70s (18) | 13.80s (13) | 16.10s (15) |
| knife | 0.24s (2) | 0.48s (3) | 1.20s (6) | 0.72s (4) | 1.44s (7) | 1.68s (8) | 1.92s (9) | 2.16s (10) | 2.16s (10) | 4.32s (19) | 1.92s (9) | 4.56s (20) | 13.20s (56) | 10.56s (45) | 19.92s (84) |
| knife heavy | 0.00s (1) | 0.76s (2) | 1.52s (3) | 0.76s (2) | 1.52s (3) | 2.28s (4) | 2.28s (4) | 3.04s (5) | 3.04s (5) | 6.08s (9) | 3.04s (5) | 6.08s (9) | 19.00s (26) | 15.20s (21) | 28.12s (38) |
| hatchet | 0.60s (2) | 0.60s (2) | 1.80s (4) | 1.20s (3) | 1.80s (4) | 2.40s (5) | 3.00s (6) | 3.00s (6) | 3.00s (6) | 6.60s (12) | 3.00s (6) | 6.60s (12) | 20.40s (35) | 16.20s (28) | 30.60s (52) |
| hatchet heavy | 0.00s (1) | 0.00s (1) | 1.30s (2) | 0.00s (1) | 1.30s (2) | 2.60s (3) | 2.60s (3) | 2.60s (3) | 2.60s (3) | 6.50s (6) | 2.60s (3) | 6.50s (6) | 19.50s (16) | 15.60s (13) | 29.90s (24) |
| machete | 0.38s (2) | 0.38s (2) | 1.14s (4) | 0.76s (3) | 1.14s (4) | 1.52s (5) | 1.90s (6) | 2.28s (7) | 2.28s (7) | 4.56s (13) | 1.90s (6) | 4.56s (13) | 13.30s (36) | 10.64s (29) | 20.14s (54) |
| machete heavy | 0.00s (1) | 0.00s (1) | 0.97s (2) | 0.97s (2) | 0.97s (2) | 1.94s (3) | 1.94s (3) | 1.94s (3) | 1.94s (3) | 4.85s (6) | 1.94s (3) | 4.85s (6) | 15.52s (17) | 12.61s (14) | 23.28s (25) |
| sword | 0.00s (1) | 0.00s (1) | 0.96s (3) | 0.48s (2) | 0.96s (3) | 0.96s (3) | 1.44s (4) | 1.44s (4) | 1.44s (4) | 3.36s (8) | 1.44s (4) | 3.36s (8) | 10.08s (22) | 8.16s (18) | 15.36s (33) |
| sword heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.12s (2) | 1.12s (2) | 1.12s (2) | 1.12s (2) | 1.12s (2) | 3.36s (4) | 1.12s (2) | 3.36s (4) | 10.08s (10) | 7.84s (8) | 15.68s (15) |
| sledge | 0.00s (1) | 0.00s (1) | 1.10s (2) | 0.00s (1) | 1.10s (2) | 1.10s (2) | 2.20s (3) | 1.10s (2) | 2.20s (3) | 3.30s (4) | 2.20s (3) | 5.50s (6) | 8.80s (9) | 12.10s (12) | 23.10s (22) |
| sledge heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 2.05s (2) | 2.05s (2) | 2.05s (2) | 4.10s (3) | 6.15s (4) | 10.25s (6) | 18.45s (10) |
| glaive | 0.00s (1) | 0.00s (1) | 0.85s (2) | 0.00s (1) | 0.85s (2) | 0.85s (2) | 0.85s (2) | 0.85s (2) | 1.70s (3) | 2.55s (4) | 0.85s (2) | 3.40s (5) | 7.65s (10) | 7.65s (10) | 14.45s (18) |
| glaive heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.67s (2) | 0.00s (1) | 1.67s (2) | 6.70s (5) | 6.70s (5) | 13.40s (9) |
| battle_axe | 0.00s (1) | 0.00s (1) | 0.95s (2) | 0.00s (1) | 0.95s (2) | 0.95s (2) | 0.95s (2) | 0.95s (2) | 1.90s (3) | 2.85s (4) | 0.95s (2) | 3.80s (5) | 10.45s (12) | 8.55s (10) | 16.15s (18) |
| battle_axe heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.82s (2) | 0.00s (1) | 1.82s (2) | 9.12s (6) | 7.30s (5) | 12.77s (8) |
| war_pick | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.90s (2) | 0.90s (2) | 0.90s (2) | 0.90s (2) | 0.90s (2) | 1.80s (3) | 0.90s (2) | 2.70s (4) | 4.50s (6) | 6.30s (8) | 12.60s (15) |
| war_pick heavy | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.75s (2) | 3.50s (3) | 5.25s (4) | 10.50s (7) |

#### Danger 1 at 30 m (falloff applied; pellet guns assume 60% of pellets land)

| weapon | swarm | box_cat | spitter | saltbone | spider | hollow | rusher | unlit_gun* | howler | unlit_blade* | idol(side) | brute | knight* | elite | colossus |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| shotgun | 0.00s (1) | 0.00s (1) | 1.40s (3) | 0.70s (2) | 1.40s (3) | 1.40s (3) | 1.40s (3) | 2.80s (5) | 2.10s (4) | 6.90s (7) | 7.60s (8) | 17.30s (18) | 30.40s (29) | 22.80s (22) | 24.20s (24) |
| autoshotgun | 0.00s (1) | 0.00s (1) | 0.96s (4) | 0.64s (3) | 0.64s (3) | 0.96s (4) | 0.96s (4) | 1.60s (6) | 1.28s (5) | 5.50s (9) | 5.82s (10) | 16.18s (24) | 26.54s (38) | 20.72s (29) | 21.68s (32) |
| smg | 0.07s (2) | 0.07s (2) | 0.15s (3) | 0.53s (8) | 0.45s (7) | 0.45s (7) | 0.45s (7) | 0.60s (9) | 0.38s (6) | 1.05s (15) | 0.67s (10) | 2.10s (29) | 5.83s (44) | 5.22s (36) | 10.82s (76) |
| machine_gun | 0.00s (1) | 0.00s (1) | 0.10s (2) | 0.38s (5) | 0.29s (4) | 0.29s (4) | 0.29s (4) | 0.38s (5) | 0.19s (3) | 0.76s (9) | 0.47s (6) | 1.43s (16) | 2.28s (25) | 1.80s (20) | 6.00s (42) |
| lmg | 0.00s (1) | 0.00s (1) | 0.11s (2) | 0.33s (4) | 0.22s (3) | 0.22s (3) | 0.22s (3) | 0.33s (4) | 0.22s (3) | 0.66s (7) | 0.44s (5) | 1.32s (13) | 2.09s (20) | 1.65s (16) | 3.52s (33) |
| sniper | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 1.25s (2) | 2.50s (3) | 2.50s (3) | 8.85s (6) |
| rocket | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.00s (1) | 3.30s (2) | 3.30s (2) | 3.30s (2) |
| minigun | 0.74s (2) | 0.74s (2) | 0.83s (4) | 0.99s (8) | 0.95s (7) | 0.95s (7) | 0.95s (7) | 1.04s (9) | 0.91s (6) | 1.29s (15) | 1.08s (10) | 1.92s (30) | 2.55s (45) | 2.17s (36) | 3.89s (77) |
| flamer | — | — | — | — | — | — | — | — | — | — | — | — | — | — | — |
| pistol | 0.00s (1) | 0.16s (2) | 0.32s (3) | 0.80s (6) | 0.64s (5) | 0.64s (5) | 0.64s (5) | 0.80s (6) | 0.48s (4) | 1.60s (11) | 0.96s (7) | 4.34s (20) | 7.40s (31) | 6.44s (25) | 13.36s (52) |
| pistol9 | 0.05s (2) | 0.10s (3) | 0.15s (4) | 0.45s (10) | 0.35s (8) | 0.35s (8) | 0.40s (9) | 0.50s (11) | 0.30s (7) | 2.45s (20) | 0.60s (13) | 4.85s (38) | 7.30s (57) | 5.25s (46) | 12.35s (98) |
| revolver | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.45s (2) | 0.45s (2) | 0.45s (2) | 0.45s (2) | 0.45s (2) | 0.00s (1) | 0.90s (3) | 0.45s (2) | 2.25s (6) | 5.60s (9) | 4.70s (7) | 10.30s (15) |
| carbine | 0.00s (1) | 0.00s (1) | 0.00s (1) | 0.20s (2) | 0.20s (2) | 0.20s (2) | 0.20s (2) | 0.20s (2) | 0.00s (1) | 0.40s (3) | 0.20s (2) | 1.00s (6) | 1.40s (8) | 1.20s (7) | 2.60s (14) |
| hand_cannon | 0.00s (1) | 0.00s (1) | 2.30s (3) | 0.30s (2) | 0.30s (2) | 0.30s (2) | 0.30s (2) | 2.60s (4) | 2.30s (3) | 4.90s (6) | 6.90s (7) | 16.10s (15) | 25.30s (23) | 18.70s (18) | 21.00s (20) |


### 1f. Overlaps, dominated weapons, and numbers that look off

**Role overlaps and dominated weapons**
1. **SMG is close to strictly dominated by the Machine Gun.**
   * Burst DPS is about equal (187 vs 179).
   * The MG has more range (140 vs 85), more falloff (70 vs 40), a faster reload (2.1 vs 2.6), the same 30-round magazine and more mounts.
   * The MG also unlocks *earlier* (lvl 3 vs 7, `arms_db.gd:17-22`).
   * The SMG only wins on kick (0.2 vs 0.22) and spread (0.016 vs 0.02). Neither matters for autos, because vertical climb ignores kick (see below).
   * Both sit in the same TTK band against every foe, which is the 0.2-0.4 s band at danger 1.
2. **The Autoshotgun dominates the Pump Shotgun** in DPS (225 vs 137 burst, 97 vs 83 sustained), with a bigger magazine and the same shell reload. The pump keeps only its 96-damage one-shot (vs 72). Above danger 1 both need 2+ shots on the same foes, so the pump's niche disappears.
3. **The Auto Pistol (secondary) has the highest burst DPS of any bullet gun (260)**. That beats the LMG (191), the minigun (238) and the MG (179). Its 18 rounds empty in 0.9 s. It unlocks at lvl 4. A sidearm should not out-burst every primary hose.
4. **The Hand Cannon (secondary, far)** fires 119 damage per trigger at 0.3 s (397 burst DPS) and adds a poise-wear bonus. It out-hits both primary shotguns, so the shotgun slot loses its point once it is made.
5. **The Sunglass Carbine dominates the long-gun family.** It does 50 damage every 0.2 s (250 DPS), with 240 m range, a 120 m falloff and 0.005 spread. Its TTK beats the MG, LMG, revolver and sniper against everything but one-shot targets. It is also the loudest gun (`SHOT_DB` 12.0, `weapon.gd:1158`). As an end-game reward that is defensible, but the sniper loses its role once you have it.
6. **The Minigun and the Belt Gun (LMG)** share the "hose" role and TTK band. The minigun wins on DPS (238/159 sustained vs 191/131) and magazine (200 vs 100). The LMG wins on movement slow (0.85 vs 0.6) and needs no spin-up.
7. **Pistol vs Revolver**: 112 vs 116 DPS, both semi. The revolver kills in fewer shots and reaches further. The pistol is only the free starter, which is acceptable.
8. **Blades**:
   * The **War-pick** (150, pierce 2.5, blunt, freezes for 0.6 s on every hit) dominates the Sledge, Glaive and Battle Axe.
   * The **Glaive** (unlock 16) beats the Battle Axe (11) on DPS, reach and pierce. The axe keeps only its wider arc.
   * The Sledge (unlock 9) is slower than the Glaive, with less reach and DPS. It keeps only `blunt` and pierce 2.0.

**Numbers that look off**
* **Auto and spin vertical climb ignores `kick`, and `_climb` has no cap** (`weapon.gd:1324-1326`, `584`). The per-shot pitch is `(0.008 + 0.006·_climb)`.
  * `_climb` gains 0.1 per shot and loses 1.5/s. Any gun firing faster than 15 shots/s therefore climbs without limit: the minigun at 23.8/s and the auto pistol at 20/s.
  * The minigun (kick 0.12, described as "then nothing stands") climbs about 11°/s at first and about 68°/s by the end of its 200-round belt. Spread rises too (×(1+0.6·_climb), `weapon.gd:554`).
  * The SMG (kick 0.2) and LMG (0.3) climb exactly as much per shot as the MG. The `kick` values in `arms_db` do nothing for vertical recoil on autos.
* Recovery returns only 60% of at most 0.4 rad (`weapon.gd:591-595`, `1329`). Long strings leave a permanent offset, and the `recoil` test allows up to 0.099 rad left over (regex `settled=0\.0`).
* **Grenades, mines and air support never scale with work steps or danger.** Frag 150 / mine 140 / airstrike 220 / gun-run 95 / gunship 26+160 are all flat (`weapon.gd:1814`, `1845`, `streaks.gd:61,95,175,182`). At danger 5 a frag no longer kills a rusher (216 HP).
* Gun Run calls `Arms.deal(hits, DOWN)` with no harm kind (`streaks.gd:97`), so it skips plate and weak/tough. The gunship cannon does the same (`175`). This is inconsistent with blasts (`harm "blast"`).
* `Slug._land` never sets `LesserSpeeb.harm_arm` (`weapon.gd:3989-3992`). The hand cannon's stagger and poise bonus (`enemy.gd:2221`, `2235`) is therefore lost past 25 m. Head radius is ×1.15 past 25 m (`3980`) and ×1.0 inside it.
* On floating-head lesser forms (spitter, swarm, mite, wisp…), the "weak point" sphere is `0.42·size` (`enemy.gd:2815`) and the body collider is only slightly larger (spitter 0.4 vs 0.357). Nearly every hit counts as a head shot (×1.6 plus the gold marker), which makes head-shot feedback meaningless on them.
* The rocket does 52 sustained DPS (mag 1, 2.4 s reload). It is fine as a utility, but it is the only gun whose work-step upgrade path is a single part (`FRAME.rocket = ["smooth_receiver"]`, `warms.gd:206`).
* Trials unlock ladder: nothing unlocks between lvl 17 and `MAX_LEVEL 40` (the last non-99 unlock is the glaive at 16; `arms_db.gd:72`, `177`). That is 24 levels with no new weapon or part.
* `sway_amp` checks `s.mode == "pistol"` (`weapon.gd:1067`), but no gun has that mode. The check is dead code, harmless because the id list catches the pistols.
* `quick_hands` says "Load shells 15% faster" but applies to every reload (`skills.gd:437`, `weapon.gd:452`). The text understates it.

---

## 2. Feel and feedback

| Feedback | What exists (file:line) | Gap against the spec |
|---|---|---|
| Hit marker | `Arms.deal` → `hud.hitmarker(kill, turned, crit)` (`weapon.gd:1566-1579`). Drawn as a white X (r10), gold for a crit (r13), red for a kill (r14), grey ring for a deflect (`hud.gd:862-900`). A UI "tick" plays at -6 dB (kill: -2 dB, pitch 0.7; crit: extra tick at pitch 1.45). | Present. No size or duration scaling by damage. |
| Impact burst on foe | `bleed()` (`enemy.gd:2338-2415`): 6-particle mist + 8-26 drops + wall/ground decals, scaled by damage. **Only when `Game.blood` is on** (`2339`). The head emissive flash (`_flash`, `2219`) shows only on head-forms. Model-bodied foes hide their head (`enemy.gd:577`), so they get **no flash at all**. | With blood off there is no burst. Plate hits play `hit_metal` but **no sparks** (`2130-2141`). |
| World impact | `level.puff()` (`level.gd:947-965`): one grey 8 cm sphere fading over 0.5 s. **No sound, no decal, no material-specific effect** (`weapon.gd:1440`, `3984`). | Weak. Missed shots give no audible or visual read. |
| Flinch | `flinch()` (`enemy.gd:2148-2156`): the root body tips 0.06-0.32 rad away from the hit, ×0.35 for idol/brute/elite/boss, and springs back at 9/s (`686-692`). No hit-react animation on `FoeBody` (`foe_body.gd` has only die/attack/holding clips). | Present but generic. Flinch is divided by `max_hp`, so it shrinks with danger tier. |
| Knockback / heavy slowdown | `_knock` (`enemy.gd:2222-2226`), `_shot_slow` 0.6 s for idol/brute/elite. | OK. |
| Stagger / poise-break visual | `_break_poise` plays a `thud` at -4 (`enemy.gd:2261-2272`). The only visual is a head wobble (`730`, `2878`), and that head is invisible on model foes. Unlit, knights, hollow and the rest show **nothing** when staggered except standing still. | Missing on model foes. |
| Impact sound ("thud") | `_impact_sounds` (`weapon.gd:191-202`): material sound (`enemy.gd:140-150`) at **-9 dB flesh / -6 metal**, 3D at the target, at most 2 targets per shot. | **Quieter than the gun, not louder.** Shots play at +5…+12 dB non-positional (`SHOT_DB`, `weapon.gd:1148-1162`), so the thud sits 15-20 dB under the report and falls off with distance. The spec asks for the opposite. |
| Hit-stop, guns | **None.** No gun path calls `_hit_stop`. | Missing: spec wants 1-2 frames on heavy guns (sniper, revolver, hand cannon, shotgun, carbine). |
| Hit-stop, blades | `_hit_stop(0.09 heavy / 0.05 light)` (`weapon.gd:1750`, `1760-1779`): `Engine.time_scale = 0.05` for real seconds, which is about 5.4 / 3 frames at 60 fps. Online, it only pauses the struck foes' `AnimationPlayer`s plus a shake. | Roughly meets 3-5 frames (heavy is slightly over 5). |
| Camera nudge (blade) | `player.shake(0.3 heavy / 0.15)` (`weapon.gd:1741`). Trauma is squared (`player.gd:378-383`), so a heavy hit gives about 5 mm of random jitter. | **No directional nudge or punch.** The spec asks for a camera nudge. |
| Camera kick (guns) | Real pitch/yaw kick + model kick + trauma `0.18·kick` (`weapon.gd:1322-1333`). | Present. Trauma is squared, so the sniper (kick 1.6) gets about 0.08 → about 5 mm. No FOV punch. |
| Screen shake (blasts) | `blast_fx` shakes by distance (`weapon.gd:1655-1657`). Streaks use `_shake`. Saucer/elite kill: `shake(0.7)` (`level.gd:559-560`). | OK. |
| Head-shot feedback | Gold marker + high tick (`weapon.gd:1568-1572`). Head shots bypass plate (`enemy.gd:2186`). | Present. Devalued on head-forms (see 1f). No distinct sound or effect at the head. |
| Damage numbers | **None** (no such code in `hud.gd` or `enemy.gd`). Health bars over foes ≥30 HP (`enemy.gd:605-606`, `_make_bar`). | Design choice. Flag only if wanted. |
| Kill feedback | Red marker + low tick; `dissolve` at -4 for every foe and `fall` / `fall_heavy` at -4 (MIX `fall` -6) (`enemy.gd:2499-2501`); fur/gold `burst` (`2508`); Brelm voice line on **every** kill (20 lines, `level.gd:524-538`, on by default `game.gd:66`); last foe of a wave gets slow-mo (`level.gd:562-563`). | **No form-specific last sound.** Every form dies with the same dissolve and fall. There are no death cries, even though each kind has its own growls and shrieks. Voice line on every kill risks fatigue. |
| Weighted fall | `_topple` (`enemy.gd:2623-2659`): ease-in tip with a bounce, 0.5-0.9 s, direction from the last hit's flinch (`_fall_way` `2606`). `Slump` folds rigged skeletons by bone (`slump.gd`). Own die clips for some bodies (`2519-2532`). Winged forms drop with gravity (`2555-2587`). Head-forms with no body squash to a disc in 0.35 s (`2548-2550`). | Mostly meets "weighted fall", except the head-forms. No ground-impact sound at the end of the topple (the sound plays at death, not on landing, except `_fall_from_sky`). |
| Muzzle flash, shells, pump/bolt | `weapon.gd:1348-1364`, `_eject`, pump/bolt sounds at 0.3/0.45 s (`1344-1347`). | Good. |

**Missing compared with the spec**
* Bullet hit:
  * Burst: present only with blood on; no plate sparks; no world-impact sound.
  * Flinch: yes.
  * Thud louder than the gun tail: no, it is about 15-20 dB under.
  * Hit marker: yes.
  * Heavy-gun hit-stop: no.
* Heavy blade:
  * Hit-stop: yes, 0.09 s.
  * Camera nudge: only a tiny random jitter.
* Kill:
  * Weighted fall: mostly.
  * Form-specific last sound: no.

---

## 3. Foes

All foes live in `scripts/enemy.gd`: `KINDS` (`267-344`), `VARIANTS` (`39-137`), `BOSSES` (`397-412`), `FORM_TIER` danger (`18-35`), `WINDUP` tells (`489-491`). Land spawn lists are in `world/wasteland.gd:7899-7911`.

### 3a. Base kinds

| kind (name) | HP | plate | speed | attack | AI / body | tell | weak (×) | tough (×) | danger / lands |
|---|---|---|---|---|---|---|---|---|---|
| rusher (Ash Stalker) | 60 | – | 5.6 | bite 15; leap within 7.5 m | cat; flank-steer | bite wind 0.38 s (head swells/glows + growl). **Leap has no wind-up** (`1044-1048`) | shot 1.3 | – | 1 / all six lands, gentle |
| spitter (Bile Choir) | 38 | – | 3.2 | bolt 14 m/s, 1.5-2.3 s | float; keeps 8-14 m, strafes | spit sound + screech (60%); no wind-up | bullet 1.4 | shot 0.7 | 1 / ash, dunes, salt, basalt, gentle |
| swarm (Cinder Mote) | 12 | – | 7.0 | bite 7 | float | wind 0.2 s | shot 1.5, fire 2 | – | 1 / ash, dunes, salt, marsh |
| mite | 9 | – | 7.6 | bite 5 | float (from saucer) | wind 0.18 s | shot 1.5 | – | 1 |
| spider (Tar Crawler) | 44 | – | 6.4 | bite 12; leap | walks/climbs | wind 0.3 s; leap none | fire 2 | bullet 0.8 | 1 / ash, dunes, forest, basalt, marsh |
| howler | 70 | – | 4.6 | bite 14; howl AoE 4-14 within 14 m, 5-7 s | cat; keeps 9-15 m | roar *is* the hit, so no lead | bullet 1.5 | fire 0.6 | 1 / ash, salt, forest |
| bloater (Ember Sack) | 30 | – | 2.4 | bursts within 2.4 m into fire | float | none (approach only) | bullet 1.5 | blade 0.5 | 1 / ash, salt, basalt, marsh |
| idol (Gilt Idol) | 90 | face ×0.12 | 2.6 | bite 26 | cat; slow head turn | wind 0.6 s | blast 1.6, blade 1.4 | shot 0.6 | 2 / ash, forest, basalt |
| lurker (Dune Lurker) | 80 | buried ×0.2 | 6.0 | bite 24; rises | cat; burrows past 6 m | sand dust while moving (`1121`) | shot 1.4 | bullet 0.7 | 2 / dunes, marsh |
| unseen | 140 | – | 5.0 | bite 34 | moves only unwatched | **none by design**; click when it stops | fire 1.5 | – | 2 / via Dread |
| saucer (Watching Disc) | 150 | – | 4.5 | drops mites (≤6) | hovers 7.5 m up | hum loop | bullet 1.3, blast 1.3 | fire 0.5 | 2 |
| elite (Ash Lion) | 320 | – | 4.0 | bite 30; 3-bolt fire fan 2-3 s | cat; leaps | **fan has no wind-up** (`1142-1146`) | blast 1.5 | shot 0.75, fire 0.7 | 3 / one per land |
| brute (Bone Hauler) | 210 | – | 2.8 | bite 32; **charge** ×4.2 speed, hit 57.6 + launch | cat | **roar and charge start on the same frame** (`1039-1042`); the comment at `1149` claims the roar is the warning | blade 1.5, blast 1.3 | shot 0.6, bullet 0.8 | 3 / forest, basalt |
| unlit_gun (Gunman) | 60 | 30 | 4.2 | 3-round burst, mag 9 | model; gun role: keeps 18 m, strafes; minds | muzzle glint + 0.75 s aim (`3970-3971`) | bullet 1.2, blade 1.3 | – | 2 / raid camps, keeps |
| unlit_mark (Marksman) | 55 | – | 3.8 | 1 shot, aim 1.4 s, sight 75 | as gunman | glint + 1.4 s | bullet 1.2, blade 1.5 | – | 3 |
| saltrifle | 45 | – | 4.4 | gunman | as gunman | glint | blade 1.6, blast 1.5, shot 1.3 | bullet 0.6 | 2 / dunes, salt |
| unlit_blade | 85 | 50 | 5.0 | blade 20 | model melee ring; **raises a guard vs an aimed gun** (×0.3 frontal) | wind 0.45 s + swing anim | blast 1.4 | – | 2 |
| unlit_brute (Breaker) | 200 | 120 | 3.4 | 34; sweep/lunge/grab | model; heavy mover | wind 0.85 s; sweep ring / lunge lane decals (`_w_warn`, `3853-3860`) / grab roar | blade 1.3 | shot 0.8 | 3 |
| unlit_flame | 75 | – | 5.2 | 14 + burn 4 | model melee | wind 0.45 s | shot 1.3 | fire 0.2 | 2 |
| hollow | 55 | – | 2.4 | 15; heavy moves | model melee | wind 0.6 s + decals | fire 1.8, shot 1.2 | – | 1 / ash, forest, marsh |
| saltbone | 40 | – | 6.0 | 13 | model melee | wind 0.35 s | blade 1.6, blast 1.5, shot 1.3 | bullet 0.6 | 1 / dunes, salt, basalt |
| vigil | 70 | – | 3.4 | 12 | float | wind 0.4 s | fire 1.6, blade 1.6 | bullet 0.3, shot 0.4 | 2 / ash, salt, basalt |
| warden | 260 | – | 3.0 | 30; heavy moves; raises hollows | model | wind 0.8 s + decals | fire 1.4 | bullet 0.8 | 3 |
| deacon | 110 | – | 4.6 | 18, heals on hit | model heavy mover | wind 0.4 s | fire 1.8, blade 1.3 | bullet 0.8 | 3 / ash, forest |
| drowned | 70 | – | 2.8 | 12 + slow | model heavy mover | wind 0.6 s | fire 2 | bullet 0.8, shot 0.8 | 2 / marsh |
| colossus | 480 | – | 2.2 | 42; heavy moves | model | wind 1.1 s + decals | blast 1.6, fire 1.3 | bullet 0.7, blade 0.8 | 4 / forest, marsh |
| wisp | 45 | – | 4.6 | 8 + burn | float | wind 0.35 s | shot 1.6, blade 1.4 | fire 0, bullet 0.7 | 2 / dunes, basalt |
| knight (Ashen Knight) | 240 | 160 | 3.2 | 30; heavy moves | model | wind 0.8 s + decals | blast 1.3 | shot 0.7 | 4 / basalt |
| serpent / lampeater | 420 / 1300 | – | 7 / 5.2 | 26 / 42 | sea swimmer, rears up | rise from water | blast/bullet | fire / shot | sea |
| stranger | 240 | – | 4.6 | shotgun 7 pellets at ≤24 m | talks first; draws within 7 m | riddle, draw (`3554-3596`) | blade 1.2 | – | rare, night |

**Variants** (`enemy.gd:39-137`) reuse their base's AI and change only numbers, tint and size:
* **Numbers-only reskins** (13): box_cat, cinder_hound, rust_stalker, bog_crawler, glass_crawler, bile_elder, dirge_howler, mourner, rime_bones, pyre_sack, iron_idol, cinder_hauler, sand_maw, tar_giant.
* **Variants with a real `trait`** (`foe_traits.gd`): flicker (phase), archivist_hand (thief), tunnel_unlit (burrow), geyser_wight (vent), raven_mask (ravens), canyon_strider (leap from 15 m, **no tell**), dust_choir (heals allies), glass_husk (split), grass_stalker (stealth), mound_guard (pair), herd_ghost (stampede), mire_grabber (mire), bog_light (lure). Trait tells are timed in `foe_traits.gd:24` (`TELL` 0.7-1.0 s for phase, burrow, vent and ravens only).
* **Bosses** (`enemy.gd:397-412`): 13 great ones (1600-3600 HP, × crowd) with slam/brood/volley/blink/charge/rain/line/ambush/quake/smother patterns (`3019-3460`). They have spent/wroth phases.

**Champions** (`enemy.gd:2276-2316`): swift (×1.4 speed), plated (+40+25% HP of plate), burning, splitting, warded (body shots ×0.5).

### 3b. Minds (AI states)

`enemy.gd:431-448`, `_think` at `3616-3680`, `sees` at `3459-3480`, `hear` at `3496-3509`, `_alarm` at `3521-3534`.
* **Only model-bodied foes in the waste have minds.** `mind = "calm"` is set only inside the `body == "model"` branch (`586`). Lesser forms (rushers, spiders, heads, cats) and bosses always `hunt`, and `_think` is called only from `_foe_move`.
* **calm**: wanders within ±8 m of home at 0.3 speed.
* **search**: walks straight to the last known spot, then spins in place (`3665-3669`) for 12-14 s, then goes calm.
* **hunt**: drops to search after 7 s without sight. `_lost_t` resets within 5 m.
* **flee**: Unlit only, once, below 30% HP, runs straight away for 5 s and comes back (`3634-3638`).
* Sight: 34 m (48 m for gunmen), ×0.6 at night, ×0.55 crouched, field of view dot >0.2 past 6 m, one ray to the chest every 0.3 s.
* Hearing: noise radius 20 m suppressed / 110 m bare / 140 m sniper or revolver (`weapon.gd:1343`). Within 30% of the radius it is an alarm; further out, a search.
* `_alarm` alerts the band within 22 m.

### 3c. Flags: identical behaviour, missing tells, AI weaknesses

**Foes that behave the same**
* All model melee foes share one path, `_foe_move` → ring slot (`3734-3742`) → `_foe_strike`. That covers hollow, saltbone, unlit_flame, deacon, drowned, warden, colossus, knight, unlit_brute and mourner.
  * Apart from numbers and afflictions, the only differences are heavy-mover membership (`HEAVY_MOVERS`, `3843`) and the unlit_blade guard.
  * hollow / drowned / deacon / warden / colossus / knight / unlit_brute are all heavy movers with the same 25% sweep and 20% grab roll (`3832-3839`).
* All gunmen (unlit_gun, unlit_mark, saltrifle, tunnel_unlit minus burrow) share `keep 18 m ± 6, strafe, flip 30%/s` (`3720-3731`). The marksman differs only in aim time and magazine.
* The 13 numbers-only variants above.

**Missing or weak tells**
* Rusher / spider / lurker / elite leap: instant velocity, cry on the same frame (`enemy.gd:1044-1048`). The canyon_strider leap from 15 m has the same problem.
* Brute / cinder_hauler / herd_ghost-base charge: roar and charge start on the same frame, ×4.2 speed, 57.6 damage plus launch (`1039-1042`, `1147-1158`).
* Elite fire fan and spitter bolt: no wind-up (`875-880`, `1142-1146`).
* Bloater: no pre-burst tell; it dies when within 2.4 m (`852-855`).
* Melee wind-up on head-forms is a head swell (`_show_wind`, `2779-2786`). On model foes it is the attack animation, sped up to fit the wind-up. On high skill `WRules.windup()` is 0.75 (`rules.gd:72-73`), so a 0.2 s swarm wind-up becomes 0.15 s, which is almost unreadable.
* Stagger and broken-poise state are invisible on model foes (head hidden, see section 2).

**AI weaknesses**
* **No navigation at all.** There is no `NavigationAgent3D`, `NavigationServer3D` or AStar anywhere in `scripts/` or `world/`.
  * Every foe steers straight at the player, with a flank-angle offset (`785`, `1017`) or ring slots (`3734-3742`).
  * Obstacles are handled by "hop when on a wall" (`velocity.y = 3.5`, `3714`, `3779`; lesser climb `823`; spiders/cats `1086-1087`) and by clawing at player structures (`_claw_at_wall`, `2681-2687`).
* **Stuck-foe workaround: teleport.** A foe with no line of sight to any player for 10 s (6 s for elite/saucer) is warped to an open spot 7-14 m from the players, with a hiss (`_rescue`, `2696-2710`). Reachability is judged by an eye-to-foe ray (`level.gd:456-463`), not a path, so foes behind thin cover can pop next to you.
* **Leash and despawn**: any foe more than 90 m from the nearest player is silently unmade (`enemy.gd:708-710`). Kiting or retreating erases fights.
* **No cover use.** Gunmen strafe in the open at their keep distance. They make no line-of-sight repositioning: if they cannot see you they hold position and strafe until `_lost_t` drops them to search. The only "cover" logic is the player's (crouch lowers the sight ray, `3476-3479`).
* **Flanking is uncoordinated.** Each foe gets a random `_flank` angle (`583`). In the waste, lesser flanking requires `WRules.flanks()` (skill ≥ 1, `rules.gd:80-81`). There is no role assignment and no pincer.
* **No separation or avoidance** between foes beyond physics collision. Swarms stack.
* Search is "walk to the point, spin". It does not sweep nearby spots, and only model foes search at all.
* Model foes stop dead to fire when slow (`3782`, `3984-3986`), so they fire on the move only from the hip.

---

## 4. Progression and its effect on combat

| Source | Effect | file:line |
|---|---|---|
| Trials profile level (1-40) | Unlocks guns, blades, kit and parts (`unlock` field). Nothing past lvl 16. | `arms_db.gd:177-195` |
| Waste: crafting | Guns/blades made at a bench from land materials (`MAKE`). "Nothing here is unlocked by rank." | `warms.gd:3-4`, `116-142` |
| Work steps (Worn → Far-forged, 0-4) | +15% damage per step (×1.60 at step 4), +15% magazine per step | `warms.gd:340-341`, `weapon.gd:256`, `286` |
| Parts (8 slots) | Multipliers on dmg/rate/spread/range/reload/kick/aim/crit/mag/pierce; some flags: quiet (noise 20 m), noflash, glint (foes see you ×1.4 further) | `arms_db.gd:90-150`, `warms.gd:143-212` |
| Part grades (Plain/Fine/Rare/Storied) | 0-3 random traits, each a 6-15% push ×power 1-1.6 | `warms.gd:215-237`, `299-317` |
| Weapon practice ("use" ranks 0-9) | Per rank: +2% dmg, -3% kick, -2.5% reload, +3% aim, -2% spread; -5.5% sway | `skills.gd:308-310`, `weapon.gd:1077` |
| Gun skill (shot ranks 0-9) | Spread ×1.45 → 1.0; sway ×1.4 → 1.0 | `skills.gd:317-357` |
| Skills tree "Arms" | steady_hand +8%/rank (3), old_hand +5% dmg and -8% reload (2), quick_hands -15% reload (2), bandolier, ward -6% harm taken | `skills.gd:33-38`, `433-438` |
| Boons | sure_aim +10% harm; some non-numeric (rally, second relic, lantern, pack-cat) | `skills.gd:72-85` |
| Powers of the great ones | e.g. Bell toll ×2 every 8th hit (`weapon.gd:1536-1545`), rime freeze (`enemy.gd:2160`), eye +20% damage (`wasteland.gd:9243`) | |

**Verdict: mostly bigger numbers.** Compounded damage reaches about ×2.8 at the top:
* work step 1.6 × use 1.18 × skills (1.24 × 1.10 × 1.10 = 1.5)
* plus receiver/rounds parts at ×1.15-1.2

That roughly tracks foe HP (danger 5 is ×3.6, champions ×2).

The real "new ways to play" are:
* load choice vs plate (piercing/hollow/dome rounds);
* suppressors and the minds system (stealth: 20 m vs 110 m noise);
* sunglass glint as a trade-off;
* scope breath-hold;
* blade heavy/guard/parry with poise;
* hand cannon and war-pick stagger;
* the flamer's ground fire;
* far arms;
* the non-numeric boons.

Most parts and traits are ±5-15% sliders, and most of the 13 variants are re-tints.

---

## 5. Existing combat tests (`tools/test.sh`)

Each `check name call patterns…` runs `godot --headless -- level=12 call=<debug_fn>` and greps the output (`test.sh:8-27`). The debug functions live in `world/wasteland.gd`.

| check (test.sh line) | function (wasteland.gd line) | What it asserts |
|---|---|---|
| combat (30) | `debug_combat` 16090 | A rusher's bite shows ≥1 wind-up frame; a dodge during the wind-up takes 0 damage; a hit of 45% max HP mid-wind-up staggers and cancels the wind-up; a ray at the weak point registers a head hit and a ray 1 m lower does not |
| knock (38) | `debug_knock` 17093 | Under steady fire an idol is pushed ≤12 m and a rusher ≤13 m (knockback bounded) |
| blade (40) | `debug_blade` 16212 | Light and heavy hits deal >0; stamina is spent; **exactly 2 hit-stops** fired and `Engine.time_scale` is back to 1.00; guard reduces harm and costs stamina; empty stamina → winded and refuses; sheathing works |
| recoil (41) | `debug_recoil` 16146 | Yaw kick pattern repeats shot-for-shot; pitch lifted >0; after 1.2 s pitch settles to <0.1 rad (`settled=0\.0`, a loose bound) |
| sway (42) | `debug_sway` 16190 | ADS sway at max practice <60% of raw; sway actually moves yaw |
| gunparts (43) | `debug_gunparts` | Carved moving parts exist (visual) |
| practice (44) | `debug_practice` 16124 | Use rank rises with practice, raises damage, survives save/load |
| great / patterns (45-46) | `debug_greatones`, `debug_patterns` | Boss ring/lane warnings, spent and wroth phases, spent harm 160, pattern steps |
| blood (50) | `debug_blood` 17075 | Bleed effects show with blood on and none with it off |
| foes (51) | `debug_foes` 16267 | A gunman at 16 m damages the player within 9 s; perfect guard parries an Unlit Blade (stagger >0.5); its guard cuts frontal shots (`guarded_harm` single digit); the dead are removed |
| armour (52) | `debug_armour` 16854 | Unlit Breaker plate 120; a body bullet is soaked; a head bullet does the full 40; pierce 2.0 goes through more; plate breaks after 20 hits; player-side plate soaks and mends |
| minds (53) | `debug_minds` 16900 | calm at start; a 20 m noise stays calm; a 110 m noise → search/hunt; band member alerted; seen → hunt; 25% HP → flee → back to hunt |
| knightwalk (57) | `debug_knightwalk` | knight/warden walk speed in range |
| lands / power / danger5 (86, 104, 114) | | Tier tables `[1,1.5,2.2,3,3.6]`; flat power (gear doesn't scale foes); danger 5 only on Far Shores; foe and boss HP scale correctly |
| hitbox (84) | `debug_hitbox` 17671 | Every foe kind has a hitbox and a head |
| newfoes / newforms (93, 165) | | New kinds spawn, get hit, burn/slow; trait behaviours (phase, vent, split, thief, ravens, freeze, fade) |
| newarms (154) | `debug_newarms` 19217 | Knife/sword/axe/glaive hits-to-kill and damage; flamer burns 3-4 of 4 |
| crowd (166) | | Foe count and HP growth with fellowship size; boss ×2.75 at 8 |
| falls (195) | `debug_falls` 24350 | ≥9 kinds fall by bones (Slump), ≥3 by own clip, none left standing |
| feel (196) | `debug_feel` 13118 | Hit makes a foe flinch (`_flinch`>0.02) and it returns (<0.01 after 40 frames); impact sounds by material heard (flesh, bone, glass); trait tells fire for burrow/choir/phase/ravens/stealth/vent |
| rework (203) | `debug_rework` 12965 | Poise holds under small hits, breaks under heavy, opens for ×1.3; champion and warded behave; pack size; rounds; swept |
| rocketdrop (206) | `debug_rocketdrop` 24156 | Rocket drops 0.6-0.99 m and the nose tips down |
| flamer / firetouch / firepool (219-221) | | Flame loop sound, particles, ground fire pool harms and expires |
| friendparry (122) | | A friend's guard turns foes online |
| glitchfix (248) | | Hip vs aimed dots, tuck |
| gunskill (258) | `debug_gunskill` 13576 | Shot skill 0→9: spread ≥1.3× wider at 0, sway ≥1.25× steadier at 9, blades unaffected, top multiplier 1.00 |
| stranger (259) | | Stranger speaks, warns, draws, fires |

**Not covered by any check:**
* gun hit-stop (none exists);
* impact-sound volume relative to the shot;
* auto-fire climb bounds (minigun / auto-pistol runaway);
* grenade or streak damage against tiered foes;
* the `_rescue` teleport;
* the 90 m despawn;
* foe pathing around obstacles;
* hit-marker logic for plated/turned hits;
* falloff values;
* streaks in general;
* slug `harm_arm`.
