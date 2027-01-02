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
	p.cam.yaw = atan2(-(c.now.origin - p.global_position).x, -(c.now.origin - p.global_position).z); p.cam.pitch = -.35; await secs(.2); for i in 20: var d := c.ring.global_position - p.cam.eye(); p.cam.yaw = atan2(-d.x, -d.z); p.cam.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -.6, .3); await tick()
	p.ctl.fake = {"tether": 1.0}; await secs(.2); return p.rope == c.ring
func tow(c: Crate, to: Vector3, done: Callable, limit := 16.0) -> bool:
	var t := 0.0
	while t < limit and not done.call(): var d := (to - p.global_position).slide(Vector3.UP); p.ctl.fake = {"tether": 1.0, "wish": d.normalized() if d.length() > .4 else Vector3.ZERO}; await tick(); t += 1.0 / 60; if Game.has("trace") and int(t * 60) % 30 == 0: print("    tow %.1f " % t, p.global_position.snappedf(.1), c.now.origin.snappedf(.1), c.v.snappedf(.1), " rope ", p.rope != null, " flat %.1f strain %.2f" % [p.rope_flat, p.strain])
	p.ctl.fake = {}; await secs(.2); return done.call()
func climb_out(at: Vector3, y: float) -> bool:
	p.put(at + Vector3.RIGHT * 1.8, Vector3.BACK); await secs(.4); var t := 0.0
	while t < 7.0 and not (p.global_position.y > y and p.grounded and p.up.y > .9): p.ctl.fake = {"roll": 1.0, "wish": Vector3.BACK if p.up.y > .7 else Vector3.UP}; await tick(); t += 1.0 / 60
	p.ctl.fake = {}; await secs(.4); return p.global_position.y > y
func run() -> void:
	if Game.opt("only") == "ride": m.room = 5; await ride(m); return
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
	check(await go(Vector3(3, 18.5, -144), .8) and await go(Vector3(0, 18.5, -156), 1.0), "out at the end"); await harder(w); check(p.hearts.n == 3, "unhurt")
## pushes a crate along a line until it is there
func push(c: Crate, dir: Vector3, done: Callable, limit := 9.0) -> bool:
	var at := c.now.origin - dir * (c.size * .5 + 1.3); await go(at, .35); var t := 0.0
	while t < limit and not done.call(): var off := (c.now.origin - p.global_position).slide(dir).slide(Vector3.UP); p.ctl.fake = {"wish": (dir + off * 1.2).limit_length(1.0)}; await tick(); t += 1.0 / 60
	p.ctl.fake = {"wish": -dir}; await secs(.25); p.ctl.fake = {}; await secs(.4); return done.call()
## along a road as a wheel, until it is done; kicks when told to
func along(tr: Track, done: Callable, kick := Callable(), limit := 30.0) -> bool:
	var t := 0.0; var gone := 0.0
	while t < limit and not done.call():
		var o := p.global_position; var best := 1e9; var i := 0
		for j in tr.frames.size(): var d := (tr.now * tr.frames[j].origin).distance_squared_to(o); if d < best: best = d; i = j
		if best > 150.0: gone += 1.0 / 60; if gone > .7: print("    off the road at ", o.snappedf(.1)); break
		var f := tr.now * tr.frames[mini(i + 5, tr.frames.size() - 1)]; if i >= tr.frames.size() - 5: f.origin += -f.basis.z * 6.0
		p.ctl.fake = {"roll": 1.0, "wish": (f.origin + f.basis.y * .5 - o).normalized()}; if kick.is_valid() and kick.call(): p.ctl.fake["kick!"] = true
		await tick(); t += 1.0 / 60
	p.ctl.fake = {}; return done.call()
func ride(w: Works) -> void:
	p.put(Vector3(0, 26.8, -230), Vector3.FORWARD); await secs(.5); check(w.room == 5, "the sixth room counts"); p.ctl.fake = {"roll": 1.0, "wish": Vector3(.5, 0, -1).normalized()}; await secs(.7)
	var on_bridge := func() -> bool: return p.ride == w.bridge
	check(await along(w.ring, on_bridge), "round the ring %.1v" % p.global_position); check(await along(w.bridge, func(): return p.ride == w.ring), "over the orange piece"); check(await along(w.ring, func(): return p.global_position.z > -242.0), "and back to where it began")
	check(await along(w.ring, func(): return w.bridge.goal > .5, func(): return p.global_position.distance_to(w.points[0].global_position) < 4.6), "a kick in passing throws the points")
	check(await along(w.ring, on_bridge), "on the way to the raised piece"); check(await along(w.bridge, func(): return p.ride == w.climb), "up over it %.1v" % p.global_position); check(await along(w.climb, func(): return p.global_position.y > 49.5 and p.global_position.x < -4.0), "and up the long turn to the top %.1v" % p.global_position)
	p.ctl.fake = {"brake": 1.0}; await secs(1.5); check(await go(Vector3(-14, 50.5, -268), 1.2), "out at the top"); await secs(.5)
	p.put(w.lamps[6][0].origin + Vector3.UP, Vector3.FORWARD); await secs(1.0)
