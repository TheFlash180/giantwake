# Where the work stands
Read DESIGN.md first, then this. Set up a fresh machine with `tools/setup.sh`.

## Works, with a robot test for each
- The valley, weather, day and night, lake that fills; Burr (legs, wheel, magnet roads, kick, tether, glide, steps over kerbs).
- Marrow, Thresher, Heron, Wether from the first lamp to the waking: `tools/test.sh level --giants=heron --id=heron --bare`
- The Round (last road over all of them) and the ending: `tools/test.sh round --bare`
- Every leg can be climbed: `tools/test.sh climb --giants=marrow --bare --s=900`; the ways drawn in each model: `ways`.
- Title, pause, options (with key changing), journal, map with travel, paint, credits, photo mode, runs against the clock, waystones, sparks.

## In hand
- Widow's model (branch wip-legsB), last work on Thresher and Heron (wip-tall), music (wip-sound). Merge these when done.

## Still to do
- Look at every screen and giant in pictures (`tools/film.sh`, `tools/shots.sh`) and mend what looks wrong.
- Menus with a controller only: a test. Every giant in all weathers. Trees cleared from the giants' paths.
- Speed: far giants simpler, load time, memory. There is no graphics card on the build machine, so say so honestly.
- Windows export, installer, icon, GitHub release. ASSETS.md, README.
- Critics: play feel, looks, words, bugs.

## Things learnt
- `tools/film.sh` turns the 3D picture off while waiting (`disable_3d`), because turning the whole render loop off stalls the software driver.
- Physics sees a moved body one step late; `MovingPart` keeps seen, now and carry.
- Magnet roads need collision layer 1|4.
