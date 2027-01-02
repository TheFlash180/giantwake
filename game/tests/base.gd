extends Node
## Robots that play the game. Run: tools/test.sh climb
var p: Player
var m: Node
var fails := 0
func _ready() -> void:
	m = get_parent(); p = Game.player; await get_tree().physics_frame; if Game.opt("road", "") != "": Game.set_.road_speed = float(Game.opt("road", "1")); m.apply_play()      # --road=.6: a careful driver on the giants
	if Game.opt("test") in ["rails", "ways", "feet", "roam", "soles", "camera_room", "roads", "drive", "apart", "tilt"]: Game.set_.hearts = false      # these measure shapes: no mite may send them home halfway
	await run(); print("RESULT ", "FAIL %d" % fails if fails else "ok"); get_tree().quit(1 if fails else 0)
func run() -> void: pass
func check(ok: bool, what: String) -> void:
	print("  ", "ok   " if ok else "FAIL ", what)
	if not ok: fails += 1
func tick() -> void: await get_tree().physics_frame
func secs(t: float) -> void: for i in int(t * 60): await tick()

## drives to a place on the ground; how long it took, or -1
func to_point(at: Vector3, near: float, limit: float) -> float:
	var t := 0.0; var stuck := 0.0; var last := p.global_position; var side := 1.0; var dodge := 0.0; var best := 1e9
	while t < limit:
		var d := at - p.global_position; var fl := d.slide(Vector3.UP)
		if d.length() < near or (fl.length() < near * .8 and absf(d.y) < near * 2.0): return t
		var w := fl.normalized(); if dodge > 0.0: w = w.rotated(Vector3.UP, side * 1.1); dodge -= 1.0 / 60
		var slow := fl.length() < 12.0 or p.ride == null and Game.world.normal(p.global_position.x, p.global_position.z).y < .82
		p.ctl.fake = {"wish": w}; if not slow: p.ctl.fake["roll"] = 1.0
		if d.length() < best - .3: best = d.length(); stuck = 0.0
		else: stuck += 1.0 / 60
		if stuck > .8:
			p.ctl.fake["jump!"] = true; p.ctl.fake["jump"] = 1.0
			if stuck > 1.6: stuck = 0.0; dodge = 1.2; side = -side; best = d.length() + 20.0
			if p.charge > .98: p.ctl.fake["kick!"] = true
		await tick(); t += 1.0 / 60
	return -1.0

## hop at each gap, and swing over the wide one
func _gaps(f: Finale) -> void:
	for i in f.holes.size():
		var h: Array = f.holes[i]
		if f.pd > h[0] - 4.0 and f.pd < h[0] + 3.0 and p.ride and not Game.has("nohop"): p.ctl.fake["jump"] = 1.0; p.ctl.fake["jump!"] = true
		if h in f.swings and f.pd > h[0] - 1.0 and f.pd < h[1] and not p.grounded:      # hook after hook, never back to the one behind
			if f.hooks.any(func(q): return q.node == p.rope and f.pd < q.d - .5 or q.node == p.aim and q.d > f.pd + 2.0): p.ctl.fake["tether"] = 1.0
