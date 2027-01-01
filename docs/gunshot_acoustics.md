# Gunshots: indoors, outdoors and suppressed

Notes behind how the game plays a shot (`scripts/weapon.gd` SHOT_DB / SUPP_DB, `scripts/level.gd` sfx, _reach, _carry,
ROOM_DB, WALL_DB). The figures are rounded from the sources below; the game keeps their proportions, not their
absolute levels.

## What real shots do

| | Real world | In the game |
|---|---|---|
| Bare shot at the shooter | Peak about 150-170 dB SPL: .22 about 140, 9 mm and .45 pistols about 155-160, 12 gauge about 160-165, full-power rifles about 165-170. | SHOT_DB sets each gun by its round, from the .45 (lowest) to the 7.62x54R (highest). Unchanged. |
| Outdoors with distance | Spreads at about 6 dB less for each doubling of distance, and the air takes the highs first, so a far shot is a low boom with no crack. A rifle can be heard 1-2 miles off in still air. | Inverse-distance falloff, 6 dB per doubling from full level at 45 m (was 30 m, so every far shot is now about 3.5 dB louder; foes' shots sit 5 dB under one's own, was 7), a far take ("_far", without the crack) past 45 m, and a high cut. A shot fades only by distance, with a gentle high cut. It is cut off only far out: pistols and SMGs at 700 m, shotguns at 900 m, rifles at 1 km and the sniper at 1.2 km (before 0.39 it was 200-350 m, with a steep fade and a -24 dB high cut that made far shots near silent). |
| Suppressor | Takes about 20-35 dB off the muzzle blast. A 9 mm becomes about 125-135 dB, still as loud as a nail gun. A supersonic rifle bullet still cracks as it passes, so a suppressed rifle stays loud downrange. A revolver leaks through its cylinder gap. | Pistols, SMGs and shotguns now play about 20 dB under the bare shot (was 15), fade from 20 m and are gone by 50 m. Foes hear them within 15 m (was 20). Suppressed rifles stay about 15 dB under, carry to 140 m and alert foes within 45 m, because of the crack. Revolvers are barely quieter. |
| Indoors, at the shooter | Hard walls throw the blast back. The peak rises a few dB, and the shot rings on with reflections that last much longer than outdoors. | A shot heard indoors is 3 dB louder, and the gun line gets a short, bright room reverb while you are under a roof or below ground. |
| Through a wall | A building's walls take about 15-30 dB and nearly all the high frequencies. A shot outside sounds like a dull thump from inside, and the other way round. | When the shot and the listener are on different sides (one roofed, one not), the shot loses 15 dB, is cut to 700 Hz and carries half as far. Foes outside hear a shot fired indoors at 60 % of the usual radius. |

"Indoors" is anywhere with a roof overhead (a ray straight up hits something) or inside the hall below the waste.

## Hearing

The ears are worked out in `world/ears.gd` (WEars). Every loud shot or burst tires each pilgrim's ears by the level that reaches the eardrum.

**What was measured, and what the game does with it:**

| Measured | In the game |
|---|---|
| Onset varies widely. 25 of 40 soldiers had tinnitus after 20 unprotected Kalashnikov rounds; in Finnish conscripts 41% of injuries came from a single shot or blast, 92% within 2 m of the gun | A bare 160 dB shot gives a dose of 1 (3 dB more is twice that) and the ears ring at 18: about 21 shots of the 9 mm, 19 of the HK416, 10 of the .454, 4 of a braked HK416. A frag at 10 m or one's own rocket does it at once |
| One, two or three rounds a trigger pull did about the same harm | Within a quarter of a second only the loudest round counts |
| An unexpected shot is about 7 times worse than one's own (AHAAH, warned and unwarned) | A blast always counts 7 times, and another's shot does if nothing loud came in the second before |
| The loss is mostly 10 to 20 dB, typically about 6 kHz | Only the highs go dull (WEars.DULL), bit by bit: 10 dB as the ringing starts, 22 dB at the worst |
| It lasts hours, and the average loss was largest an hour after | "Full realism" runs on the waste's clock, where an hour is 100 seconds. "Balanced" and "Gentle" are quicker |

