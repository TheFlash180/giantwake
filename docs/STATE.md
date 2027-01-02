# Where the work stands
Read DESIGN.md first, then this. Set up a fresh machine with `tools/setup.sh`.

## Works, with a robot test for each
All tests: `tools/test.sh <name> [--giants=heron,...] [--bare]`; `tools/check.sh` compiles everything first.
- The valley, weather, day and night, lake that fills; Burr (legs, wheel, magnet roads, kick, tether, glide).
- All five giants from the first lamp to the waking: `level --id=heron` (`tools/test.sh` leaves the trees out; whether a tree stands before the camera of a waking shows only without `--bare`); every leg: `climb`; the ways drawn in each model: `ways`, `roads`.
- The Round (last road over all of them, then the open road: long hills, seven jumps, three swings, two slow turns, lights) and the ending: `round`; `--trace=1690` prints 130 metres of the ride. Between giants the road is level near every gap (`flats` in `finale.gd`), or a hook is out of reach. `tools/film.sh x skipintro awake:... round:900 warm:2 snap:a` shows a place on it.
- The whole game in one go, from an empty save through the ending: `T=1500 tools/test.sh journey` (or in parts, `--from=heron --to=wether`). The triggers, the brake and the sail: `drive`. So is what the controller lets you feel of the ground, and the shake, sparks and scrape near the edge of a magnet road (`scripts/feel.gd`; how strong it feels in the hand has not been judged). Railings stop Burr: `rails`. Leaving at awkward moments: `leave`. The first yard, the posts and the quick ways back up all five giants (`yard.gd`, `lifts.gd`): `yard` (only the last four: `yard --lifts`).
- Ten runs, sparks and waystones can all be reached: `runs`, `runs --stones`, `runs --sparks`. How long a clean climb takes, for the climb medals: `times` (it measures; some of its climbs miss, so it is no pass or fail).
- Every screen with a controller alone: `pad`. Old faults stay mended: `bugs`. Saving and loading: `again`. Random buttons: `monkey`; random buttons in the menus: `fuzz --seed=2` (it found the way to an empty screen). Script cost: `cost`.
- The valley with a controller, trees and stones and all, at full throttle: `roam`. It also has `--slab` (kerbs, a drop, a dead end), `--things` (nothing may hold Burr; 10 minutes) and `--seen` (the camera has room at the clamps). It needs the trees, so start it without `--bare`: the line `tools/test.sh` runs, with `--test=roam`. Every leg reaches its foot, asleep on a hillside and walking: `feet`.
- Languages (`scripts/words.gd`, `game/lang/*.json`): the English text in the code is the key, every label, hint and drawn word goes through `Words.t`. New words: `tools/test.sh lang --giants=marrow --lang=xx --keys=/tmp/keys.json` (a made-up language; finds what was missed and what does not fit), then `python3 tools/words.py /tmp/keys.json` and translate; `python3 tools/words.py` checks the tables. `--lang=de` plays or films it in German. Reports (speed.txt and the like) stay English.
- New versions (`scripts/updates.gd`): `update`, with a pretend page (`tools/serve_update.py`) that also drops, cuts and spoils. The Build action makes the installed game replace itself on Windows, both ways. The game reads `latest.json` beside the newest release; `tools/latest.py` makes it from the bold words of the first list in the release notes. The page has to be public for anyone's game to see it.
- Small life that comes with each giant, and the keepers' village (`life.gd`, `tools/make_life.py`): `life`, and `life --awake=marrow,wether` for a loaded save.
- Help when stuck (`scripts/guide.gd`, test `stuck`): after 110, 280 and 580 s of play without a step it says the fitting lesson again (Options, Comfort: hints off silences it). It also keeps the diary at the end of `speed.txt`: each step with its minute, long gaps, falls, and what was told where. Ask new players for that file.
- Friends' rides (`scripts/rivals.gd`, Journal, Runs): `rivals` writes, reads and races them, and feeds it broken and harmful files. Files lie in `user://rides/`; nothing goes over a network. In a film: `friend:Name`, then `run:0`.
- The player's own marks on the map and in the valley: `scripts/way.gd`, tested in `pad`.
- Young firs along the woods and low bushes on the meadow (`_young` in `flora.gd`), not solid, with their own dice so that no stone moves; `tools/film.sh x skipintro bush:20 warm:3 snap:a` (or `young:60`) goes to one. The ground casts shadows from 1600 m off (`ground_detail` in `world.gd`), or trees behind a mountain glow.
- Hearts (`scripts/hearts.gd`, one for each Burr; test `hearts`): mites take one, lamps, waystones and beaten mites give them back, none left means the last lamp; not counted in runs and on the last road; Options, Play turns them off. In a film: `bite:1`.
- Pictures of any moment: `tools/film.sh` (`ARGS=--quality=2` for the High preset).

