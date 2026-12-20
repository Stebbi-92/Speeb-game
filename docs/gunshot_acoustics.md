# Gunshots: indoors, outdoors and suppressed

Notes behind how the game plays a shot (`scripts/weapon.gd` SHOT_DB / SUPP_DB, `scripts/level.gd` sfx, _reach, _carry,
ROOM_DB, WALL_DB). The figures are rounded from the sources below; the game keeps their proportions, not their
absolute levels.

## What real shots do

| | Real world | In the game |
|---|---|---|
| Bare shot at the shooter | Peak about 150-170 dB SPL: .22 about 140, 9 mm and .45 pistols about 155-160, 12 gauge about 160-165, full-power rifles about 165-170. | SHOT_DB sets each gun by its round, from the .45 (lowest) to the 7.62x54R (highest). Unchanged. |
| Outdoors with distance | Spreads at about 6 dB less for each doubling of distance, and the air takes the highs first, so a far shot is a low boom with no crack. A rifle can be heard 1-2 miles off in still air. | Inverse-distance falloff, 6 dB per doubling from full level at 45 m (was 30 m, so every far shot is now about 3.5 dB louder; foes' shots sit 5 dB under one's own, was 7), a far take ("_far", without the crack) past 45 m, and a high cut. A shot fades only by distance, with a gentle high cut. It is cut off only far out: pistols and SMGs at 700 m, shotguns at 900 m, rifles at 1 km and the sniper at 1.2 km (before 0.42 it was 200-350 m, with a steep fade and a -24 dB high cut that made far shots near silent). |
| Suppressor | Takes about 20-35 dB off the muzzle blast. A 9 mm becomes about 125-135 dB, still as loud as a nail gun. A supersonic rifle bullet still cracks as it passes, so a suppressed rifle stays loud downrange. A revolver leaks through its cylinder gap. | Pistols, SMGs and shotguns now play about 20 dB under the bare shot (was 15), fade from 20 m and are gone by 50 m. Foes hear them within 15 m (was 20). Suppressed rifles stay about 15 dB under, carry to 140 m and alert foes within 45 m, because of the crack. Revolvers are barely quieter. |
| Indoors, at the shooter | Hard walls throw the blast back. The peak rises a few dB, and the shot rings on with reflections that last much longer than outdoors. | A shot heard indoors is 3 dB louder, and the gun line gets a short, bright room reverb while you are under a roof or below ground. |
| Through a wall | A building's walls take about 15-30 dB and nearly all the high frequencies. A shot outside sounds like a dull thump from inside, and the other way round. | When the shot and the listener are on different sides (one roofed, one not), the shot loses 15 dB, is cut to 700 Hz and carries half as far. Foes outside hear a shot fired indoors at 60 % of the usual radius. |

"Indoors" is anywhere with a roof overhead (a ray straight up hits something) or inside the hall below the waste.

## Sources

- CDC/NIOSH, The reduction of gunshot noise and auditory risk through the use of firearm suppressors and low-velocity ammunition: https://stacks.cdc.gov/view/cdc/211059 (also https://pubmed.ncbi.nlm.nih.gov/29299940/)
- Firearm sound pressure levels in decibels (public comment, Vermont legislature, 2022): https://legislature.vermont.gov/Documents/2022/WorkGroups/House%20Natural/Bills/S.281/Public%20Comment/S.281~George%20Till~Firearm%20Sound%20Pressure%20Levels%20in%20Decibels~4-19-2022.pdf
- Suppressor measurements, PMC8588962: https://pmc.ncbi.nlm.nih.gov/articles/PMC8588962
- Silencer Shop, What does a gunshot sound like: https://www.silencershop.com/blog/what-does-gunshot-sound-like
- Institute of Acoustics, Extreme acoustics in the shooting range (2023): https://www.ioa.org.uk/sites/default/files/Extreme%20acoustics%20in%20the%20shooting%20range_september_-_october_2023.pdf
- SFU Handbook for Acoustic Ecology, Sound propagation: https://www.sfu.ca/sonic-studio-webdav/cmns/Handbook5/handbook/Sound_Propagation.html
- AFTE, Physics and mathematical analysis of gunshot sounds: https://afte.org/?p=34489
