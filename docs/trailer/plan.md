# The trailer: plan and script

The living copy is the Claude Doc https://claude.ai/artifact/VeZMfsuhQ2YRdpwu1EnSFg. Times and shots come from `tools/trailer/timeline.json`.

It runs 91.5 seconds, cut to *Beneath the Iron Sky* (160 beats a minute, a bar every 1.5 s). One pilgrim's night: the nine fires
are out, the road still holds people worth walking for, the dark comes, and one fire is lit.

## Script

| Time | Shot | How it is filmed | What is seen | What is said |
| --- | --- | --- | --- | --- |
| 0:00.0 | 1. `dead_beacon` | Camera on a slow rail | First light on the ash plain. The beacon Restraint stands dark, red smoke going straight up from its bowl. | *There were nine fires. We let them go out.* |
| 0:06.1 | 2. `ridge` | First person, walking | The pilgrim looks at the dead bowl, then turns round to the smoke of a town and sets off toward it. | *Speeb does not lead. Speeb lights the hill, and waits to see who walks.* |
| 0:12.1 | 3. `dunes_run` | First person, running | Over a crest of the Rust Dunes into a low sun, purple smoke from a great one's lair on the horizon. |  |
| 0:15.1 | 4. `forest` | First person, walking | Under the trees of the Dead Forest, light falling between the trunks. |  |
| 0:18.1 | 5. `cinderwick` | First person, walking in | Cinderwick in the morning. Maud, its elder, turns and greets the newcomer. | Maud, in the game: *You walked out of the dust alive. Few do. Sit, if you can still bend.* |
| 0:24.1 | 6. `hesk_wide` | Camera on a slow rail | Saint Hesk's Crossing from the air in the last of the sun, walled and smoking. |  |
| 0:27.1 | 7. `hesk_street` | First person, walking | A lane in the city at dusk, shop signs overhead, windows lighting up. | *Speeb does not count the houses. Speeb counts the lamps that are lit in them.* |
| 0:33.1 | 8. `lamps` | Camera on a slow rail | Cinderwick in the blue hour: a handful of lit windows and a great deal of dark. |  |
| 0:36.1 | 9. `ears` | First person, standing still | The music falls away. The electronic earmuffs go on, and the wind and the footsteps come up in them. Something moves out there. The sights come up. | *Turn your back to the dark, never to the fire.* |
| 0:41.7 | 10. `machine_gun` | First person, machine gun with red dot | The first shot lands on the song's first heavy hit. Cinder Hounds come in off the plain, in bursts, one after another. |  |
| 0:47.3 | 11. `shotgun` | First person, shotgun with red dot | In the forest. Unlit blades step out from between the trees, then a Breaker. |  |
| 0:53.3 | 12. `sniper` | First person, sniper rifle | Salt flats, broad day. One breath, one Hearthless rifleman, a long way off. |  |
| 0:56.3 | 13. `pistol` | First person, shotgun to 9 mm pistol | Black night. The shotgun fires its last shell, the pistol comes up, and its flashes are all the light there is. |  |
| 1:02.3 | 14. `last_stand` | First person, machine gun from the hip | Backed up to the dead beacon with the gun light on and everything coming. It stops when the music does. |  |
| 1:06.2 | 15. `bowl` | First person, walking | Silence. The foot of the beacon, then a long look up at the bowl. | *Light one. It is enough to begin.* |
| 1:11.7 | 16. `catches` | First person, looking up | The bowl catches on the song's second heavy hit, and the pilgrim steps back from it. |  |
| 1:15.1 | 17. `pillar` | Camera on a slow rail | The lit beacon at first light, its pillar of fire going up as the camera draws off. |  |
| 1:18.8 | 18. `gun_a` | First person, shotgun with red dot | Two Unlit, two shells. |  |
| 1:20.3 | 19. `gun_b` | First person, machine gun with red dot | One long burst into the dark. |  |
| 1:21.8 | 20. `gun_c` | First person, 9 mm pistol | Three Hearthless on the salt at sundown, quick shots. |  |
| 1:23.3 | 21. `title` | Camera on a slow rail, then black | Cinderwick asleep, and over it, far off, one fire burning. The name: BRELM. The picture goes dark as the song ends. | *Speeb sees.* |

## Voices

A narrator, the Keeper: an old man who has tended a fire on a cold hill all his life. His lines are recorded from the Trailer tab of
the Brelm Voices app (`tools/voices/trailer.json`) and never packed with the game. Maud says her own line in the game.

| Time | Line | Where it comes from |
| --- | --- | --- |
| 0:01.6 | There were nine fires. We let them go out. | New line for the trailer |
| 0:06.5 | Speeb does not lead. Speeb lights the hill, and waits to see who walks. | Book of Speeb, Lanterns 2:9 |
| 0:29.2 | Speeb does not count the houses. Speeb counts the lamps that are lit in them. | Book of Speeb, Hearths 3:4 |
| 0:37.2 | Turn your back to the dark, never to the fire. | Book of Speeb, Lanterns 4:6 |
| 1:07.9 | Light one. It is enough to begin. | Book of Speeb, Ash 4:9 |
| 1:28.0 | Speeb sees. | The faithful's saying (bible, Tab 1) |

## Rules

- **Guns** (Stefan's choice): the shotgun with a red dot and the 9 mm pistol, both unsuppressed, and the machine gun, also with a red dot. The sniper rifle
  gets one short shot. The rocket launcher was tried, looked forced, and was left out.
- **Hearing:** the electronic earmuffs go on in `ears` and stay on, so the guns are heard through them as in play, and the quiet is heard louder.
- **Played, not railed.** In every first-person shot the view is turned by mouse movement sent through the game's own input, and the feet are
  keys (`tools/trailer/hand.gd`): swipes that land a little off and are corrected, a mouse that is lifted on a wide turn, moving foes
  followed a little late. The guns fire, kick, rack and miss by the game's rules, and foes die of where they are hit.
- **Feet and aim:** in every fight but the sniper's the player keeps moving: steps from side to side, backs away as they close in, rolls
  when one is nearly on them. Each burst is aimed at a different part of the foe, and some are let off too soon and miss.
- **Camera on rails** only where nobody is standing: five wide views.
- **No names float** over people, places and foes, and the game's screen is off.

## Filming it

Double-click `tools/trailer/Film the Brelm trailer.bat` on a PC with a graphics card. `tools/trailer/film.py` says what it does and its options
(`--draft` for a small quick cut, `--shots a,b` to film some again, `--splice-only` to mix again after new voices or music).
The song is Stefan's own and is not in this repository: put `beneath_the_iron_sky.mp3` in the film's folder (`D:\BrelmTrailer`).

- `director.gd` runs inside the game (argument `film=`), sets each stage out of sight and films it. `film=live` keeps the world up for working on shots.
- `shots.gd` holds the shots, one function each.
- `timeline.json` holds the order, lengths, voice times and levels.