func harder(w: Works) -> void:
	# the cheat of the first version: off the plate and through the door
	var g: Slab = w.gates["three"]; w.solved.erase("three"); var cr := w.crates[1]; cr.put_back(); await secs(.5); var best := 1e9
	for side in [0.0, 1.2]:
		p.put(Vector3(side, 18.7, -142.4), Vector3.FORWARD); await secs(3.0); check(g.k > .95, "open while Burr stands there"); var t := 0.0
		while t < 1.5: p.ctl.fake = {"roll": 1.0, "wish": Vector3.FORWARD, "sprint": 1.0}; await tick(); t += 1.0 / 60; best = minf(best, p.global_position.z)
		p.ctl.fake = {}
	check(best > -149.0, "nobody dashes through it any more (%.1f)" % best); w.solve("three"); p.put(Vector3(0, 18.7, -153), Vector3.FORWARD); await secs(1.0)
	# four
	var h: Hub = w.hubs[5]; var c: Crate = w.crates[2]; var a: Slab = w.gates["four"]; var b: Slab = w.gates["four_b"]; check(b.k > .9 and a.k < .1, "the far gate stands open, the near one is shut")
	var both := 0.0
	for i in 11: h.k = i / 10.0; await secs(1.2); both = maxf(both, minf(a.k, b.k))
	check(both < .1, "never both (%.2f)" % both); h.k = 0.0; await secs(1.5)
	check(await push(c, Vector3.RIGHT, func(): return c.now.origin.x > -.3), "the crate before the gate %.1v" % c.now.origin); check(await turn(h, 1.0), "the near gate opens"); await secs(1.0); await go(Vector3(-3, 18.5, -156), .6); await go(Vector3(-.2, 18.5, -158), .5)
	check(await push(c, Vector3.FORWARD, func(): return c.now.origin.z < -169.9), "the crate under it %.1v" % c.now.origin); await go(Vector3(0, 18.5, -160), .8); check(await turn(h, 0.0), "turned back"); await secs(1.5); check(b.k > .9 and a.k > .4, "jammed: %.2f and %.2f" % [a.k, b.k])
	var x := 1.75 if c.now.origin.x < 0.0 else -1.75; await go(Vector3(x, 18.5, -164), .3); check(await go(Vector3(x, 18.5, -174), .6), "past the crate"); check(await go(Vector3(0, 18.5, -178), .6) and await go(Vector3(0, 18.5, -185), .8), "and through the second %.1v" % p.global_position)
	# stuck here for long: Burr looks at what matters, then it is said
	check(w.room == 4 and not w.told and w.stuck < 60.0, "a new room, a new count (%d, %.0f s)" % [w.room, w.stuck]); w.stuck = 131.0; await secs(2.0); check(w.burr.look_at_p.distance_to((w.gates["five"] as Slab).now.origin) < .5, "after two minutes Burr looks at what matters"); await secs(4.0); check(w.burr.look_at_p == Vector3.INF, "and away again"); w.stuck = 239.5; await secs(1.0); check(w.told and w.goal_text() == Works.ROOMS[4][1], "after four it is said"); w.stuck = 0.0
	# five
	var sc: Balance = w.find_children("*", "Balance", true, false)[0]; var c1: Crate = w.crates[3]; var c2: Crate = w.crates[4]
	p.put(Vector3(-2.5, 18.9, -200), Vector3.FORWARD); await secs(3.0); check(sc.u > .9 and p.global_position.y < 12.0, "Burr alone goes down with the left floor"); check(await climb_out(Vector3(-4.0, 10.9, -199.3), 18.3), "and rolls out of the shaft"); await secs(1.5); check(sc.u < .05, "level again")
	await go(Vector3(0, 18.5, -187), .8); check(await push(c1, Vector3.FORWARD, func(): return c1.now.origin.z < -202.0), "the first crate in line %.1v" % c1.now.origin)
	await go(Vector3(0, 18.5, -189), .8); await go(Vector3(6.6, 18.5, -190), .5); check(await push(c2, Vector3.LEFT, func(): return c2.now.origin.x < -6.0), "the second across %.1v" % c2.now.origin); await go(Vector3(-4, 18.5, -189.5), .5); await go(Vector3(-6.2, 18.5, -189.4), .3); check(await push(c2, Vector3.FORWARD, func(): return c2.now.origin.z < -199.0), "and in line %.1v" % c2.now.origin)
	await go(Vector3(0, 18.5, -195), .6); await go(Vector3(2.2, 18.6, -201.5), .4)
	check(await hook(c1), "takes the first"); check(await tow(c1, Vector3(2.2, 18, -201.5), func(): return c1.now.origin.x > -3.4), "onto the left floor %.1v" % c1.now.origin); await secs(1.0); check(sc.u < .05, "one is not enough")
	await go(Vector3(2.2, 18.6, -199.5), .3); check(await hook(c2), "takes the second %s" % [w.crates.find_custom(func(q): return p.aim == q.ring or p.rope == q.ring)]); await tow(c2, Vector3(2.2, 18, -199.5), func(): return c2.now.origin.x > -4.0 or sc.u > .05); await secs(3.5); check(sc.u > .95 and p.global_position.y > 25.0, "up it goes with Burr (%.2f, %.1v)" % [sc.u, p.global_position]); check(await go(Vector3(0, 26.5, -216), 1.0), "out on top"); await secs(1.5)
	await ride(w)
	# what is remembered: everything stands as it stood
	var s: Dictionary = JSON.parse_string(JSON.stringify(w.state())); for q in w.crates: q.put_back()
	for q in w.hubs: q.k = 0.0 if q.k > .5 else 1.0
	w.solved.clear(); p.put(Vector3(0, 1, 2)); await secs(1.5); w.restore(s); await secs(2.0); var n: Dictionary = JSON.parse_string(JSON.stringify(w.state())); var off := 0.0
	for i in w.crates.size(): for e in 3: off = maxf(off, absf(n.crates[i][e] - s.crates[i][e]))
	for i in w.hubs.size(): off = maxf(off, absf(n.hubs[i] - s.hubs[i]))
	print("    ", s, "\n    ", n); check(n.solved == s.solved and p.global_position.distance_to(w.lamps[w.at_lamp][0].origin) < 2.5, "back at the last lamp, what was solved is solved"); check(off < .1, "and every crate and hub where it was (%.2f)" % off)
