extends "res://tests/base.gd"
## a robot goes through the rooms of the second world the way they are meant to be solved. tools/test.sh works --place=works
func go(at: Vector3, near := 1.0, limit := 12.0) -> bool:
	var t := 0.0
	while t < limit:
		var d := (at - p.global_position).slide(Vector3.UP)
		if d.length() < near and absf(at.y - p.global_position.y) < 2.5: p.ctl.fake = {}; return true
		p.ctl.fake = {"wish": d.normalized() * clampf(d.length() * .8, .35, 1.0)}; await tick(); t += 1.0 / 60
	p.ctl.fake = {}; print("    stuck at ", p.global_position.snappedf(.1), " on the way to ", at); return false
## into a hub, turn it to k, and out again
func turn(h: Hub, k: float, limit := 14.0) -> bool:
	await go(h.t * Vector3(0, .5, 3.0), .5); await secs(.4); p.ctl.fake = {"roll": .6, "wish": -h.t.basis.z * .6}; var t := 0.0
	while h.who == null and t < 3.0: await tick(); t += 1.0 / 60
	if h.who == null: print("    never got into the hub, at ", p.global_position); return false
	while absf(h.k - k) > .02 and t < limit: p.ctl.fake = {"roll": 1.0} if k > h.k else {"brake": 1.0}; await tick(); t += 1.0 / 60
	p.ctl.fake = {"jump!": true, "jump": 1.0}; await tick(); p.ctl.fake = {}; await secs(.7); var side := -signf(h.t.origin.x) * 2.3      # and round it
	if h.slip == 0.0: await go(h.t * Vector3(side, .5, 2.5), .5); await go(h.t * Vector3(side, .5, -.5), .5)
	return absf(h.k - k) < .1 + h.slip and h.who == null
func hook(c: Crate) -> bool:
	p.cam.yaw = atan2(-(c.now.origin - p.global_position).x, -(c.now.origin - p.global_position).z); p.cam.pitch = -.35; await secs(.2); p.ctl.fake = {"tether": 1.0}; await secs(.2); return p.rope == c.ring
func tow(c: Crate, to: Vector3, done: Callable, limit := 16.0) -> bool:
	var t := 0.0
	while t < limit and not done.call(): var d := (to - p.global_position).slide(Vector3.UP); p.ctl.fake = {"tether": 1.0, "wish": d.normalized() if d.length() > .4 else Vector3.ZERO}; await tick(); t += 1.0 / 60; if Game.has("trace") and int(t * 60) % 30 == 0: print("    tow %.1f " % t, p.global_position.snappedf(.1), c.now.origin.snappedf(.1), c.v.snappedf(.1), " rope ", p.rope != null, " flat %.1f strain %.2f" % [p.rope_flat, p.strain])
	p.ctl.fake = {}; await secs(.2); return done.call()
func climb_out(at: Vector3, y: float) -> bool:
	p.put(at + Vector3.RIGHT * 1.8, Vector3.BACK); await secs(.4); var t := 0.0
	while t < 7.0 and not (p.global_position.y > y and p.grounded and p.up.y > .9): p.ctl.fake = {"roll": 1.0, "wish": Vector3.BACK if p.up.y > .7 else Vector3.UP}; await tick(); t += 1.0 / 60
	p.ctl.fake = {}; await secs(.4); return p.global_position.y > y