- **The ringing** waits for 4 seconds without a loud sound, as gunfire would cover it, unless one great bang brought it on.
- **Settings (WEars.MODES):** Balanced clears in 20 to 90 seconds. In Gentle only blasts, muzzle brakes and shots indoors ring bare ears, and it clears in 8 to 30. Full realism takes 3 to 6 minutes and deepens for the first 100 seconds. A second setting turns off the tone alone, for players who have tinnitus, or all of it.
- **Tuning, not measurement:** the dose that rings, the doubling indoors, the doubling for one's own launcher, the recovery times and the 4 seconds. The studies vary too widely to give one figure.
- A night's sleep, a healer or a fall clears the ears.

What is worn in the Ears slot shapes everything heard, much as the real thing does. Each piece carries its attenuation at 125 Hz to 8 kHz (`att` in `world/warms.gd`), and the game applies half of it in dB (WEars.DEPTH). Game sound is already squeezed into a narrow range, so the full depth would leave the world silent. The shape stays as measured.

| Piece | Model | dB off at 125 / 250 / 500 / 1k / 2k / 4k / 8k Hz |
|---|---|---|
| Cotton Plugs | Dry cotton wool (an estimate: about 5-10 dB, mostly in the highs) | 3 / 4 / 5 / 7 / 10 / 13 / 15 |
| Earplugs | Foam earplug, 3M E-A-R Classic corded (measured mean) | 24 / 26 / 30 / 30 / 34 / 43 / 42 |
| Earmuffs | Passive earmuff, 3M Peltor Optime III headband (measured mean). Little comes off at the lows, so the world goes dull and boomy | 18 / 23 / 35 / 41 / 35 / 42 / 40 |
| Electronic Earmuffs | Slim electronic shooting muff, about NRR 22 (an estimate for its passive cups) | 13 / 16 / 23 / 29 / 32 / 36 / 37 |

### Electronic muffs (0.53)

The electronic pair works as real level-dependent muffs do (3M Peltor, Howard Leight Impact): microphones on the cups play the world in, and a fast compressor holds what they put out to 82 dB SPL. The cups keep their own passive damping underneath all the time. Until 0.53 the game played the world through a narrow 150 Hz to 6 kHz band and cut the microphones by distance, so everything sounded thin and muffled, even far, quiet sounds that real muffs pass untouched. Now (`WEars`, `squeeze` and `_through`):
- **Quiet sounds pass as they are.** The microphones are open from about 50 Hz to 12 kHz and raised 3 dB by their gain. A sound under the limit is not touched, however far off it is.
- **The limiter.** Any shot or blast over 82 dB at the ear (its level from the gun model, plus the gain) squeezes the microphones by exactly how far it is over. This happens in the frame the shot plays (a real attack is a millisecond or two). The squeeze holds 20 ms, then lets go with a 90 ms time constant, as good muffs recover in 50 to 150 ms.
- **What is heard is the sum.** In each octave band the ear gets the microphones' copy (gain minus the squeeze) plus what leaks through the cups (the band's passive attenuation), added as powers. This applies to the shot itself and to the world around it. So a far shot comes through the microphones, crisp but held down. Your own rifle at the cheek is squeezed some 80 dB, and what you hear of it is mostly the cups' dull leak, as with real muffs. Played at half depth, as the passive pieces are.
- **Hiss:** a faint circuit hiss plays while they are on, and it is squeezed with the microphones.

Music is not heard through the ears. Plugs and muffs dull it at 30 % depth so it sits with the rest, and the electronic pair leaves it as it is.

A Godot compressor keyed by the Guns line (a sidechain) was tried for the limiter first. Recorded with the movie writer, it set in about 220 ms after the shot and released far more slowly than it was set to. So the squeeze is driven from the shot events instead, which react within one frame.

## Code-made shots (playtest)

With "Code-made gunshots (playtest)" on in Settings (`Game.sim_shots`, on by default on this branch), shots are
not the recordings but takes made by an acoustic model, `tools/gunsynth.py`. They are baked into
`assets/audio/gs_*.ogg` by `tools/bake_gunsynth.py`, which also writes their level table, `scripts/gun_sim.gd`
(GunSim). Run the bake again after changing the model. The listening page from the previews has every clip.

