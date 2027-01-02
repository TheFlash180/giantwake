# The quality bar before anything online
Nothing of `ONLINE.md` is built until every **gate** here is passed. A gate is passed by a measurement or by people playing, never by an opinion.
What this can't be: a game with a big studio's cast, film scenes and hundred hours. What it can be: a short game where nothing that is there feels cheaper than in one.

## Where it stands (2 January 2027, version 1.10.4)
| Area | Known | Not known, or not good enough |
|---|---|---|
| Speed | On an RTX 4070 Ti SUPER at 2560x1440 (1.8.0, four views, all at 100% 3D resolution): Low 301 to 328 pictures a second, Medium 215 to 240, High 147 to 183, Ultra 93 to 139. Slowest 1 in 100: 8.1 ms on High, 12.4 on Ultra. Against 1.3.1 the forest is faster (High 134 to 147, Ultra 80 to 93) though more is drawn; Low and Medium can't be compared, 1.3.1 ran them at 50 and 58%. Dearest on Ultra by a giant: sun shadows 2.5 ms, dark corners 1.5, ground 1.4, giants 1.1 | One very fast card only. The woods and ferns of 1.8.1 are not measured **1.10.1 on the same computer: High 119 to 140, Ultra 76 to 106, so a quarter to a third slower than 1.8.0.** Dearer by a giant on Ultra: giants +0.8 ms, ground +0.4, sun shadows +0.4, trees +0.3, but also SSAO and glow +0.35 each, which nobody changed, so part of it may be the card being busy (another window was in front for part of that test). The fixed sum in the report (since 1.10.2) will tell. 1.10.3 leaves out what can't be seen anyway: snow and its drifts below the snow line, far woods and far tufts close by, moss where none grows (pictures before and after are the same). |
| Steadiness | No hitch over 50 ms in the last report (1.3.1); robots play the whole game with a clean log and nothing piling up | No reports from other computers |
| Driving | Every road can be driven at any speed; a swinging knee no longer throws the wheel | No person has judged 1.1.0 yet |
| Gameplay | The owner finished it and called it fun overall. Five giants, each freed its own way; 10 runs, 80 sparks; a friend's best runs can ride along | No new player has been watched. Unknown: where they get lost, what bores them, how long it lasts, whether the five feel different enough |
| Looks | Mountains, weather, Burr, giants redone | Burr's movement is all computed. It now has gestures: dizzy, wet, proud, cold, in awe, tired of waiting |
| Sound | Effects from real recordings, own music | Never heard on real speakers by the maker of the changes; the music was called "ok", which is not enough |
| Comfort | Every key can change, large letters, colour choice, no-shake, level view, no flashes; six languages | No native speaker has read the translations yet. |
| Getting it | Installer, own updates | Windows warns about an unknown maker (a certificate costs money, so this stays) |

## The work, in this order
1. **Speed on ordinary computers.**
   - The speed report gets a **bench**: a fixed two-minute ride in Options that every tester can run, with the same result line for each quality.
   - Find what the 5 ms on the card is spent on (grass, trees, shadows, fog, giants), and halve the dearest.
   - Even pictures: find why 1 in 100 is late, and warm up whatever is still made ready during play.
   - **Gate:** steady 60 on a GTX 1060 / RX 580 class card at 1080p, Low or Medium; steady 60 on a laptop with an RTX 3050 on Medium or better; 1 picture in 100 no later than 1.3 times the usual; no hitch over 50 ms after the first minute. Needs reports from at least three different computers.
2. **The feel of driving and climbing.** Owner's and friends' notes on 1.2.0, then tune. Built, not yet judged by anyone: a warning near a road's edge, and a hum per kind of ground. Landings too: the tyre gives, the view dips, and along a slope it is a touch, not a crash.
   - **Gate:** four of five new players get up Marrow without help and without calling the driving annoying.
3. **The known faults** in the table above, then a second full hunt by fresh eyes with pictures of every place on every giant.
   - Hunts so far: three found faults (all mended), the fourth (ground, clamps and lamps of all five) found none, and neither did the fifth (18 places in the valley, by day, in rain and in mist). So passed as far as the maker's own eyes go; players have the last word.
   - **Gate:** two hunts in a row find nothing a player would notice.
4. **The first half hour.** Watch, or ask, new players. Fix each place where two of them stop.
   - Done in 1.8.0: who gets no further for about two minutes is told the fitting lesson again, and `speed.txt` ends with a diary of where a player stopped and for how long.
   - **Gate:** nobody is stuck for more than two minutes.