func run() -> void:
	var w: Works = m; await secs(.5); check(p.grounded, "stands in the first hall")
	check(await turn(w.hubs[0], 1.0), "turns the first hub"); check(await go(Vector3(0, .5, -10)) and await go(Vector3(0, 9.5, -35), 1.2), "up the ramp %.1v" % p.global_position)
	check(await turn(w.hubs[1], 1.0, 4.0), "winds the gate up"); p.ctl.fake = {"wish": Vector3.FORWARD, "roll": 1.0}; var t := 0.0
	while p.global_position.z > -60.5 and t < 6.0:
		var to := Vector3(2.4, 9, -41) if p.global_position.z > -40.5 and p.global_position.x > 2.9 else Vector3(0, 9, -62)
		p.ctl.fake = {"roll": 1.0, "wish": (to - p.global_position).slide(Vector3.UP).normalized()}; await tick(); t += 1.0 / 60
	p.ctl.fake = {}; check(p.global_position.z < -59.5, "through it before it is down (%.1f s, %.2f left)" % [t, w.hubs[1].k]); await secs(1.0)
	var c := w.crates[0]; await go(Vector3(0, 9.5, -60.3), .3); var z0 := c.now.origin.z; p.ctl.fake = {"wish": Vector3.FORWARD}; t = 0.0
	while c.now.origin.z > -66.8 and t < 5.0: p.ctl.fake = {"wish": Vector3.FORWARD}; await tick(); t += 1.0 / 60
	p.ctl.fake = {"wish": Vector3.BACK}; await secs(.3); p.ctl.fake = {}; await secs(2.0); print("    crate from ", z0, " to ", c.now.origin); check(c.now.origin.y < 1.2, "the crate falls into the basin")
	check(await climb_out(Vector3(0, .6, -71), 9.4), "rolls out of the dry basin by the magnet wall %.1v" % p.global_position); await go(Vector3(-4, 9.5, -61.5), .6)
	check(await turn(w.hubs[2], 1.0), "the water rises"); await secs(3.5); check(absf(c.now.origin.y - 7.6) < .6, "and lifts the crate (%.1f)" % c.now.origin.y)
	await go(Vector3(3.6, 9.5, -65), .5); await go(Vector3(3.6, 9.5, c.now.origin.z - .5), .5); check(await hook(c), "the tether takes it"); check(await tow(c, Vector3(3.6, 9, -95.5), func(): return c.now.origin.z < -90.2), "tows it over the plate (%.1f)" % c.now.origin.z)
	await go(Vector3(-4, 9.5, -65) if p.global_position.x < 0 else Vector3(4, 9.5, -65), .6, 20.0); await go(Vector3(-4, 9.5, -61), .6); check(await turn(w.hubs[2], 0.0), "the water sinks"); await secs(4.0); print("    crate ", c.now.origin); check(w.solved.has("two"), "the crate lies on the plate and the door is open")
	await go(Vector3(-4, 9.5, -98), 1.0, 20.0); check(await go(Vector3(0, 9.5, -107), 1.0), "into the third hall")
	var d3 := w.crates[1]; check(await turn(w.hubs[3], 1.0), "water there too"); await secs(3.5); await go(Vector3(-3.6, 9.5, -109), .5); await go(Vector3(-3.6, 9.5, d3.now.origin.z - .5), .5); check(await hook(d3), "the tether takes the second crate")
	check(await tow(d3, Vector3(-3.6, 9, -131.3), func(): return d3.now.origin.z < -127.4), "tows it over the lift (%.1f)" % d3.now.origin.z); await go(Vector3(-3.6, 9.5, -108.5), .6, 20.0); await go(Vector3(3.6, 9.5, -106), .6); check(await turn(w.hubs[4], 1.0), "the lift goes up"); await secs(.5); check(d3.now.origin.y > 18.3, "with the crate on it (%.1f)" % d3.now.origin.y)
	await go(Vector3(5, 9.5, -105), .8); await go(Vector3(-5.5, 9.5, -106.0), .8); await go(Vector3(-3.7, 9.5, -111), .6); await go(Vector3(-5.5, 9.5, -116), .6); t = 0.0
	while t < 6.0 and not (p.global_position.y > 18.0 and p.global_position.z < -133.5): p.ctl.fake = {"roll": 1.0, "wish": Vector3.FORWARD if p.up.y > .7 else Vector3.UP}; await tick(); t += 1.0 / 60
	p.ctl.fake = {}; var up_ok := p.global_position.y > 18.0; await go(Vector3(-4, 18.5, -137), .6); await go(Vector3(0, 18.5, -141), .5); await secs(.4); var g3: Slab = w.gates["three"]; check(g3.goal == 1.0 and not w.solved.has("three"), "Burr on the plate lifts the door"); await go(Vector3(-4, 18.5, -137), .6); check(g3.goal == 0.0, "and it falls again when Burr leaves"); check(up_ok, "up the wall as a wheel %.1v" % p.global_position); await secs(.5); await go(Vector3(0, 18.5, -134.2), .6); check(await hook(d3), "hooks it from above"); check(await tow(d3, Vector3(0, 18, -147), func(): return w.solved.has("three")), "pulls it onto the plate %.1v" % d3.now.origin); await secs(1.5)
	m.menu.open("pause"); var said: Array = m.menu.find_children("*", "Button", true, false).map(func(b): return b.text); check(not "Map" in said and "Leave to title" in said, "the pause menu offers what there is here"); m.menu.close(); get_tree().paused = false
	Game.testing = false; Game.dirty = true; Game.save_game(); var wrote := FileAccess.file_exists(Game.path(Game.set_.slot)); Game.testing = true; check(not wrote, "nothing here writes the valley's journey")
	check(await go(Vector3(3, 18.5, -144), .8) and await go(Vector3(0, 18.5, -156), 1.0), "out at the end"); check(p.hearts.n == 3, "unhurt")