## Release
The "Build" action (`.github/workflows/build.yml`) makes the installer, then installs, plays, saves and removes it on a real Windows machine. With release = yes it publishes. 0.x versions are marked as early copies.

- `scripts/bench.gd` is the speed test (Options, Picture, from the title): four views in four qualities, then what each thing costs by a giant and in the forest. Every quality runs with its own 3D resolution whatever Options says (up to 1.8.0 it did not: compare reports only where the % is the same); writes `speed_test.txt`. `tools/film.sh x title wait:1 bench:all snap:a` runs it here (slow), `bench:forest,.5,2` shows one view.
- The action "Try the update" tries only the update on Windows, with the installer of a finished Build run: minutes, with a log of each step.
- Burr's feet on slopes, steps and decks, standing and running, measured: `soles`.
- Pressing once instead of holding (Options, Play): `taps`.
- Running faster, kicking mites off, the look-out's stair and its handrail, getting out when wedged, and Burr's gestures: `boots`. (`tools/film.sh x skipintro near:marrow act:dizzy,.4 snap:a` shows one.)
- Every rust mite has room to walk and keeps away from the lamps: `mites`.
- The ground that can be walked on has no spikes: `python3 tools/smooth_ground.py` (run it twice after `gen_world.py`, then import; it prints how many are left). It leaves cliffs alone. Then `tools/break_cliffs.py <a copy of height.png>` once: the two river canyons get buttresses and ledges in place of straight grooves. Then `make_map.py`.
- Every lamp stands flat and clear of walls, roads and leg joints: `python3 tools/check_lamps.py`. The model builder (`lamps` in `tools/kit.py`) moves a badly placed one by itself, up to 4 m, and says so. `python3 tools/check_sink.py` lists painted floors with nothing solid under them.
- `scripts/trouble.gd`: after a crash or a freeze the next start writes `trouble.txt` (where it was, the computer, the end of the log, no names) and the title offers it once. Two starts in a row that never reach the title: the lightest picture. Test: `trouble`.
- `scripts/gauge.gd` writes `speed.txt` beside the save on the player's computer: pictures a second per place, long hitches. Ask the owner for it before tuning speed.

## Can't be judged on the build machine
Speed on a real graphics card, sound, music, how the controls feel, rumble. No person has played it with a controller yet, unless the owner has said so.

## Things learnt
- Second hunt (30 December 2026, one picture from the ground and one at each clamp of all five giants): found a pale strip along the paths, a flat sun and a too dark Widow, all mended. Then the village and every other lamp: trees stood in the round hut and rocks could lie on springboards, so nothing grows or lies where something was built (`_built` in `flora.gd`; a new thing in the valley goes in that list). The hearts are fine too. Third hunt (31 December), begun with every waystone: Marrow and Widow stepped on two stones and a swing post (`World.FEET`, `trodden`, and `tests/apart.gd` holds it: anything new in the valley goes in that test), and the canyon walls were pleated like a curtain. So the count of clean hunts is still none. Then all five awake, the runs and the night: small firs had no snow, hoops stood with one leg in the air (`_hoop` leans them), and shadows at night were wine red from the violet sky overhead (`set_mood`). Next: a fourth hunt from the start; `day:` in a film only works with Widow awake. Run at most three `film.sh` at once, and end what a stopped run leaves behind: each takes about 3 GB.
- In GDScript `if a: x; if b: y` and then `else:` on the next line belongs to the inner `if`. It emptied the menu, once.
- Fog in the air (High and Ultra only) lies over everything behind it, so it must stay thin on a clear day.
- `Game.testing` is also true for `--fetch` (the copy that finishes a download after closing), so what it must do needs `Updates.starts()`. A test can't see such a switch, because it is marked the same way: only the real Windows run did.
- After `day:` in a film add `warm:30`: the lake mirrors the old sky for some drawn frames, and looked white at night. `mist:1` gives the morning mist. `lamp:marrow,3` stands Burr at a lamp. After the machine restarts the first pictures take minutes.
- `tools/film.sh` turns the 3D picture off while waiting (`disable_3d`), because turning the whole render loop off stalls the software driver.
- Physics sees a moved body one step late; `MovingPart` keeps seen, now and carry.
- Magnet roads need collision layer 1|4.