5. **Depth.** One surprise on each giant that no other has; stronger moments when each wakes; a reason to come back (harder runs; done: friends' rides as ghosts, by a file sent by hand).
   - Done in 1.8.0: each waking sends its light over the valley, what it changes changes behind it, and every giant has a moment of its own in the air (rain on the lens, seeds, a gust of feathers, tolling rings, rising lights).
   - **Gate:** testers can say in one sentence how each giant differs, and most finish the game.
6. **Character and picture.** Gestures for Burr (hurt, proud, cold, curious), blended trees, light on the forest floor, small life close up.
   - Done in 1.8.1: one picture of the woods from above (`flora.gd` `_wood`) darkens the earth under trees, and past the reach of the real shadows gives every tree a shadow on the ground and on its neighbours. Low gains most: its trees cast real shadows only to 30 m. Ferns (`fern.gdshader`) stand in beds, as tall as real ones; they sway, part before Burr, are brown where the land is dry, and grow in with distance instead of popping up.
   - Done in 1.8.2: stones, boulders and fallen trunks grow in the same way (`reach` in `rock.gdshader` and `crag.gdshader`); before, whole groups of them appeared at once.
   - Done in 1.8.2: small life close up (`life.gd`: butterflies and mushrooms, none of it drawn past 55 m), and snow on the ferns (`snow_line` in `fern.gdshader`).
   - Done in 1.8.3: trees, stones and trunks blend into the ground (`footing` in `common.gdshaderinc`, and the foot in `bark.gdshader`); trees frost by the ground's own snow line; own boulders in place of a torn scan; ground, hull and bark textures in BC7 (`high_quality` in their `.import`), because BC3 showed its blocks in snow.
   - Done in 1.8.4: the giants' track (`worn` in `common.gdshaderinc`): ragged edges, islands of grass, stony and trodden ground, puddles in the rain (`pool` in `terrain.gdshader`); lamp posts in the lake on stone piers; fine grain on cliffs within 55 m (`close` in `terrain.gdshader`).
   - Done in 1.8.5: the meadow in flower (`bloom_at` in `common.gdshaderinc`): the last blade of a tuft carries a blossom, and past the last blade the ground takes the drift's colour. No extra objects; about 20% more triangles in the nearest grass. Ledges and cracks on cliffs from 25 m on (`keep` in `terrain.gdshader`), moss in clumps (`clump` in `crag.gdshader`).
   - Done in 1.8.6: Hip and knee casings (`casing` in `tools/legs.py`); faces in one plane are lifted apart when a giant is built (`part_fights` in `tools/kit.py`: 135 m² on the Thresher, none left anywhere); lamp housings stand on their posts; sheaves of single stalks (`sheaf` in `tools/extras.py`). The camera begins on a side with room when Burr wakes at a lamp or hops free (`snap` in `cam_rig.gd`, `tools/test.sh camera_room`).
   - Done in 1.8.7: windows with a room behind the glass (`window.gdshader`), the round hut's shading and doubled house walls (`make_life.py`); ways trodden through the village (`trodden` in `common.gdshaderinc`); rain by night is dark, and lamps and windows burn in it (`WET_NIGHT` in `weather.gd`, test `life`).
   - Done in 1.8.8: the lake (`water.gdshader`): waves too small for a dot make it duller instead of gritty, calm lanes between gusts, and from Medium up the shore, mountains and giants mirrored in it (`mirror`; 12, 20 or 28 looks along the ray for each dot of water). Its cost on a card is not known: the speed test's "Water" line tells.
   - Done in 1.8.8: snow on giants in drifts (`drift` in `hull.gdshader`), the Widow's deck of boards (`fan`), her buried hook `anchor_rim` moved, and `check_pieces.py` now finds buried hooks (none on the others).
   - Done in 1.8.9: the Wether's horns are horn, not masonry (rings, threads, dark tip: `horn` in `hull.gdshader`); the Thresher's planters hold knee-high reeds instead of big spikes in front of the camera.
   - Done in 1.9.0: every lamp of every giant looked at close up (48); hanging vines with real leaves and side shoots on the Thresher and the Heron (`vine`, `ivy` in `tools/extras.py`).
   - Done in 1.9.1: firs close by (`_bough`, `_spray` in `flora.gd`): every bough a hanging, folded spray with smaller ones along it instead of one flat card; undersides dark, dark inside the crown, needles that stand apart (`under`, `near` in `tree.gdshader`). About 3,100 triangles a tree instead of 960, so they end nearer (`near` in `gfx.gd`).
   - Done in 1.9.1: on Low and Medium sunlit needles and bark shone pale as ghosts wherever no shadow lay (the edge shine of `SPECULAR`); cut in `tree.gdshader` and `bark.gdshader`, and young trees throw shadows on Medium.
   - Done after 1.10.0: the first screen looks Marrow in the face from down in the grass, asleep or walking (`_title_cam` in `main.gd`, test `title`), instead of at its side over a bare slope.
   - **Gate:** side by side with three admired games of its size, in stills and moving, no area is clearly the weak one.
7. **Sound and music.** Mix on real speakers and headphones; music that follows what happens; each giant recognised with eyes closed.
   - **Gate:** testers score both 4 of 5 or better.
8. **Steadiness.** Done: after a crash the next start offers a report file to send by hand. Long runs on real machines.
   - **Gate:** 20 hours of play by testers with no crash and no lost journey.
9. **Comfort and language.** Done: hold or press for the wheel, the tether and the glide. The words in Afrikaans, German, French, Spanish and Portuguese besides English (1.9.0); next, whatever readers of those languages say sounds wrong.
   - Sound off, looked through for 1.9.0: everything that is heard is also seen (sparks at a road's edge, the glow on Burr's back when the kick is ready, the bell clamp's shiver and light before it opens, a mite's blinking eye, dust and shake with a footfall).
   - **Gate:** the whole game with one hand's fewest buttons, and with sound off, without losing anything.

## What testers are asked
`speed_test.txt` (Options, Picture, Speed test, from the first screen) and `speed.txt` (the same folder), then five questions: Where did you stop, and why? What annoyed you? When did you smile? How did the driving feel, 1 to 5? Would you play on tomorrow?
