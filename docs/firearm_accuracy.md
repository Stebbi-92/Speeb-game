# Skill, not steel, decides most misses

For every gun class in the game, the shooter causes far more of the miss than the gun does, except at the very top of the skill range. Measured from a rest, a bolt sniper rifle groups at about **0.1 to 0.3 mrad**, a service carbine at **0.6 to 1.0 mrad**, a 9mm SMG at **1.1 to 1.8 mrad** and a service pistol at **2 to 6 mrad** (all extreme spread). Shooters, though, range from a novice who wobbles several milliradians to an elite rifleman who holds under about 0.3 mrad at the moment the shot breaks. Under stress the gap gets much wider. Police hit with only **18 to 35% of rounds** in real shootings, and criminals with **6 to 8%**. Elite pistol shooters keep their shots within about **0.5 mrad** of where they aimed. A game that adds the gun's mechanical spread to a shooter error that depends on skill, position and stress (by root-sum-square) gets realistic behaviour without special cases. Long guns pull ahead of pistols at range because their mechanical cone is three to ten times tighter, and because a shoulder stock keeps the shooter's error about 2.5 times smaller at every skill level. This report gives a 21-step ladder (rank 0 to 20) that matches the twenty-rank "hand" names already in `world/skills.gd` (Unsteady to Unerring). For each rank it gives dispersion in milliradians, plus position multipliers and models for recoil, sway, breathing and trigger. Each of these is checked against field hit rates. The research found no real data for several items: per-position group sizes, novice group sizes, LMG, DMR and revolver mechanical accuracy, and muzzle rise in degrees. Those numbers are marked as design estimates.

A note on units and labels used throughout. **σ** is the per-axis standard deviation in milliradians (1 mrad = 10 cm at 100 m = 3.44 MOA). A 10-shot extreme spread (ES) is about 3 to 3.5σ, and a 50-shot ES is about 4.5 to 5σ. Every number carries one of three labels. *Sourced* means a cited figure. *Derived* means my own arithmetic on a sourced figure. *Estimate* means a design choice with no source behind it.

## Mechanical accuracy spans a 30-fold ladder, and ammunition moves it 2-3x