The model, in short:
- **Muzzle blast:** a Friedlander wave at the measured level (`/mnt/project-files/arms/calibres.json`, the same
  table as `scripts/calibres.gd`). Exit pressure scales with barrel length, and the blast is directional (10-16 dB
  from side to rear). Each muzzle device does what it measurably does: brake, compensator, flash hider, suppressor
  (with first-round pop and a revolver's gap).
- **At the shooter:** the gas jet, the scatter off hands, arms and gun (small scatterers, so no low boost), a
  damped thud through the gun, and the action's parts by modal synthesis.
- **Propagation:** ISO 9613-1 air absorption. Ground reflection uses Delany-Bazley impedance with the spherical
  ground wave, made partly incoherent by the wind's eddies. Weather refracts the sound, with an upwind shadow
  zone. Ridges use Maekawa, walls use the mass law with leaks, and rooms use image sources with a three-band tail.
  Far levels are fitted to measured ranges (a pistol falls to 65 dB(A) at about 1 km ahead, a shotgun at about
  2 km; Paakkonen 2008).
- **The bullet's crack:** a Whitham N-wave from the round's size and its speed where its Mach cone leaves the line
  (`Calibres.flight`), so it cracks only while it is supersonic.
- **The ear stage:** a 160 dB shot cannot be played, so the take is shaped as the ear weighs it. The spike is held
  near the body, and the shot's own dense first 10-30 ms is played as one block, then it falls away. The acoustic
  reflex takes the lows of what follows past 130 dB. Level maps as heard = 145 + 0.85 (L - 145), so a louder round
  plays plainly louder.

In the game:
- **One's own shot:** its take for what is fitted (`Arms.sim_own`). A brake or a can has its own takes. A
  compensator, flash hider, heavy can or barrel moves the level as the model gives. Under a roof the shot rings in
  a ruin's room (about 0.9 s), so the Guns line's reverb is off.
- **Someone else's shot** (`Level.sim_shot`): played at the model's level for that distance (GunSim.at), louder
  ahead of the muzzle and quieter behind it. It arrives after distance / 343 m/s, with a 15 m or 300 m take. A
  supersonic round that passes within 60 m cracks first (`Level.sim_crack`). Foes' rounds pass a step or two off.
- **The mix:** everything but the guns sits 15 dB under them (Game.SIM_WORLD_DB). After a shot over 130 dB at the
  ear the world ducks up to 20 dB, holds 0.12 s and comes back (Game.duck_world).
- **The ears:** the dose follows the level at the eardrum, by the equal-energy rule: 1 per shot at 160 dB, twice
  that per 3 dB more (see Hearing). Under each Ears piece it uses impulse figures. Muffs give under 10 dB below 400 Hz against a
  shot, and a long gun's stock lifts the right cup's seal, so a rifle through electronic muffs still reaches about
  145 dB (Murphy et al., shooting glasses and earmuff attenuation with firearm impulses).

**Suppressed takes (0.53).** The can's blast had been stretched to four times its length and heavily low-passed, so a suppressed rifle sounded like a muffled thump (its spectrum centred near 320 Hz). It is now stretched to twice its length, and more of the direct blast is kept (centre near 580 Hz for the sniper rifle). With the blast some 22 dB down, the shooter of a supersonic round also hears the bullet itself: its Mach cone sweeps the ground ahead, and rough ground, scrub and stone throw the snap back as a crackle in the first tenth of a second (`gunsynth.back_scatter`). It peaks about 15 dB under the blast. Subsonic rounds and shotguns have none. Rebaked with `tools/bake_supp.py`, which leaves the rest of the table alone.

## Code-made impacts

With the same toggle on, a round striking something is heard as `tools/impactsynth.py` makes it, baked by
`tools/bake_impacts.py` into `assets/audio/gs_hit_*.ogg` and `scripts/hit_sim.gd` (HitSim). The listening page
from the previews has every clip.

- **The parts of a hit:**
  - The stop: the round brought to rest in tens of microseconds, a sharp click (Richards' acceleration noise).
  - The ring: a plate's modes (Leissa), struck by the round's momentum over its contact time, each radiating by
    its radiation efficiency (Maidanik) and dying by its damping. A round that goes through gives up only what it
    loses on the way.
  - The push: a body is pushed out by the bullet's temporary cavity (about 2.5 ml per joule left in it, opening in
    1-2 ms; Schyma 2019), a small pulsing source. In a chest the lungs take up most of it.
  - Soil and water thrown: a third of a crater's soil is thrown out, then falls back as clods and grit. A splash
    makes bubbles that ring at their Minnaert pitch.
  - The break: stone spalls, glass shatters and wood splits, with the chips, shards or splinters falling after.
- **Ricochets:** the round tumbles away and whines at twice its tumbling rate, with weaker tones from its
  precession. The whine falls in pitch as the spin dies and grows louder as v cubed.
- **In the game:**
  - Surfaces: iron, stone, wood, earth and water for cover. A body's matter is flesh, armour, glass, bone or shell.
  - Classes of round: a 9 mm, buckshot, a 5.56, or a full-power rifle round or magnum.
  - Level: within its class, the level moves with the round's energy where it lands. It falls with distance
    (with a duller take past about 20 m), drops 15 dB through a wall, and arrives after distance / 343 m/s.
  - Ghosts keep their own sound.

## Code-made blasts, rockets and the gunship

With the same toggle on, bursts and rockets come from `tools/blastsynth.py` and the gunship from
`tools/helisynth.py`, baked by `tools/bake_blastsynth.py` into `assets/audio/gs_{blast,rocket,loop,m230}*.ogg` and
`scripts/blast_sim.gd` (BlastSim). `tools/blastsynth_preview.py` makes the listening clips.

- **A burst:** the Kinney-Graham blast wave by scaled distance, its echo off the ground, the ground thrown up and
  falling back, and the fragments' own small cracks. The frag model gives 165 dB at 15 m; the US Army measured 164 for
  the M26. Behind a wall the lows come round and the highs do not.
- **What a burst does** (`Arms.blast`, BURSTS): the blast falls off within its radius, and about a third of it comes
  round cover. Fragments go farther, fewer of them the farther off, and only to what stands open to the burst: legs,
  chest and head are each looked for.
- **The RPG-7:** out of the tube at 117 m/s, the motor lights at 11 m and burns half a second to about 294 m/s, then
  it coasts, falls, and bursts by itself after 4.5 s. The launch reaches some 180 dB at the ear (from the M72's
  measured 182), and the back-blast harms what stands behind.
- **What flies** (`scripts/flight_voice.gd`, FlightVoice): the rocket, the Hellfire and the helicopter are heard from
  where they were when the sound left them, with the pitch shift, loudness and direction that gives.
- **The AH-64D:** the main rotor's four blades at 4.86 turns a second, the tail rotor's two scissored pairs, the
  turbines and the wash, at the Army's measured levels (98 dB(A) at 100 ft to 70 at 2,000 ft).
- **The M230:** 625 rounds a minute at 805 m/s, in bursts of ten. Each round is heard at the gun and where it bursts.
- **Estimates, not measurements:** the RPG warhead's filling (400 g), the cannon's level to the side (169 dB at 1 m),
  and the Hellfire's explosive (4 kg), push (180 m/s²) and motor level.

## Audio profiles

Options, Sound, Audio profile picks what the world is heard through (`scripts/audio_profiles.gd`). Everything in the
world goes through one line, "Field"; the menus and the music do not. The default leaves that line idle.

- **Action camera:** a small microphone overloaded: the band cut at 90 Hz and 15 kHz, the top of a shot cut flat, a
  fast gain control and a slow one of about a second (Maher and Shaw measured that on a voice recorder; no figures for
  a particular camera were found).
- **Soft, Boomy, Loud, Crisp, Film:** tuned by measurement and by taste, not taken from a device.

The profile changes only the sound, never what a shot does to the pilgrim's ears or what foes hear.
`python3 tools/audio_profiles.py <out>` plays scenes through each profile in Godot itself and keeps the clips.

## Sources

- CDC/NIOSH, The reduction of gunshot noise and auditory risk through the use of firearm suppressors and low-velocity ammunition: https://stacks.cdc.gov/view/cdc/211059 (also https://pubmed.ncbi.nlm.nih.gov/29299940/)
- Firearm sound pressure levels in decibels (public comment, Vermont legislature, 2022): https://legislature.vermont.gov/Documents/2022/WorkGroups/House%20Natural/Bills/S.281/Public%20Comment/S.281~George%20Till~Firearm%20Sound%20Pressure%20Levels%20in%20Decibels~4-19-2022.pdf
- Suppressor measurements, PMC8588962: https://pmc.ncbi.nlm.nih.gov/articles/PMC8588962
- Silencer Shop, What does a gunshot sound like: https://www.silencershop.com/blog/what-does-gunshot-sound-like
- Institute of Acoustics, Extreme acoustics in the shooting range (2023): https://www.ioa.org.uk/sites/default/files/Extreme%20acoustics%20in%20the%20shooting%20range_september_-_october_2023.pdf
- SFU Handbook for Acoustic Ecology, Sound propagation: https://www.sfu.ca/sonic-studio-webdav/cmns/Handbook5/handbook/Sound_Propagation.html
- AFTE, Physics and mathematical analysis of gunshot sounds: https://afte.org/?p=34489
- 3M E-A-R Classic earplugs, technical data (octave band attenuation): https://multimedia.3m.com/mws/media/1734107O/passive-hearing-core-surge-classic-earplugs-tds-en-lr-uknb-pdf.pdf
- 3M Peltor Optime III earmuffs, technical data: https://multimedia.3m.com/mws/media/2237254O/3m-anz-2022-tech-data-sheet-3m-peltor-optime-iii-series-earmuffs.pdf
- Paakkonen, environmental noise of shooting ranges, 65 dB LAImax distances: https://www.researchgate.net/figure/Dispersion-of-noise-generated-by-guns-Curves-depict-the-maximum-sound-level-of-65-dB_fig1_5323900
- Murphy et al., the effect of shooting glasses on earmuff attenuation with firearm impulses: https://canadianaudiologist.ca/?p=14063
- Murphy et al., spectral analysis of hearing protector impulsive insertion loss: https://pmc.ncbi.nlm.nih.gov/articles/PMC5419028/
- Schyma et al. 2019, Ballistic gelatine: what we see and what we get (temporary cavity sizes and times): https://boris.unibe.ch/134834/1/Schyma2019_Article_BallisticGelatineWhatWeSeeAndW.pdf
- Richards, Energy input, vibrational level and machinery noise (acceleration and ringing noise): https://www.ioa.org.uk/system/files/publications/EJ%20RICHARDS%20ENERGY%20INPUT%20VIBRATIONAL%20LEVEL%20AND%20MACHINERY%20NOISE%20SOME%20SIMPLE%20RELATIONSHIPS.pdf
- Why ricocheted bullets whistle (a recorded ricochet's tones): https://sky-lights.org/2021/08/23/qa-why-ricocheted-bullets-whistle/
- 3M, Hearing protection for impulse noise (technical bulletin: PELTOR level-dependent muffs limit the microphones to 82 dB SPL): https://multimedia.3m.com/mws/media/1087488O/hearing-protection-for-impulse-noise-technical-bulletin.pdf
- Hearing Review, How electronic hearing protection works (compressor gain and attack time): https://hearingreview.com/2016/11/back-basics-electronic-hearing-protection-work/
- Shooting Illustrated, The science behind electronic hearing protection (82 dB cutoff, clipping and compression): https://www.shootingillustrated.com/articles/2021/2/7/the-science-behind-electronic-hearing-protection
- Rezaee et al. 2012, tinnitus after 20 rounds in training: https://pmc.ncbi.nlm.nih.gov/articles/PMC3989570
- Acute acoustic trauma in Finnish conscripts, shots and distances: https://pubmed.ncbi.nlm.nih.gov/9187006/
- Acute acoustic trauma after assault rifle noise, Finnish Defence Forces: https://pmc.ncbi.nlm.nih.gov/articles/PMC9961644/
- Garinther and Kryter 1965, Auditory and acoustical evaluation of several shoulder-rifles: https://apps.dtic.mil/sti/tr/pdf/AD0615934.pdf
- US Army Research Laboratory, weapon noise analysed with AHAAH (warned and unwarned ears): https://arl.devcom.army.mil/wp-content/uploads/sites/3/2022/09/Weapon_noise_AHAAH.pdf
- Cabanis, Dancer et al. 1992, temporary threshold shift after rifle noise, largest an hour after: https://stacks.cdc.gov/view/cdc/243237
- Maher and Shaw, Gunshot recordings from a digital voice recorder (AES, 2014)
- Kinney and Graham, Explosive Shocks in Air (1985), the blast wave by scaled distance
- US Army CHPPM 2009 helicopter levels, as cited in the Joint Base Lewis-McChord scoping document
- Vibrationdata, April 2003, an Apache's recorded spectrum
- Wikipedia, M230 chain gun, AGM-114 Hellfire and RPG-7 (rates, speeds and weights)
