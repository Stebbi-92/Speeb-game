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

The ears are worked out in `world/ears.gd` (WEars). Loud guns give each pilgrim's ears a dose, and past a point they ring for a while.

What is worn in the Ears slot shapes everything heard, much as the real thing does. Each piece carries its attenuation at 125 Hz to 8 kHz (`att` in `world/warms.gd`), and the game applies half of it in dB (WEars.DEPTH). Game sound is already squeezed into a narrow range, so the full depth would leave the world silent. The shape stays as measured.

| Piece | Model | dB off at 125 / 250 / 500 / 1k / 2k / 4k / 8k Hz |
|---|---|---|
| Cotton Plugs | Dry cotton wool (an estimate: about 5-10 dB, mostly in the highs) | 3 / 4 / 5 / 7 / 10 / 13 / 15 |
| Earplugs | Foam earplug, 3M E-A-R Classic corded (measured mean) | 24 / 26 / 30 / 30 / 34 / 43 / 42 |
| Earmuffs | Passive earmuff, 3M Peltor Optime III headband (measured mean). Little comes off at the lows, so the world goes dull and boomy | 18 / 23 / 35 / 41 / 35 / 42 / 40 |
| Electronic Earmuffs | Slim electronic shooting muff, about NRR 22 (an estimate for its passive cups) | 13 / 16 / 23 / 29 / 32 / 36 / 37 |

The electronic pair hears the world, creatures and voices through its microphones rather than its cups:
- **The microphones' band:** only about 150 Hz to 6 kHz gets through (cheap ones are thin at the top), raised 4 dB by their gain.
- **The cutout:** real ones shut the microphones down at once for any sound over about 82 dB at the ear, which even a far or suppressed shot is. The game cuts those lines 24 dB at each shot, fully within 30 m and not at all past 300 m (a suppressed shot from a third as far). It holds for 60 ms, then comes back over 0.3 s.
- **The shot itself:** it comes through the cups, as with plain muffs.
- **Hiss:** a faint circuit hiss plays while they are on, and it cuts out with the microphones.

Music is not heard through the ears. Plugs and muffs dull it at 30 % depth so it sits with the rest, and the electronic pair leaves it as it is.

A Godot compressor keyed by the Guns line (a sidechain) was tried for the cutout first. Recorded with the movie writer, it set in about 220 ms after the shot and released far more slowly than it was set to. So the cutout is driven from the shot events instead, which react within one frame.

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
- Shooting Illustrated, The science behind electronic hearing protection (82 dB cutoff, clipping and compression): https://www.shootingillustrated.com/articles/2021/2/7/the-science-behind-electronic-hearing-protection
