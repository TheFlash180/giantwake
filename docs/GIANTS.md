# Building a giant: the contract between a model and the game

A giant is made by `tools/make_<name>.py` with the kit (`tools/kit.py`, `tools/legs.py`); `tools/make_marrow.py` is the finished example. It writes `game/assets/models/<name>.glb` (looks), `.json` (marks, numbers) and `.solid` (physics). Run with `PYTHONPATH=/opt/bpy python3 tools/make_<name>.py`. Godot axes: x right, y up, **-z forward**. Burr is a wheel 1.1 m across, runs 9.5 m/s, rolls 25 m/s on a road; jump 2.2 m high, double jump about 4 m high and 9 m far.

**Parts:** `hull`, `coxa`, `thigh`, `shin`, `foot`, `tongue` (all five leg parts from `legs.py`; every leg of a body uses the same ones). Extra parts that turn or swing: any name, listed in `extra.spin`, modelled round their own origin, placed at `p` (hull space).

**`extra`:** `thigh, shin, ankle, r, curl` (keep ankle 3.2, r 2.4, curl 5.0 and `sweep` 60: the climbing code is proven with them), `hips` (list of points; the shoulder deck must be flush with the coxa: top at hip.y + 2.4), optional `outs` (one [x,z] per leg: which way it reaches; default straight out sideways), `walk` {stand: hip height awake, rest: asleep, reach, rest_reach: how far out the feet stand awake/asleep, stride, swing .36, lift, speed m/s, splay, offs: one phase 0..1 per leg}, `paints` (8 hex colours: the hull's paint numbers 0-7), `spin` {part: {p:[x,y,z], axis:[..], rate: rad/s}} or swinging `{p, axis, amp: rad, freq: rad/s, off}`.
Legs bend outwards like a spider's: |reach| must keep hip-to-foot between ~55% and ~93% of thigh+shin both awake and asleep.

**Marks** (`hull.mark(name, point, forward, up)`), on the hull part (clamps, sparks and hooks may also sit on a turning part; perches, mites, jets, gate and heart may not):
- `clamp_a`, `clamp_b`, `clamp_c`: where three big rusted clamps sit (the game puts them there: about 2.4 m wide, 2 m tall, standing on `up`). Each at the end of its own short, different, fun route, needing about 1 minute. Leave 5 m of flat room (or road) round each to kick it.
- `gate` (the doorway to the heart, 5 m wide opening, the game adds the shutter) and `heart` (on a round cradle, 1.8 m up).
- `perch_*`: 6-10 safe flat spots, spread out, 0.0-0.2 above the floor, forward = the way to go next. A fall brings you back to the last one touched. One just inside each shoulder or pair of shoulders.
- `anchor_*`: tether hooks (pull you up to 34 m; you swing or zip): 5-10, always above something worth reaching. (Not Marrow.)
- `spark_*`: exactly 8 collectables, 0.6 m above a floor or road; half on the way, half cleverly hidden.
- `mite_*`: 3-6 starting points **on magnet roads** for small crawlers. `jet_*`: 0-4 steam jets, `up` = the way they blow (7 m long).
- `drip`: under the belly middle. `ears`: head middle, for the voice.

**Magnet roads** (`road(points, normals, width 4.4)`): the wheel sticks to them at any angle. Bends round convex edges need radius >= 2.0, concave >= 2.6; points every 6-8 degrees; twists gentle (under 12 degrees a metre). Roads must join within 0.3 m and with matching normals, and stand 0.2-0.6 above the surface below. Nothing solid may be nearer than 1.6 m above a road.

**Look:** big readable silhouette first, then plates, frames, pistons, bolts, pipes, chains, lamps; layers and paints vary; `glow` bits sparingly. No floating pieces: `python3 tools/check_pieces.py [names]` lists loose ones, lamps and clamps off the floor and railings in the way; `--hollow` lists faces seen from behind. Small loose pieces are pushed home by the build. Under 140k triangles per body.

**Railings:** `p.railing(points)` (or `rail`) makes the bars and a thin unseen wall 1.15 m high on its own layer (`Player.L_RAIL`) that only Burr feels; `p.guard(points)` is the wall alone, for ropes. Leave them open where a road, a lift, warm air or a turning gangway lands. `tools/test.sh rails` walks and rolls into all of them.

**Paths** must read at a glance: pale road = drive, planks (layer 5) = walk.

**More optional `extra`:** `lamps` (colour of the glowing parts), `moss` and `clean` (0..1), `roads` and `routes` (filled in by `tools/ornaments.py`: `lay()` names a road, `finish()` checks bends, twists, headroom and marks while building; paint numbers 8-15 mean bright metal in paint 0-7). `--fast` builds with rough shading while trying things.

**Check:** a model made with `ornaments.finish` turns its `routes` into `extra.ways` by itself; `tools/test.sh ways --giants=<id> --giant=<model>` drives them. `tools/test.sh roads --giants=<id> --giant=<model>` drives every named road both ways and follows the routes to the clamps; `tools/test.sh tips …` lists level places to sleep along its road. `tools/test.sh climb --giants=<id> --giant=<model> [--s=900]` (a robot climbs every leg from the ground, asleep and walking), and pictures: `tools/shots.sh sheet "name|x,y,z,tx,ty,tz|on=<model> rise=1 s=300 mood=fair" …` with `ARGS=--giants=<id>` (camera and target in hull space, hull origin = hip height). Look at `shots/sheet.jpg`. `s` = metres along its road.
