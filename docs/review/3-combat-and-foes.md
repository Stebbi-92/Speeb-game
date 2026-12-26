# Code review, part 3: combat and foe balance

Reviewed against `main` at 8e1bd85 (alpha 0.46.0 plus PR 197), 26 December 2026. Plan:
[Brelm full code review plan](https://claude.ai/artifact/YP8A9i7gjU1DGMJRrmD3Xy).

**Files read:** `scripts/weapon.gd` (firing, rounds in flight, melee, grenades and kits, not the sound code),
`calibres.gd`, `arms_db.gd`, `gun_sim.gd`, `hit_sim.gd`, `marksman.gd`, `enemy.gd`, `foe_traits.gd`,
`companion.gd`, `world/dread.gd`, `world/prowl.gd`, and the parts of `world/wasteland.gd`, `wanted.gd`,
`heralds.gd`, `skills.gd` and `scripts/level.gd` that scale foes and harm. The gameplay bible's combat rows
(`docs/bible/02-gameplay.md`, "Guns and blades", "Danger tiers", "Far-forged", "Three far arms") were the yardstick.

**Left alone, as the plan asks:** gun and impact sound code; and `throw_grenade`, `Arms.blast`, `Rocket` and the
gunship, which the "Simulate realistic gunshots and impacts" thread rewrote in PR 199 (it took my grenade fix, below).
This branch has `main` with PR 199 merged in.

Severity: **crash** (script error or softlock), **exploit** (a way to win or level that the game does not mean),
**wrong** (does not do what its own text, the bible or the code's comments say), **rough** (works, but poorly).

## Findings

| # | Where | Severity | What | Done |
|---|---|---|---|---|
| 1 | `scripts/weapon.gd:2896` (`throw_grenade`) | crash | The burst callback reads the member `grenade` when the fuse runs out, not the kind thrown. Throw your last frag, throw again inside 2.2 s: the hand switches to the fire grenade, the frag in the air bursts as a fire pool and reads `g.burn`, which a frag has not got (script error). | Fixed in PR 199 (the sounds thread was rewriting this function), at my request: the kind is kept in a local when thrown. |
| 2 | `scripts/net.gd:938`, `scripts/level.gd:3184`, `scripts/enemy.gd:2639` | wrong | A joiner's blow reaches the host without `harm_arm`, so in co-op the Ice-iron War-pick never freezes a lesser form and the Dome-steel Hand Cannon never staggers a heavy one or wears its footing faster. The bible promises both (02-gameplay, "Three far arms"). | Fixed in part 1's PR (network), which owns those files. |
| 3 | `scripts/weapon.gd`, `Slug._land` | wrong | Past 25 m a shot is a flying `Slug`, and `_land` never set `harm_arm`. The hand cannon reaches 40 m, so from 25 to 40 m its stagger and poise wear were lost even playing alone. | Fixed: `_land` sets and clears `harm_arm` as the near shot does. |
| 4 | `scripts/weapon.gd`, `Slug._land` | exploit | Past 25 m each of a shotgun's 8 pellets flies and lands as its own round, and each called `_practise` and `lvl.hits += 1`. A shotgun fired at 26 to 45 m trained Shotguns up to eight times faster than the same shot close in, and the hit tally counted pellets. | Fixed: the pellets of one shot carry a shot number; the first to land counts the shot once, and a pellet that slays counts again (as a close kill does). |
| 5 | `scripts/enemy.gd:546` | wrong | Every gunman starts with 9 rounds, whatever its `mag`. The Man in the Coat (`mag` 2) fired nine shotgun blasts before his first reload; the Unlit Marksman (`mag` 5) nine careful shots. | Fixed: the first magazine is the kind's own `mag`. |
| 6 | `world/heralds.gd:152` | wrong | The Mouth's three heralds are spawned through `spawn_at`, which rolls a land champion (2 in 15 at danger 5): a herald could rise at twice its health (700 base becomes 6,300 at danger 5) with a random champion way on top. | Fixed: heralds are spawned as the bowls' wardens are, with `_own_champion` set, so no chance champion. |
| 7 | `world/wanted.gd:488` | wrong | Same roll for a town's named one: when the land's chance made it a champion first, its notice's own `trait` was skipped, so the same named one could be Swift one evening and Plated the next. | Fixed: `_own_champion` around its spawn, so it always has its notice's way. |
| 8 | `scripts/enemy.gd` `_land_sweep`, `_land_lunge`, `_land_grab` | wrong | The pair trait ("each strikes harder while the other stands near", Mound Guards) only reached the plain blow. A Mound Guard's sweep, lunge and grab ignored its partner. | Fixed: all three use `FoeTraits.bite_mult`. Before: sweep 0.8, lunge 1.3, grab 0.6 of the bite with a partner near. After: x1.3 each with a partner near (alone unchanged). |
| 9 | `scripts/weapon.gd`, `_melee_hit` | exploit | A swing's wide arc took every foe in front within reach with no line of sight, so a blade hit forms through a wall, a shut door or a cart side. | Fixed: each foe the arc takes is checked with a ray against the world; the one the blade's own ray struck is unchanged. |
| 10 | `scripts/foe_traits.gd:230`, `scripts/enemy.gd:2844` | rough | A Glass Husk's split shards, and a Splitting champion's, came without the `raid` mark their parent had. At a raided camp they wandered calm, were pushed off the camp's ground, and the raid could count as beaten with them still about. A trait band already copies the mark. | Fixed: the shards keep `raid`. |
| 11 | `scripts/weapon.gd:2421`, `2468` | rough | Inside 25 m the round's slowing is a straight line, `v0 - drag(v0) * d / v0`; past it, the round is flown properly (Calibres.step). The straight line overstates the loss for fast-slowing rounds: buckshot keeps 45% of its energy at 25 m this way against 60% flown (its drag falls away below the speed of sound), and the far pellet starts from that understated speed. | Recommendation R1. |
| 12 | `scripts/foe_traits.gd:178` | rough | A Dust Choir heals every form within 12 m by a flat 4 health a second. At danger 3 to 5 foes have 2.2 to 3.6 times the health, so the choir that the bible says to "kill first" barely matters out there. | Recommendation R4. |
| 13 | `scripts/enemy.gd:4869-4915` | rough | A heavy foe's sweep, lunge and grab do the harm but never `_afflict`: a Pale Deacon or Shtriga drinks only on its plain blow; a Firebrand's sweep does not set you burning. | Recommendation R6. |
| 14 | `world/wasteland.gd:4857-4875` | rough | Every thief's takings go into one `_robbed` pool. A thief that escapes (unmade far off, or shut out of a town) keeps your rounds until any other thief is slain, which then gives back all of them. The pool is not saved. | Left: harmless, and slaying one thief still gives the rounds back. Noted for a later pass. |
| 15 | `scripts/streaks.gd:96`, `217` | wrong | The Gun Run and the gunship's 30 mm direct hits deal harm of no kind (`deal(hits, dir)` with `harm` ""), so they skip a knight's or breaker's plate and every weakness and toughness (the 30 mm burst since PR 199 is "blast", which is right). Streak harm is also flat (no work step, no land): a 220 airstrike bomb against a danger 5 Ash Lion's 1,440 health. | For the sounds thread (it is reworking the gunship). See R3. |
| 16 | `scripts/hit_sim.gd:78` | rough | A far impact (past 21 m) subtracts `(d - FAR) * 0.01` dB, which is negative inside 150 m, so a hit at 30 m is played 1.2 dB louder than the model. | For the sounds thread (generated by `tools/bake_impacts.py`). |
| 17 | `world/wasteland.gd:10336` | rough | A dodge turns aside any harm whose source is within 6 m, including a bile pool, steam and fire underfoot, not only blows and bites. | Recommendation R7 (part 2 owns this function). |
| 18 | `scripts/companion.gd` | none | Read through: the friend's figure, gun, cats, smoke and the raise prompt. No combat bug. Its pose data come from the network (part 1). | Nothing to do. |
| 19 | `world/dread.gd`, `world/prowl.gd` | none | Read through: rates, caps and the host's spawn caps are sound. Dread's spawn timer is not reset when fear falls below 75, so a second rise can draw a form at once; that is fair. | Nothing to do. |
| 20 | `scripts/calibres.gd`, `marksman.gd`, `gun_sim.gd` | none | Tables checked against their own docs (`docs/firearm_accuracy.md`, `docs/gunshot_acoustics.md`); the drag, zero and glance code is right. | Nothing to do. |

## Time to kill

From `tools/ttk_table.py` (added in this PR): body shots to kill, every pellet landing, no skills, parts or head shots.
Each cell is danger 1 with Worn arms / danger 3 with Tempered arms (x1.30) / danger 5 with Far-forged arms (x1.60), the
gear a fellowship normally carries there. Health is the kind's x 1.25 (HP_K) x the danger's TIER_HP; plate grows with
the danger too; day, solo, normal difficulty, no champions.

**10 m**

| gun | swarm | rusher | saltbone | unlit_gun | howler | deacon | brute | elite | knight | unlit_brute | colossus | herald_frost |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| shotgun | 1 / 1 / 1 | 2 / 3 / 4 | 1 / 1 / 2 | 2 / 3 / 4 | 2 / 4 / 5 | 2 / 4 / 5 | 7 / 11 / 14 | 8 / 13 / 17 | 10 / 16 / 21 | 7 / 11 / 15 | 9 / 14 / 19 | 13 / 21 / 28 |
| autoshotgun | 1 / 1 / 1 | 3 / 4 / 5 | 1 / 2 / 2 | 2 / 4 / 5 | 3 / 5 / 6 | 3 / 5 / 6 | 9 / 14 / 19 | 10 / 17 / 23 | 13 / 21 / 28 | 9 / 15 / 20 | 12 / 19 / 25 | 17 / 28 / 37 |
| smg | 2 / 3 / 4 | 9 / 15 / 20 | 7 / 11 / 15 | 7 / 12 / 16 | 7 / 12 / 16 | 14 / 23 / 30 | 26 / 43 / 57 | 31 / 52 / 69 | 36 / 60 / 80 | 29 / 49 / 64 | 66 / 112 / 148 | 90 / 152 / 202 |
| machine_gun | 2 / 3 / 4 | 7 / 12 / 16 | 6 / 9 / 12 | 6 / 9 / 12 | 6 / 9 / 12 | 11 / 18 / 24 | 20 / 34 / 45 | 25 / 42 / 55 | 28 / 48 / 63 | 23 / 38 / 51 | 52 / 88 / 117 | 71 / 120 / 160 |
| lmg | 2 / 2 / 3 | 6 / 10 / 13 | 5 / 7 / 10 | 5 / 8 / 10 | 5 / 8 / 10 | 9 / 15 / 19 | 16 / 28 / 36 | 20 / 33 / 44 | 23 / 38 / 51 | 19 / 31 / 41 | 42 / 71 / 94 | 57 / 97 / 128 |
| sniper | 1 / 1 / 1 | 1 / 2 / 2 | 1 / 2 / 2 | 1 / 2 / 2 | 1 / 2 / 2 | 2 / 3 / 3 | 3 / 5 / 6 | 4 / 6 / 7 | 4 / 6 / 8 | 3 / 5 / 7 | 7 / 11 / 15 | 9 / 15 / 20 |
| minigun | 3 / 4 / 6 | 12 / 20 / 26 | 9 / 15 / 20 | 9 / 16 / 21 | 9 / 16 / 21 | 18 / 30 / 40 | 34 / 57 / 76 | 41 / 70 / 93 | 48 / 80 / 106 | 38 / 65 / 86 | 88 / 149 / 198 | 120 / 202 / 269 |
| pistol | 2 / 3 / 3 | 7 / 12 / 15 | 5 / 9 / 12 | 6 / 9 / 12 | 6 / 9 / 12 | 11 / 18 / 23 | 20 / 33 / 44 | 24 / 41 / 54 | 28 / 47 / 62 | 22 / 38 / 50 | 51 / 86 / 115 | 70 / 117 / 156 |
| pistol9 | 2 / 4 / 5 | 10 / 16 / 21 | 7 / 12 / 16 | 8 / 13 / 17 | 8 / 13 / 17 | 15 / 24 / 32 | 27 / 46 / 61 | 33 / 56 / 74 | 38 / 64 / 85 | 31 / 52 / 69 | 71 / 119 / 159 | 96 / 162 / 216 |
| revolver | 1 / 1 / 1 | 2 / 4 / 5 | 2 / 3 / 4 | 2 / 3 / 4 | 2 / 3 / 4 | 4 / 6 / 7 | 6 / 10 / 14 | 8 / 12 / 16 | 9 / 14 / 19 | 7 / 12 / 15 | 16 / 26 / 35 | 21 / 35 / 47 |
| carbine | 1 / 1 / 2 | 3 / 4 / 6 | 2 / 3 / 4 | 2 / 4 / 5 | 2 / 4 / 5 | 4 / 6 / 8 | 7 / 12 / 16 | 9 / 14 / 19 | 10 / 16 / 22 | 8 / 13 / 18 | 18 / 30 / 40 | 24 / 41 / 54 |
| hand_cannon | 1 / 1 / 1 | 2 / 3 / 3 | 1 / 1 / 1 | 2 / 2 / 3 | 2 / 3 / 4 | 2 / 3 / 4 | 5 / 8 / 11 | 6 / 10 / 13 | 8 / 13 / 16 | 5 / 9 / 12 | 7 / 11 / 15 | 10 / 16 / 22 |

**30 m**

| gun | swarm | rusher | saltbone | unlit_gun | howler | deacon | brute | elite | knight | unlit_brute | colossus | herald_frost |
|---|---|---|---|---|---|---|---|---|---|---|---|---|
| shotgun | 1 / 1 / 1 | 3 / 5 / 7 | 1 / 2 / 3 | 3 / 5 / 6 | 4 / 6 / 8 | 4 / 6 / 8 | 11 / 19 / 25 | 14 / 23 / 30 | 17 / 28 / 37 | 12 / 20 / 26 | 15 / 26 / 34 | 22 / 37 / 49 |
| smg | 3 / 4 / 5 | 11 / 17 / 23 | 8 / 13 / 17 | 8 / 14 / 18 | 8 / 14 / 18 | 16 / 26 / 35 | 30 / 50 / 66 | 36 / 61 / 81 | 42 / 70 / 93 | 33 / 56 / 75 | 77 / 130 / 172 | 104 / 176 / 234 |
| machine_gun | 2 / 3 / 4 | 8 / 13 / 17 | 6 / 10 / 13 | 6 / 10 / 14 | 6 / 10 / 14 | 12 / 20 / 26 | 22 / 37 / 49 | 27 / 45 / 60 | 31 / 52 / 69 | 25 / 42 / 56 | 57 / 96 / 128 | 78 / 131 / 174 |
| sniper | 1 / 1 / 1 | 1 / 2 / 3 | 1 / 2 / 2 | 1 / 2 / 2 | 1 / 2 / 2 | 2 / 3 / 4 | 3 / 5 / 6 | 4 / 6 / 8 | 4 / 7 / 9 | 4 / 6 / 7 | 7 / 12 / 16 | 10 / 17 / 22 |
| pistol | 2 / 3 / 4 | 8 / 13 / 17 | 6 / 10 / 13 | 6 / 10 / 14 | 6 / 10 / 14 | 12 / 20 / 26 | 22 / 38 / 50 | 27 / 46 / 61 | 31 / 53 / 70 | 25 / 42 / 56 | 58 / 98 / 130 | 79 / 133 / 176 |
| revolver | 1 / 1 / 2 | 3 / 4 / 6 | 2 / 3 / 4 | 2 / 3 / 4 | 2 / 3 / 4 | 4 / 6 / 8 | 7 / 12 / 15 | 9 / 14 / 19 | 10 / 16 / 21 | 8 / 13 / 17 | 18 / 30 / 39 | 24 / 40 / 53 |
| hand_cannon | 1 / 1 / 1 | 3 / 4 / 5 | 1 / 2 / 2 | 2 / 4 / 5 | 3 / 5 / 6 | 3 / 5 / 6 | 8 / 14 / 18 | 10 / 17 / 22 | 12 / 21 / 27 | 9 / 15 / 19 | 11 / 19 / 25 | 16 / 27 / 36 |

(`python3 tools/ttk_table.py 10,30,80` prints every gun at every range.)

**What the numbers say.** The curve holds the bible's rule that "danger comes from the land, never from your gear":
with the gear normally carried there, a common form takes about twice the shots at danger 5 that it does at danger 1,
and the far gear wins back about a third of that. The bible's danger 5 note says Far-forged arms keep danger 4's sniper
breakpoint. Against Master-worked at danger 4 they mostly do (a Howler or an Unlit Gunman: 2 body shots at 10 to 80 m
either way), but not everywhere: an Ash Stalker at 30 m goes from 2 to 3, a Pale Deacon at 30 m and at 150 m from 3 to
4 and 4 to 5. A head shot keeps every one of them. Plate does what it is meant to: an Ashen Knight takes 28 machine gun
rounds at danger 1 against a Bone Hauler's 20, which is why piercing rounds, a blast or the head are the answer. Three things stand out:

- **The side arms fall off hard.** At danger 5 a Far-forged Pistol needs 15 body shots for an Ash Stalker and the Auto
  Pistol 21: more than a full magazine each, against 4 for the pump shotgun. The revolver (5) and the hand cannon (3)
  keep up. That may be meant (the pistol is "something to reach for when the long gun runs dry"), but the Auto Pistol has
  no range where it leads. See R2.
- **The shotgun is weaker at 15 to 45 m than its own round should be.** 00 buck is a poor flier, but the near-shot
  formula overstates its slowing (finding 11): a pump blast does 76% of its harm at 10 m, as it should, but 45% at 25 m
  where the flown round would keep 60%. See R1.
- **Heralds and the colossus are long fights for automatics** (100 to 270 body rounds at danger 5). They are meant to be
  fought with heads, blasts and fire, and the weak/tough tables say so.

## Recommendations for Stefan

None of these are in the code. Each is a small change with its numbers, so any one can be taken alone.

- **R1. Buckshot slows as the flown round does.** In `_try_fire`, work out the near round's speed with
  `Calibres.flight(g, v0, dist)[2]` (the same drag the far round flies with) in place of the straight line. Before:
  the pump shotgun's harm is 76% at 10 m, 45% at 25 m and beyond. After: 76% at 10 m, 60% at 25 m, and a third more
  past it. Rifles and pistols change by under 2%. It also makes the 25 m seam smooth for every gun. `debug_ballistics` would need its near figures checked.
- **R2. Give the Auto Pistol a reason.** It is the weakest gun per round (13) and loses to the SMG at every range. One
  of: dmg 13 to 15 (a danger 5 Ash Stalker at 10 m: 21 shots to 18); or mag 18 to 24; or its reload 1.5 s to 1.1 s. I'd take the
  magazine, which keeps its role ("eighteen rounds as fast as you can hold it down") and its text would read
  "Twenty-four rounds".
- **R3. Called-in harm as a kind, and with the land.** The Gun Run and the gunship's cannon could deal "bullet"
  harm (plate and toughness then apply), and every streak's harm could grow with the land as foe health does
  (x TIER_HP of where it lands), so a danger 5 airstrike still matters. The sounds thread owns `streaks.gd` now.
- **R4. A choir that matters out there.** Dust Choir healing 4 a second to 1.5% of each form's full health a
  second (a danger 1 Ash Stalker: 1.7 a second; a danger 5 one: 6). Three singers stack, so the bible's "kill the
  singers first" stays true at every danger.
- **R5. Grenades and the salt mine with the work steps.** The frag (150) and the mine (140) never grow, while a
  Far-forged gun does x1.6. A frag's burst could take the work step of the gun in hand, or grenades could get their own
  step at the armoury. The sounds thread is changing blast harm (a frag now does about 94 at 4 m in the open), so
  this is worth judging on its numbers once it lands.
- **R6. A heavy foe's ways leave their marks.** The sweep, lunge and grab could `_afflict` as the plain blow does,
  so a Firebrand's sweep burns and a Deacon's lunge drinks. It makes the heavy movers harder; to keep them as hard as
  now, afflict on the lunge only.
- **R7. A dodge is for blows.** Let `dodge_t` turn aside bites, blows and rounds, but not standing in bile, steam or
  fire (those pass `from` within 6 m today).

## For other parts

- **Part 1 (network):** finding 2 is fixed there. Also `Companion.pose` takes `hp` and the rest of a pose as sent;
  that is part 1's to bound.
- **Part 2 (core):** R7 is in `damage_player`.
- **Sounds thread (in flight):** findings 1, 15 and 16, and R3 and R5.

## Tests

Godot 4.6.3 headless, `tools/test.sh` with `ONLY=` set to this part's checks. Main (8e1bd85) and this branch side by side:

| check | main | this branch | note |
|---|---|---|---|
| combat, blade, recoil, sway, marksman, gunparts, formhits, armour, hitbox, newfoes, farforged, greatraid, rocketdrop, ballistics, firepool, nights, prowl, gunskill, stranger, joinfight | pass | pass | |
| foes | fail once | pass | "gunman shot=false" on main's run: the gunman's aim is timing-dependent; it passed on this branch |
| great | fail | pass | stale since 0.45: expected the spent harm of 160, the game gives 200 (HP_K x1.25); expectation updated |
| danger5 | fail | pass | stale since 0.45: health sums without HP_K, and the test foe could roll a champion; hook fixed |
| newarms | fail | pass | stale since 0.45: blade harm 26/66/125/120 is now 42/107/203/195 (HP_K, and the Ash Stalker's blade weakness); expectation updated |
| knightwalk | fail | fail | `knight=0.00 warden=0.00` on both: a heavy foe does not walk in that check's setup. Not from this part's changes; left for a follow-up |
| dread | fail | fail | `lamp=8` against `[2-7]` on both: the town-reach factor of 0.41 moved the lantern's figure. Not from this part's changes |
| gunfeel | fail | fail | `heavier=false` on both (main at a392fa9 too): the minigun's per-round shake is no longer above the machine gun's. Not from this part's changes |
| review3 (new) | - | pass | `REVIEW3 ammo=2/2,5/5,9/9 pair=true alone=24.0 paired=31.2 pellets_tally=1` |

After merging main with PR 199 (a392fa9): combat, blade, foes, rocketdrop, blasts, ballistics and review3 pass;
gunfeel fails as it does on that main.

## Grenade and rocket harm made realistic (Stefan's ask, 26 Dec)

Stefan asked for frag grenade and rocket harm at realistic levels, overpressure included. `Arms.burst_harm` now
reckons a burst with a `kg` entry in `BURSTS` (frag and rocket) as the real thing, on the scale of a man of 100
health (the player's own), through `Arms.blast_harm`:

- **Overpressure.** Peak overpressure comes from the charge as TNT (Kinney and Graham's fit), doubled by 1.8 for a
  burst on the ground. Frag: an M67's 185 g of Composition B, x1.35, so 0.45 kg. Rocket: an RPG-style shaped charge
  of about 0.73 kg RDX mix, x1.5, so 1.98 kg. `Arms.pressure_harm` turns kPa into harm. Lungs and gut follow the
  short-duration curve (Bass, Rafaels and Salzar 2008), with about one in ten badly hurt near 250 kPa and half dead
  at 700. Eardrums start to tear at 35 kPa and mostly have by 100. The wave bends round cover, so half of it still
  reaches a body behind cover.
- **Fragments.** The counts that meet a body are as before (156 at 1 m for a frag, thinning as 1/d²), with one
  fragment now doing 19 harm (18 for a rocket) at 1 m. Drag wears that down over 40 m (30 m for the rocket's
  heavier, slower pieces). The most fragments one body takes goes from 9 to 14 (8 to 12 for the rocket).
- **Rocket jet.** What the rocket strikes takes 2.0x its dmg (was 1.3x), 340 at base.
- **Work and blessings** still scale it: the harm is multiplied by dmg / base.
- **For the anatomy work.** `Arms.overpressure_kpa(kind, d)` gives the peak kPa. Each body a real burst harms carries
  meta `blast_kpa` while `deal` runs, so `hurt()` can turn it into lung, gut and eardrum wounds.

Rough mean harm in the open (fragment counts capped at the mean, not drawn) (the thrower takes the same):

| Distance | Frag before | Frag now (wave) | Rocket before | Rocket now (wave) |
|---|---|---|---|---|
| 1 m | 137 | 298 (45) | 148 | 298 (96) |
| 2 m | 125 | 250 (9) | 131 | 213 (24) |
| 3 m | 112 | 232 (3) | 113 | 157 (10) |
| 5 m | 68 | 92 (0) | 49 | 50 (3) |
| 7 m | 22 | 43 (0) | 13 | 21 (0) |
| 10 m | 11 | 18 (0) | 6 | 8 (0) |
| 15 m | 5 | 6 (0) | 3 | 3 (0) |

So a frag kills a man in the open within about 3 m and usually at 5 m, wounds out to 15 m, and its wave alone
kills only within about 0.7 m. A rocket's wave kills within about 1.2 m. Human-sized foes (55 to 85 health, x1.25)
now die to a grenade at 3 m. Brutes, knights and bosses still take more than one.

The blasts check now expects 110 to 200 harm at 4 m in the open (was 55 to 130) and a jet of 340 (was 221); it
passes. Mine, gunship and shell bursts are unchanged.

The thrower takes the full harm of their own frag or rocket (was 0.3x), at Stefan's yes. Other bursts still spare the thrower to 0.3x.

## Rocket arming and two new rockets (Stefan's ask, 26 Dec)

- **Arming.** A PG-7-family piezo fuze arms somewhere between 2.5 and 18 m of flight. Each rocket draws its own
  arming point in that range (`ArmsDB.ROCKETS[..].arm`, `Rocket.arm_at`). A rocket that strikes before arming does
  not burst. It hits as a 2.2 kg dud, for 60 harm at base (`Rocket.DUD_HARM`, scaled like the burst), and is spent.
- **The plain rocket is now the PG-7VL** (item `rockets`, so saves carry over): 0.73 kg OKFOL (x1.6, 2.1 kg on the
  ground). Its jet still applies only to this one.
- **OG-7V** (`rockets_og`, burst `og`): 210 g A-IX-1 in a notched steel sleeve. Its wave is small and its
  fragments are heavy and fly far (230 meet a body at 1 m, 22 harm each, 45 m fade, up to 16). Made at a bench once
  the fourth beacon is lit.
- **TBG-7V** (`rockets_tbg`, burst `tbg`): 1.9 kg fuel-air mix plus its booster, about 3.8 kg TNT (6.8 on the
  ground). Its wave lasts much longer, so the lung curve's half-dead point is 250 kPa (700 for the rest), and its
  fireball burns up to 60 harm out to 6 m. Made at a bench once the fifth beacon is lit.
- **Choosing.** On the rocket launcher, the fire mode key turns to the next rocket in the pack. The one in the tube
  goes back as what it was, and the new one is loaded as a reload. The choice is kept in the arms (`loads`), like
  fire modes.

Mean harm in the open (base dmg 170; the thrower takes the same):

| Distance | PG-7VL | OG-7V | TBG-7V |
|---|---|---|---|
| 1 m | 299 | 392 | 270 |
| 3 m | 158 | 312 | 163 |
| 5 m | 50 | 162 | 48 |
| 7 m | 21 | 76 | 14 |
| 10 m | 8 | 32 | 3 |

**Flight (Stefan, 18:28).** Each rocket flies by its own figures (`ArmsDB.ROCKETS[..].fly`), and the sights are
zeroed at 100 m for each, as the PGO-7 has a mark for each round:

| Rocket | Mass in flight | Off the tube | Motor | Top speed | Flat path reaches | Bursts by itself |
|---|---|---|---|---|---|---|
| PG-7VL | 2.2 kg | 117 m/s | lights at 11 m, 0.5 s | about 294 m/s | about 330 m | after 4.5 s |
| OG-7V | 1.35 kg | 152 m/s | none | 152 m/s | about 170 m | no |
| TBG-7V | 4.0 kg | 67 m/s | lights at 11 m, 0.5 s | about 150 m/s | about 165 m | no |

The OG-7V's and TBG-7V's figures come from vmz.bg's data for the OG-7V and the TB-7V, the Bulgarian twin of the
TBG-7V. Drag and the TBG-7V's motor push were fitted to those flat-path ranges (`tools/` has no script for this; the
fit was a one-off). A rocket's shot is sent to the fellowship as it leaves, after its aim is spread, as
`gun:rocket:<pack id>`, so every player sees it fly the path it flies. Not modelled: the TBG-7V's greater power in
rooms.

**Two alpha tests that failed on main (from the saves review), both test faults:**
- `prowl` `runs_out`: the test put a howler 8 m inside the watch's edge, but the night's sweep in `Wasteland`
  takes any foe deeper in than `TOWN_SAFE - 6`, so it was gone at once. It now stands 4 m in, where the prowl code
  is the thing that moves it, and it runs out.
- `reach` `dusk_mark`: the night waves the test raises killed its pilgrim, and no town is marked for one who has
  fallen (`_pfail`). The test now keeps its pilgrim standing.

**Names.** The launcher is now the RPG-7. Only it and its rockets carry real designations.

**For the wound model** (agreed with the anatomy thread): each body a real burst harms carries `blast_kpa` and
`blast_frags` (`{n, each}`) while `deal` runs, and both are cleared after it. A dud strikes with harm kind `"dud"`
and a `dud_hit` meta (`{kg, v}`), also cleared after.
New check: `rockets` (debug_rockets).

For other parts: the beacon gate for recipes (`"fires"`) is in `WTrades.can_make`, the craft list in `wui.gd` and
`Wasteland._recipe_shown`.