The sourced figures form a clear ladder. The M24 sniper rifle had to hold **0.35 MOA from a machine rest** for 10,000 rounds, and it shoots about **1 MOA with M118 and 0.5 MOA with M118LR** ammunition. Its doctrinal maximum effective range is **800 m** ([Sniper Central](https://snipercentral.com/m24.htm)). On the M4 carbine, a reported 1994 specification works out to about **2.5 MOA**. The depot rebuild limit is a **5 in, 10-round group at 100 m** (about 1.45 mrad). One tester measured **2.2 MOA with M855 and 1.7 MOA with M855A1** at 100 yd, and over a career saw M855 shoot 2 to 3.5 MOA ([Defense Review](https://defensereview.com/m855a1-penetrator-ammo-accuracy-how-good-is-it-really/)). An MP5 shot semi-auto from sandbags at 100 m through a 4x optic made 10-shot groups of **110 to 179 mm**, depending on the load ([CBJ Tech](https://cbjtech.com/wp-content/uploads/2025/11/3-6.5x25-CBJ-HK-MP5-Accuracy-at-100m-range.pdf)). That shows the class is mechanically far better than its usual 100 to 200 m use would suggest.

Handguns are a different order of magnitude. In a Ransom Rest at 25 yd, 50-shot groups from a Glock 19 averaged **5.77 in (about 6.4 mrad)** across 15 loads, ranging from 3.17 to 9.38 in. A 5-inch match-barrel 1911 averaged **3.31 in (3.7 mrad)** ([Shooting Illustrated](https://www.shootingillustrated.com/articles/2019/3/23/ammo-accuracy-15-loads-in-three-different-guns/)). A .45 ACP barrel in a clamp fixture shot **2.0 to 7.1 in at 26 yd**, depending on the ammunition ([American Handgunner](https://americanhandgunner.com/handguns/exclusive-without-the-human-hand)). The ammunition effect is the hidden lever: in the same gun it changes group size **2 to 3 times**, more than the difference between guns within a class. That suggests a natural game mechanic of "ammunition quality" as a multiplier on mechanical spread.

Shotguns do not fit the single-cone model. With 00 buckshot, every load and choke patterned **3 to 7 in at 10 yd** (about 8 to 19 mrad). At 25 yd, cylinder bores spread **19 to over 30 in** (21 to 33 mrad) and full chokes **12 to 14 in** (13 to 16 mrad). Wad-type loads such as Flite Control stayed at **10.5 in at 15 yd** even from a cylinder bore ([Lucky Gunner](https://www.luckygunner.com/lounge/choke-tubes-for-home-defense-shotguns/)). The pattern's angular size grows with range rather than staying fixed, so pellet spread should widen with distance. No evidence was found that a pump and a semi-auto pattern differently. The pattern depends on barrel, choke and load, so in the game the two actions should differ only in cycle time and felt recoil.

Doctrine defines effective range by hit probability, not by how far the bullet carries. The M249 is rated **600 m point and 800 m area on its bipod, and 800 m and 1,000 m on a tripod** ([FM 3-22.68](https://ia600301.us.archive.org/12/items/milmanual-fm-3-22.68-crew-served-machine-guns-5.56-mm-and-7.62-mm/fm_3-22.68_crew_served_machine_guns_5.56-mm_and_7.62-mm.pdf)). For the M4, iron sights are rated **to 600 m**, the 4x RCO to **800 m**, and the red dot is limited to about **200 m** because it has no bullet-drop reticle ([TC 3-22.9](https://irp.fas.org/doddir/army/tc3-22-9.pdf)). The M134D is rated effective to **1,200 m** ([Dillon Aero](https://dillonaero.com/wp-content/uploads/2022/07/M134D-Standard-7.62x51mm-Data-Sheet.pdf)). The RPG-7's PG-7V round is rated **330 m**. Against a 5 x 2.5 m target crossing at 4 m/s, its hit chance falls from **96% at 100 m to 51% at 200 m and 22% at 300 m** ([Wikipedia, citing TRADOC Bulletin 1](https://en.wikipedia.org/wiki/RPG7)). In an 11 km/h crosswind, first-round hits on a stationary tank-sized target drop to about 50% at 180 m, because the rocket turns into the wind. For the tripod machine gun, the beaten zone is about **2 mils wide**, which is why the traverse drill steps 2 mils at a time ([FM 23-65](https://www.globalsecurity.org/military/library/policy/army/fm/23-65/Ch6.htm)).

The table turns this evidence into per-class mechanical σ. Classes with no source are marked as estimates. The sources did not cover the marksman carbine, belt-fed LMG, machine pistol in full auto, .454 revolver, shotgun slugs or minigun dispersion.

| Game weapon | Real reference figure | Game σ_mech (mrad) | Effective range for the game |
|---|---|---|---|
| Bolt sniper rifle | 0.35 MOA spec; 0.5 to 1 MOA with service match ammo (sourced) | 0.06 (derived) | 800 m (sourced, M24); 1,000 m+ for magnum calibres (estimate) |
| Semi-auto marksman carbine | none found | 0.13 (estimate, about 1.5 MOA) | 600 to 800 m (estimate) |
| Assault rifle / shoulder MG | 2 to 3.5 MOA M855; 1.45 mrad rebuild limit (sourced) | 0.25 (derived) | 200 m red dot, 600 m irons, 800 m 4x (sourced) |
| Belt-fed LMG | burst beaten zone about 2 mil wide on a tripod (sourced); per-shot none found | 0.35 per shot (estimate) | 600 / 800 m on bipod, 800 / 1,000 m on tripod (sourced, M249) |
| 9mm SMG | 1.1 to 1.8 mrad 10-shot ES from sandbags, shooter included (sourced) | 0.35 (derived) | 100 to 150 m (estimate) |
| .45 pistol | 3.7 mrad 50-shot average for a match 1911; 2.1 to 7.6 mrad .45 fixture (sourced) | 0.8 (derived) | 25 m practical, 50 m maximum (estimate) |
| 9mm machine pistol | 6.4 mrad 50-shot average for a Glock 19, semi-auto (sourced) | 1.3 (derived) | 10 to 25 m in auto (estimate) |
| .454 revolver | none found | 0.9 (estimate) | 50 to 100 m (estimate) |
| Pump / semi shotgun, buckshot | 21 to 33 mrad pattern (cylinder) and 13 to 16 mrad (choked) at 25 yd (sourced) | pattern centre 0.6; pellet σ ≈ pattern diameter / 4 (estimate) | 25 to 40 m buckshot, about 100 m slug (estimate) |
| Minigun | "extremely dense"; no mil figure published (sourced) | 0.6 mounted (estimate) | 1,200 m (sourced) |
| Rocket launcher | hit-probability table above (sourced) | 1.5, plus crosswind drift and lead error (estimate) | 330 m on moving targets (sourced) |

## The shooter, not the gun, dominates until the elite end

In real fights the field evidence is brutal. Between 1998 and 2006, NYPD officers hit with **30% of rounds when the subject did not fire back and 18% in gunfights**. They hit **37% at 7 yards or less, falling to 23% beyond** ([RAND MG717](https://www.rand.org/content/dam/rand/pubs/monographs/2008/RAND_MG717.pdf)). Dallas officers hit with **35% of 354 rounds**, and large departments have averaged **22 to 52%** ([Police1](https://www.police1.com/police-training/articles/new-study-on-shooting-accuracy-how-does-your-agency-stack-up-gjG6Z4UVZlhcEASk/)). Assailants firing at NYPD officers hit with only **6 to 8%** ([Vila & Morrison 1994](https://s3.wp.wsu.edu/uploads/sites/208/2016/08/Biological-Limits-to-Police-Combat-Handgun-Shooting-Accuracy.pdf)). When several officers fire together, per-officer hit ratios fall **by up to 82%**, and low light, present in at least 60% of incidents, cuts them **20 to 30%** ([NCJRS](https://www.ojp.gov/ncjrs/virtual-library/abstracts/following-standard-procedure-long-term-analysis-gunfights-and-their)). Lab studies confirm that high anxiety lowers accuracy. Three to four sessions of pressure training protect it, but in one study that benefit had faded by **four weeks** ([PMC review](https://pmc.ncbi.nlm.nih.gov/articles/PMC9655518/)). The ratio between real-fight and range performance is roughly 2.5 to 4 times (derived). That is why the model below makes stress a large multiplier that shrinks with rank.

Calm-range benchmarks anchor the scale from the other end. The Army rifle qualification uses 40 pop-up targets from 25 to 300 m. Marksman requires **23 hits (58%)**, sharpshooter **30**, and expert **36 (90%)** ([Washington Times](https://www.washingtontimes.com/news/2019/apr/1/army-to-toughen-marksmanship-qualification-course-/)). USPSA classifies shooters as a percentage of a statistically set high hit factor: GM ≥95%, Master 85 to 95%, A 75 to 85%, B 60 to 75%, C 40 to 60%, D below 40% ([USPSA](https://raw.githubusercontent.com/USPSA-public/Classification/main/README.md)). Pistol split times fall from about **0.8 s at C class to 0.20 to 0.25 s at GM**. Draw times fall from 3.0 s to about 1.0 s ([Huffman](https://blog.joehuffman.org/2009/08/27/by-the-numbers-the-draw-splits-and-reloads)). At the very top, the men's 10 m air pistol qualification record is **594/600** ([Wikipedia, ISSF 10 m air pistol](https://en.wikipedia.org/wiki/AP60)).

Sports-science data turns elite performance into angles. An air-rifle ten requires the rifle to move less than **0.016° (about 0.28 mrad) at release**. Rifle stability alone explains **54%** of score variance, and stability, aiming, trigger cleanness and timing together explain **81%** ([Spancken et al. 2021](https://pmc.ncbi.nlm.nih.gov/articles/PMC8011779)). For one elite air pistol shooter over 360 shots, the gap between the mean aim point and the shot was **6.6 mm at 10 m overall**: 5.6 mm on tens and 14.5 mm on eights ([PMC8769313](https://pmc.ncbi.nlm.nih.gov/articles/PMC8769313)). That is about **0.56 mrad on good shots and 1.45 mrad on poor ones**, which works out to an elite one-hand σ of about **0.53 mrad** (derived, Rayleigh mean radius = 1.25σ). In biathlon standing, the national team hit **92%** and juniors **81%** ([Ihalainen et al. 2018](https://jyx.jyu.fi/bitstream/123456789/58584/1/ihalainenetal2018scandinavianjournalofmedicinescienceinsports.pdf)). The standing target is about 115 mm at 50 m (general knowledge, not in the notes). On that assumption, those hit rates imply a total standing σ of about **0.51 mrad for the national team and 0.63 mrad for juniors** (derived). These two figures anchor ranks 15 to 17 of the long-gun scale.

The human factors line up behind these numbers. **Position** order (supported prone < prone < sitting ≈ kneeling < standing) is doctrine, and an Army Research Laboratory study of 26 soldiers found posture and range were the two biggest effects on error and hit ratio, with hit ratio falling **0.58 from 50 m to 150 m** ([ARL-TR-7135](https://apps.dtic.mil/sti/pdfs/ADA611755.pdf)); it gives no per-position group sizes, so the multipliers below are estimates. **Body sway** separates skill levels but, within elites, does not separate good shots from bad, and experienced shooters keep settling over the last seconds before the shot while naive shooters do not ([Era et al. 1996](https://pubmed.ncbi.nlm.nih.gov/8850636/)). **Breathing** doctrine puts the cycle at **4 to 5 s** with a natural pause of **2 to 3 s** that can be extended **up to 10 s** ([USMC ART-12](https://www.trngcmd.marines.mil/Portals/207/Docs/wtbn/MPMS/ART-12%20Fundamental%20Techniques%20of%20Fire%20RCO.pdf)). **Heart rate** matters less than expected: biathletes at **154 bpm** shot as well as at 71 bpm, with good shots clustered **500 to 600 ms after the heartbeat** and poor ones early in the cardiac cycle ([Gallicchio et al. 2019](https://research.bangor.ac.uk/portal/files/34696873/2019_EJSS_Gallicchio_et_al_biathlon_shooting_phase_of_cardiac_cycle.pdf)). **Flinch** explained about **36 to 38% of the variance** in 1956 Army trainee marksmanship scores ([HumRRO, DTIC AD0477645](https://apps.dtic.mil/sti/pdfs/AD0477645.pdf)), which makes it the largest single fault at low ranks. And **recoil timing** works against intuition: high-speed video shows a 9mm pistol starts to rotate only *after* the bullet leaves, so recoil spoils the next shot rather than the current one; the exception was a slow revolver load that rotated about 0.2 to 0.3° before exit ([Lucky Gunner](https://www.luckygunner.com/lounge/how-recoil-affects-handgun-accuracy/)).

## A 21-rank ladder from Unsteady to Unerring

The recommended model combines three independent error sources by root-sum-square:

`σ_total = sqrt( (σ_mech · A_ammo)² + (σ_shooter(rank, class) · H_weapon · P_pos · S_stress)² )`

Then add the deterministic offsets: the remaining recoil, the sway position at the instant of the shot, and any flinch event. The shooter term splits into sway and trigger: `σ_shooter² = σ_sway² + σ_trigger²`. The trigger share is about 0.6 of σ_shooter for handguns and 0.45 for long guns (estimate, guided by the HumRRO flinch share and the elite-pistol trigger data). Position mainly reduces sway, not the hand's own trigger error. So apply `P_pos` in full to sway and `(1 + P_pos)/2` to trigger (estimate). Stress multiplies both: `S_stress = 1 + L · k(rank)`, where L = 0 on a calm range, 1 for a timed or competitive string, 2 for a threat that is not firing back, and 3 under return fire. `k(rank) = 1.6·(1 − rank/20)^1.5 + 0.15` (estimate).

In the table, the long-gun σ is for a shouldered gun fired standing, unsupported and deliberately. The handgun σ is for two hands, standing. Both are the shooter-only term. The two σ ends are estimates; the middle is calibrated to the sourced anchors.

| Rank | Name (skills.gd) | Real-world equivalent | Long-gun σ | Handgun σ | Stress k | Pistol split / recovery (s) | Burst counter-pull | Flinch chance per shot | Max breath hold (s) |
|---|---|---|---|---|---|---|---|---|---|
| 0 | Unsteady | never fired | 4.0 | 10.0 | 1.75 | 1.5 | 0% | 35% | 3 |
| 1 | Raw | first range day | 3.4 | 8.5 | 1.63 | 1.4 | 5% | 30% | 3.4 |
| 2 | Shaky | a few sessions; typical street criminal | 2.9 | 7.2 | 1.52 | 1.3 | 10% | 26% | 3.7 |
| 3 | Learning | casual owner | 2.5 | 6.2 | 1.40 | 1.2 | 15% | 22% | 4.1 |
| 4 | Fair | regular hobby shooter | 2.2 | 5.4 | 1.29 | 1.1 | 20% | 19% | 4.4 |
| 5 | Settling | recruit mid-training | 1.95 | 4.7 | 1.19 | 1.05 | 25% | 16% | 4.8 |
| 6 | Steady | qualified recruit, academy graduate | 1.75 | 4.1 | 1.09 | 1.0 | 30% | 13% | 5.1 |
| 7 | Firm | patrol officer; Army Marksman | 1.55 | 3.6 | 0.99 | 0.95 | 35% | 11% | 5.5 |
| 8 | Sure | line soldier; USPSA D | 1.4 | 3.2 | 0.89 | 0.9 | 40% | 9% | 5.8 |
| 9 | Calm | Army Sharpshooter; USPSA C | 1.25 | 2.85 | 0.80 | 0.85 | 45% | 7.5% | 6.2 |
| 10 | Keen | trained infantryman; USPSA C | 1.1 | 2.5 | 0.72 | 0.8 | 50% | 6% | 6.5 |
| 11 | Trained | Army Expert; USPSA B | 1.0 | 2.2 | 0.63 | 0.55 | 55% | 5% | 6.9 |
| 12 | Sharp | SWAT, seasoned NCO; USPSA B | 0.9 | 1.95 | 0.55 | 0.5 | 60% | 4% | 7.2 |
| 13 | Honed | designated marksman; USPSA A | 0.8 | 1.75 | 0.48 | 0.45 | 64% | 3% | 7.6 |
| 14 | Exact | police sniper; USPSA A | 0.72 | 1.55 | 0.41 | 0.4 | 68% | 2.5% | 7.9 |
| 15 | True | sniper-school graduate; junior national biathlete; USPSA M | 0.64 | 1.38 | 0.35 | 0.35 | 72% | 2% | 8.3 |
| 16 | Deadeye | special-forces operator; USPSA M | 0.57 | 1.22 | 0.29 | 0.3 | 75% | 1.5% | 8.6 |
| 17 | Cold-eyed | tier-1 operator; national-team biathlete; USPSA GM | 0.5 | 1.08 | 0.24 | 0.25 | 78% | 1% | 9.0 |
| 18 | Peerless | senior tier-1; top GM | 0.44 | 0.95 | 0.20 | 0.22 | 81% | 0.7% | 9.3 |
| 19 | Flawless | ISSF international finalist | 0.38 | 0.82 | 0.17 | 0.20 | 83% | 0.5% | 9.7 |
| 20 | Unerring | Olympic / world-record level | 0.32 | 0.70 | 0.15 | 0.18 | 85% | 0.3% | 10 |

How the anchors were set. Ranks 15 to 17 long-gun σ match the derived biathlon totals (0.63 and 0.51 mrad). Rank 20 handgun σ of 0.7 sits just above the derived elite one-hand air-pistol figure of 0.53 mrad, because a firearm adds recoil and a heavier trigger. The split-time column follows the sourced USPSA ladder: C 0.8 s, B 0.5 s, A 0.40 to 0.45 s, M 0.30 to 0.35 s, GM 0.20 to 0.25 s. Rank 6 in supported prone gives a combined σ of about 0.58 mrad with a carbine. That is a 5-shot group of about 1.35 mrad, inside the familiar 25 m zeroing standard (estimate check). The breath column runs from 3 s to the sourced 10 s doctrinal limit. The real-world equivalents are judgement calls, except where a column cites a sourced class.

### Position, weapon and sight multipliers

Position multipliers apply to the shooter term. The ordering is sourced from doctrine and the ARL study; the numbers are estimates.

| Position | Long gun P_pos | Handgun P_pos |
|---|---|---|
| Bench or sandbag rest | 0.2 | 0.35 |
| Prone on bipod (LMG, sniper, DMR) | 0.3 | n/a |
| Prone, unsupported or with sling | 0.4 | 0.5 |
| Sitting | 0.55 | 0.7 |
| Standing, braced on a wall or barricade | 0.6 | 0.65 |
| Kneeling | 0.7 | 0.8 |
| Standing, unsupported | 1.0 | 1.0 |
| Leaning out from cover | 1.1 | 1.1 |
| One hand (handgun) / weak hand | n/a | 1.5 / 2.0 |
| Walking while firing | 2.5 | 2.5 |
| Running | 6.0 | 6.0 |
| Hip fire / unaimed point shooting | replace with a fixed σ of 30 mrad at rank 0, falling to 12 at rank 20 | replace with 40 mrad at rank 0, falling to 15 at rank 20 |

The weapon handling factor `H_weapon` is an estimate throughout. It is 0.95 for the bolt sniper (heavy, good stock, light trigger) and 1.0 for the assault rifle and marksman carbine. The SMG gets 1.05 and the bead-sighted shotgun 1.1. The LMG gets 1.25 when shouldered; on its bipod it uses the bipod row instead. The rocket launcher gets 1.3, because it is front-heavy and uses simple sights. Among handguns, the .45 pistol is 1.0, the .454 revolver 1.1 and the 9mm machine pistol 1.15. The minigun should never be aimed from the shoulder: give it the hip-fire row with a floor of 6 mrad. A heavy trigger multiplies only the trigger component. Use 0.6 for a match trigger (about 2 lb), 0.8 for a rifle trigger (4 to 6 lb), 1.0 for a striker or single-action pistol (5 to 6 lb), 1.5 for double action (8 to 12 lb), and 2.0 beyond 12 lb. The pull weights are sourced from [Safariland](https://inside.safariland.com/blog/understanding-trigger-pull-weight/); the multipliers are estimates. Sights multiply the aiming (sway) term: irons 1.0, red dot 0.85 with faster acquisition, magnified 0.7. Without a bullet-drop reticle, past about 200 m the shooter has to guess holdover; the 200 m limit is sourced from TC 3-22.9.

### What the scale produces

The table shows the chance of hitting a torso-sized circle (0.25 m radius) on a calm range with no wind and no range error. These are my calculations from the scale above.

| Shooter, weapon, position | 25 m | 50 m | 100 m | 200 m | 300 m | 600 m |
|---|---|---|---|---|---|---|
| Rank 0, assault rifle, standing | 96% | 54% | 18% | 5% | 2% | 1% |
| Rank 8, assault rifle, standing | 100% | 100% | 79% | 32% | 16% | 4% |
| Rank 8, assault rifle, prone | 100% | 100% | 100% | 87% | 60% | 21% |
| Rank 16, assault rifle, prone | 100% | 100% | 100% | 100% | 95% | 53% |
| Rank 8, sniper rifle, bipod | 100% | 100% | 100% | 99% | 88% | 41% |
| Rank 16, sniper rifle, bipod | 100% | 100% | 100% | 100% | 100% | 94% |
| Rank 0, .45 pistol, standing | 39% | 12% | 3% | 1% | 0% | 0% |
| Rank 8, .45 pistol, standing | 99% | 68% | 25% | 7% | 3% | 1% |
| Rank 16, .45 pistol, standing | 100% | 100% | 77% | 31% | 15% | 4% |
| Rank 20, .45 pistol, standing | 100% | 100% | 94% | 50% | 26% | 7% |

The table delivers the requested gap. A mid-rank rifleman lying prone outshoots a rank-20 pistol champion at 200 m and beyond, and a novice with a rifle beats a novice with a pistol at every range. Under stress the model also reproduces the field data. Take a handgun shooter firing on the move (×3) under return fire (L = 3) at 7 to 10 m. Ranks 0 to 4 hit **1 to 10%** of the time, matching the 6 to 8% assailant figure. Ranks 6 to 8 hit **11 to 40%**, matching the 18 to 35% police figures. Ranks 13 and up stay at or above 85%, which fits the finding that specialist officers shoot significantly better under pressure. Long-range misses in reality also come from errors in judging range and wind, which this calm-range table leaves out. If the game simulates bullet drop and wind, add a "read" error beyond 300 m of `σ_read = 0.15 + 0.6·(1 − rank/20)` mrad (estimate). This keeps elite snipers (ranks 17 to 20) at an 800 m first-round hit rate of about 45 to 75%, not 98% (derived from the scale).

## Recoil, sway and trigger as three learnable models

**Recoil.** Free-recoil figures overturn intuition. A 9mm Glock produces **7.7 J** and a .45 1911 **9.8 J**, against only **6.4 J** for an M16A2 and **7.2 J** for an AKM. A .308 rifle produces about **20 J** and a 12-gauge semi-auto **30 J** ([Wikipedia: Free recoil](https://en.wikipedia.org/wiki/Free_recoil)). Converted to impulse (derived), that is 3.7 N·s for the 9mm, 4.7 for the .45, 7.2 to 7.3 for the intermediate rifles, 13.4 for the .308 and 14.1 for the 12-gauge. Handguns flip hard because the hand sits well below the bore and the gun recoils at about 4 m/s, against about 2 m/s for a rifle. For the .454 Casull, assuming a 300 gr bullet at about 1,650 fps from a 1.4 kg revolver (unsourced assumptions), I estimate roughly 12 N·s and 50 J or more. That is rifle-class recoil in a hand-held gun.

Recommended model: each shot adds an upward kick `K` and a lateral kick `K_lat` to the aim offset, scaled by `(1 − control)`. Here `control = 0.3·rank/20` on top of the position bracing. The offset then returns exponentially with time constant `τ = split(rank)/3`, where split comes from the rank table, multiplied by a per-weapon recovery weight. Because muzzle flip comes after the bullet leaves, the first shot of a string carries no recoil error. Recoil only spoils follow-up shots fired before recovery finishes.

| Weapon | Raw kick per shot, up / lateral (mrad, estimate) | Recovery weight (estimate) |
|---|---|---|
| Pump shotgun | 70 / ±10 | 1.3 |
| Semi-auto shotgun (gas spreads impulse; unsourced) | 55 / ±8 | 1.0 |
| 9mm SMG, stocked | 8 / ±3 | 0.5 |
| Assault rifle | 12 / +3 bias right for a right-hander, ±3 | 0.6 |
| Belt-fed LMG, shoulder / bipod / tripod | 14 / 5 / 2 up, ±4 / ±2 / ±1 lateral | 0.8 / 0.4 / 0.2 |
| Bolt sniper rifle | 45 / ±5 (sight picture lost; bolt cycle about 1 s) | 1.2 |
| Marksman carbine | 25 / ±4 | 0.8 |
| .45 pistol | 90 / ±10 | 1.0 |
| 9mm machine pistol (auto) | 18 per shot, with no recovery between shots / ±8 | 1.0 |
| .454 revolver | 250 / ±20 | 1.8 |
| Minigun (hip) | 3 per shot at 50 rounds/s, saturating / ±2 | 0.3 |
| Rocket launcher | 0 (recoilless or RPG-type); backblast instead | n/a |

For automatic fire, the action cycles faster than a human can react ([FM 3-22.9](https://www.globalsecurity.org/military/library/policy/army/fm/3-22-9/c04.htm)). The shooter therefore cannot correct shot by shot and has to lean against the gun with an average counter-pull. Model each automatic weapon as a fixed climb curve: steep over rounds 1 to 5, then a plateau with lateral sway. The rank table's "burst counter-pull" fraction cancels part of that curve. Add a random spread that grows as `1 + B·(1 − e^(−(n−1)/3))` and then levels off. This matches Counter-Strike 2's fixed-pattern-plus-random-spread design ([Refrag](https://refrag.gg/blog/spray-science-how-does-weapon-recoil-function-in-cs2)). It also matches the doctrinal 3-round burst on the M16A2, M16A4 and M4 ([TC 3-22.9](https://irp.fas.org/doddir/army/tc3-22-9.pdf)). The lateral bias is real: the AKM's slant compensator exists to counter the rifle's rightward drift for a right-handed shooter. A trial muzzle device that absorbed 21% of recoil energy reportedly made standing automatic fire about **4 times** more accurate ([Ronin's Grips](https://blog.roninsgrips.com/pragmatism-at-work-an-analysis-of-the-soviet-ak-47-slant-compensator/)). That gives a credible size for a compensator or brake effect in the game's parts system. Player feedback from Escape from Tarkov is a warning: players disliked first shots that "fly", and called pistols "basically unusable" after a recoil increase ([Gamepressure](https://www.gamepressure.com/newsroom/escape-from-tarkov-with-fundamental-change/za5498); [TechRadar](https://techradar.com/gaming/pc-gaming/escape-from-tarkov-players-lament-new-recoil-changes-and-upcoming-microtransactions)). Keep first-shot recoil out of the cone, and let skill shorten recovery rather than make guns unusable at low rank.

**Sway.** Make the visible aim point the sum of four parts, with amplitudes scaled so their combined RMS equals `σ_sway` from the rank table. The first is a slow drift at 0.2 to 0.5 Hz. The second is a figure-eight (Lissajous) loop: about 0.7 by 1.4 Hz for long guns, 1.5 by 3 Hz for handguns. The third is a pulse tick at the character's heart rate. The fourth is a small tremor at 8 to 12 Hz. The frequencies and the figure-eight shape are estimates; the tremor band is general knowledge. Handgun sway should be fast: even an elite one-hand pistol trace moves about **11 mrad/s** (derived from 109 mm/s at 10 m in [PMC8769313](https://pmc.ncbi.nlm.nih.gov/articles/PMC8769313)). Coming onto target, amplitude starts at 1.8 times its rank value and decays with a time constant of about 0.8 s. From rank 10 up, it keeps settling to 0.8 times between 2 and 6 s. Ranks below 5 plateau, matching Era et al. After about 8 s with a handgun, or 10 to 12 s with a long gun standing, amplitude grows by 30% a second. Elite aiming times of **8.6 s (air pistol)** and **12 s per biathlon standing series** support those limits.

Breathing is a vertical sine wave with a period of 4.5 s. Its amplitude is 0.5 times σ_sway at rank 0, falling to 0.2 times at rank 20. It has a flat 2.5 s pause that a held breath extends up to the rank's limit (3 to 10 s), after which sway grows. Heart rate drives a pulse tick of 0.2 times σ_sway at 70 bpm, scaling with heart rate. Shots fired 100 to 300 ms after a beat take an extra 0.3 times σ_sway. Exertion multiplies sway by `1 + ((HR − 70)/85)·e(rank)`, with e falling from 1.0 at rank 0 to 0.1 at rank 20. This reflects the biathletes' immunity at high heart rate.

**Trigger and flinch.** Apply trigger error as a displacement during the last 0.25 s before the shot, the window the training trackers measure. It is random with σ_trigger, multiplied by the trigger-weight factor. Separately, each shot can produce a flinch, with the per-shot chance from the rank table. Multiply that chance by 1.5 for heavy-recoil or loud guns (.454, 12-gauge, .308, magnum sniper) and by 0.6 for 5.56 or 9mm long guns. A flinch throws the shot low, or low-left for a right-hander, by 8 to 15 mrad with a handgun or 3 to 5 mrad with a long gun (estimate; the direction is practitioner lore from [Lucky Gunner](https://www.luckygunner.com/lounge/diagnostic-pistol-target-waste-time/)). A double-action first shot gets the 1.5x trigger factor, which separates a revolver's first shot from a single-action follow-up. Hearing protection and practice should lower the flinch chance; in the HumRRO trainee data, flinch carried about a third of the score variance.

## Conclusion

The research shows a skill ratio of about **12 to 14 times** in shooter-side dispersion from novice to world-class: 4.0 to 0.32 mrad for long guns and 10 to 0.7 mrad for handguns. The game currently uses only **1.45x for spread and 1.4x for sway** across its twenty ranks (`SHOT_WIDE` and `SHOT_SWAY` in `world/skills.gd`). Realism would mean steepening that curve sharply. If the full 12x makes the first hours feel punishing, a compromise of about 4 to 6x still keeps the order right: a trained rifleman beats an elite pistolero at range. Most of the realism can then come from position, stress and recovery time, not from the cone alone. Skill hides most in stress resistance and recoil recovery. Ranks 0 and 12 differ about 4.5 times in calm σ, but about 10 times once return fire is applied. That fits the game's existing "rusty" penalty after a fall, and it fits the four-week fade of pressure training.

The weakest links are the estimates with no data behind them. Those are: the position multipliers, novice group sizes, the per-shot spread of the marksman carbine, LMG, .454 revolver, shotgun slug and minigun, muzzle rise in degrees, and how hip fire compares with aimed fire. The most useful next sources would be the Defence Technology 2019 paper on aiming error by firing position, ARI rifle-marksmanship reports such as DTIC ADA168362, and FM 3-22.68 chapter 5 on machine-gun beaten zones. Changing the rank curve or adding the stress, breathing and flinch systems is new gameplay. Under the project's rules it should go through the bible and Stefan's approval before other work builds on it.
