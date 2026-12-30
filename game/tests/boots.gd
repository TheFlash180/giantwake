extends "res://tests/base.gd"
## Running faster on foot, kicking mites off a giant, and the stair of the look-out in the village with its handrail.
func press(a: String) -> void: p.ctl.fake[a + "!"] = true; p.ctl.fake[a] = 1.0; await tick(); await tick(); p.ctl.fake.erase(a); p.ctl.fake.erase(a + "!"); await tick()
func run() -> void:
	var W := Life.VILLAGE; p.put(m.ground(W.x + 60, W.y + 10, .8), Vector3.FORWARD); await secs(.6)
	var top := func():
		await secs(1.2)
		return p.vel.slide(Vector3.UP).length()
	p.ctl.fake = {"wish": Vector3.RIGHT}; var slow: float = await top.call(); await press("sprint"); var fast: float = await top.call(); check(absf(slow - p.RUN) < 1.0 and fast > slow + 3.0, "walks %.1f m/s, one press and it runs %.1f" % [slow, fast])
	await press("sprint"); var again: float = await top.call(); check(again < slow + .6, "a second press and it walks again: %.1f" % again)
	await press("sprint"); p.ctl.fake.wish = Vector3.ZERO; await secs(.3); check(not p.sprint, "standing still ends it"); p.ctl.fake = {}
	# mites: from four sides, and none is left hanging about
	for id in ["marrow", "wether"]:
		var l: Level = m.levels[id]; if l.mites.is_empty(): continue
		var mi: Mite = l.mites[0]; var t := mi.g.hull.now * mi.start; p.put(t.origin + t.basis.y * .8 + t.basis.z * 3.0, -t.basis.z, mi.g.hull); await secs(.5); var n: int = Game.S.mites
		for i in 200:
			var d := mi.at() - p.global_position; p.ctl.fake = {"wish": d.slide(p.up).normalized()}
			if d.length() < 4.0 and p.charge > .98: p.ctl.fake["kick!"] = true
			await tick(); if not mi.alive: break
		check(not mi.alive and Game.S.mites == n + 1, "%s: a kick takes the mite off" % id); p.ctl.fake = {}; var o := mi.node.global_position; await secs(.35); var gone := mi.node.global_position.distance_to(o); check(gone > 3.0, "it flies: %.1f m in a third of a second" % gone)
		await secs(1.6); check(not mi.node.visible and mi.air <= 0.0, "and is gone after that"); var fa := t.origin + Vector3(75, 0, 0); p.put(m.ground(fa.x, fa.z, 1.0), Vector3.FORWARD); mi.back = .1; await secs(.6); check(mi.alive and mi.node.visible and not mi.node.top_level and mi.node.transform.origin.distance_to(mi.path[0].origin) < 40.0, "a new one is on the road later")
	# up the stair, leaning on the handrail all the way
	var at: Transform3D; for h in m.life.homes: if h[0] == "mill": at = h[1]
	var step := func(i: float, r: float):
		var a := deg_to_rad(90 + i * 21)
		return at * Vector3(cos(a) * r, .81 + i * .36, sin(a) * r)
	for how in ["walks up", "rolls against it", "leans out"]:
		p.put(step.call(0.0 if how == "walks up" else 3.0, 3.2) + Vector3.UP * .8, -at.basis.z); p.vel = Vector3.ZERO; await secs(.2); var i := 1.0 if how == "walks up" else 4.0; var t := 0.0; var off := 0.0
		while i < 29.5 and t < (30.0 if how != 'rolls against it' else 8.0):
			var to: Vector3 = step.call(i, 3.2); var d := (to - p.global_position).slide(Vector3.UP); var out := (p.global_position - at.origin).slide(Vector3.UP); off = maxf(off, out.length())
			var w := d.normalized() * .55; if how != "walks up": w = (d.normalized() + out.normalized() * .8).normalized()
			p.ctl.fake = {"wish": w}; if how == "rolls against it": p.ctl.fake["roll"] = .3
			await tick(); t += 1.0 / 60; if d.length() < (.7 if how == "walks up" else 1.6): i += 1.0
			if how == "rolls against it" and i > 12.0: break
			if p.global_position.y < step.call(maxf(i - 4.0, 0.0), 0.0).y - 1.0: break
		check(off < 4.2 and (i > 29.0 or how == "rolls against it"), "the stair: %s, step %d, at most %.2f m from the middle (rail 4.06)" % [how, i, off])
	var up_: Vector3 = at * Vector3(0, 11.35, 0); p.ctl.fake = {"wish": (up_ - p.global_position).slide(Vector3.UP).normalized() * .6}; await secs(1.0); check((p.global_position - up_).slide(Vector3.UP).length() < 2.0 and p.global_position.y > up_.y, "and onto the look-out"); p.ctl.fake = {}
	# shut in a box: it gets out by itself; leaning on a wall, or turning round and round in the open, changes nothing
	var b: Vector3 = m.ground(-260, 700, 1.0); p.ctl.fake = {}; p.put(b + Vector3(-16, 0, 0), Vector3.RIGHT); await secs(.3); p.ctl.fake = {"wish": Vector3.RIGHT}; await secs(1.2); p.ctl.fake = {}; await secs(.4)
	var o2 := p.global_position; var box := StaticBody3D.new(); box.collision_layer = 1; m.add_child(box); box.global_position = o2
	for k in 4: var cs := CollisionShape3D.new(); var bs := BoxShape3D.new(); bs.size = Vector3(3.0, 14, .6); cs.shape = bs; cs.basis = Basis(Vector3.UP, k * PI * .5); cs.position = cs.basis * Vector3(0, 0, .85); box.add_child(cs)
	p.ctl.fake = {"wish": Vector3.RIGHT}; await secs(6.0); check(p.global_position.distance_to(o2) < 1.5, "leaning on a wall for six seconds: it stays")
	var tt := 0.0
	while tt < 8.0 and p.global_position.distance_to(o2) < 1.9: p.ctl.fake = {"wish": Vector3.RIGHT.rotated(Vector3.UP, floorf(tt / .7) * 2.1)}; await tick(); tt += 1.0 / 60
	check(p.global_position.distance_to(o2) > 1.9 and tt < 6.0, "shut in on all sides: out after %.1f s, %.1f m away" % [tt, p.global_position.distance_to(o2)]); box.queue_free()
	var n2 := [0]; p.pulled_free.connect(func(): n2[0] += 1); tt = 0.0
	while tt < 8.0: p.ctl.fake = {"wish": Vector3.RIGHT.rotated(Vector3.UP, tt * 4.0)}; await tick(); tt += 1.0 / 60
	p.ctl.fake = {}; check(n2[0] == 0, "round and round in the open: left alone")
	# its gestures, each from what really brings it on
	var B: Burr = m.burr; var saw := func(what: String, t: float) -> bool:
		for i in int(t * 60): await tick(); if B.act == what: return true
		return false
	p.ctl.fake = {}; p.put(b, Vector3.RIGHT); await secs(.6); p.knock(Vector3(0, 6, 5)); check(await saw.call("dizzy", 3.0), "dizzy after a knock")
	p.ctl.fake = {"wish": Vector3.RIGHT}; await secs(.8); check(p.vel.length() > 8.5, "and still walks at once: %.1f m/s" % p.vel.length()); p.ctl.fake = {}; await secs(1.6)
	Game.changed.emit("clamp"); check(await saw.call("proud", 2.0), "proud of a clamp"); await secs(1.8)
	p.put(Vector3(0, 34, 0)); check(await saw.call("shake", 9.0), "shakes the lake off"); await secs(1.2)
	p.put(b, Vector3.RIGHT); await secs(.5); B.alone = 22.0; await secs(2.0); check(B.sit > .9, "sits down when left alone: %.2f" % B.sit); p.ctl.fake = {"wish": Vector3.RIGHT}; await secs(.4); p.ctl.fake = {}; check(B.sit < .1, "and is up at once: %.2f" % B.sit)
