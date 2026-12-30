# The quality bar before anything online
Nothing of `ONLINE.md` is built until every **gate** here is passed. A gate is passed by a measurement or by people playing, never by an opinion.
What this can't be: a game with a big studio's cast, film scenes and hundred hours. What it can be: a short game where nothing that is there feels cheaper than in one.

## Where it stands (30 December 2026, version 1.2.0)
| Area | Known | Not known, or not good enough |
|---|---|---|
| Speed | 165 pictures a second at 2560x1440, High, on an RTX 4070 Ti SUPER (1.0.1) | One very fast card only. It needs 4.0 to 5.2 ms of the 6.1 ms there are, so slower cards are the real question. 1 picture in 100 took 7.5 to 8 ms: a small stutter. Nothing measured since the giants, mountains and rocks got more detail |
| Steadiness | One 51 ms hitch in 8 minutes; robots play the whole game with a clean log and nothing piling up | No reports from other computers. A crash leaves nothing a player can easily send |
| Driving | Every road can be driven at any speed; a swinging knee no longer throws the wheel | No person has judged 1.1.0 yet |
| Gameplay | Five giants, each freed its own way; 10 runs, 80 sparks | No new player has been watched. Unknown: where they get lost, what bores them, how long it lasts, whether the five feel different enough |
| Looks | Mountains, weather, Burr, giants redone | Trees change shape at 75 and 210 m without a blend; dark forest floor; Wether's feathers over its road; Burr sinks into Thresher's inner walls; camera too close at Marrow's and Widow's first clamp; Burr's movement is all computed, with few gestures |
| Sound | Effects from real recordings, own music | Never heard on real speakers by the maker of the changes; the music was called "ok", which is not enough |
| Comfort | Every key can change, large letters, colour choice, no-shake, level view, no flashes | English only. No single-press choice for everything that is held |
| Getting it | Installer, own updates | Windows warns about an unknown maker (a certificate costs money, so this stays) |

## The work, in this order
1. **Speed on ordinary computers.**
   - The speed report gets a **bench**: a fixed two-minute ride in Options that every tester can run, with the same result line for each quality.
   - Find what the 5 ms on the card is spent on (grass, trees, shadows, fog, giants), and halve the dearest.
   - Even pictures: find why 1 in 100 is late, and warm up whatever is still made ready during play.
   - **Gate:** steady 60 on a GTX 1060 / RX 580 class card at 1080p, Low or Medium; steady 60 on a laptop with an RTX 3050 on Medium or better; 1 picture in 100 no later than 1.3 times the usual; no hitch over 50 ms after the first minute. Needs reports from at least three different computers.
2. **The feel of driving and climbing.** Owner's and friends' notes on 1.2.0, then tune. Clear signs of grip about to be lost, better landings, rumble per surface.
   - **Gate:** four of five new players get up Marrow without help and without calling the driving annoying.
3. **The known faults** in the table above, then a second full hunt by fresh eyes with pictures of every place on every giant.
   - **Gate:** two hunts in a row find nothing a player would notice.
4. **The first half hour.** Watch, or ask, new players. Fix each place where two of them stop.
   - **Gate:** nobody is stuck for more than two minutes.
5. **Depth.** One surprise on each giant that no other has; stronger moments when each wakes; a reason to come back (harder runs, ghosts of your friends' times by file or code).
   - **Gate:** testers can say in one sentence how each giant differs, and most finish the game.
6. **Character and picture.** Gestures for Burr (hurt, proud, cold, curious), blended trees, light on the forest floor, small life close up.
   - **Gate:** side by side with three admired games of its size, in stills and moving, no area is clearly the weak one.
7. **Sound and music.** Mix on real speakers and headphones; music that follows what happens; each giant recognised with eyes closed.
   - **Gate:** testers score both 4 of 5 or better.
8. **Steadiness.** After a crash the next start offers a report file to send by hand. Long runs on real machines.
   - **Gate:** 20 hours of play by testers with no crash and no lost journey.
9. **Comfort and language.** Hold-or-press for every held button. All words in one table, so languages can be added.
   - **Gate:** the whole game with one hand's fewest buttons, and with sound off, without losing anything.

## What testers are asked
`speed_test.txt` (Options, Picture, Speed test, from the first screen) and `speed.txt` (the same folder), then five questions: Where did you stop, and why? What annoyed you? When did you smile? How did the driving feel, 1 to 5? Would you play on tomorrow?
