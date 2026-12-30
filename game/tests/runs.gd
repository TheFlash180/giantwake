extends "res://tests/base.gd"
## A robot drives the runs against the clock (--from= --to=), then rolls and climbs to the valley's waystones and sparks.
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
func run() -> void:
	m.weather.set_process(false); p.can_glide = true
	if Game.has("sparks"):
		var bad := 0; var a := int(Game.opt("from", "0")); var b := mini(int(Game.opt("to", "99")), Yard.FIRST_SPARK)      # the last ten belong to tests/yard.gd
		for i in range(a, b):
			var s: Vector3 = m.valley.spots[i]; var ok := false
			for k in 8:      # from near, too: an island is small
				var q := Vector2(s.x, s.z) + Vector2(55 if k < 4 else 22, 0).rotated(k * PI * .5 + .6); var h := Game.world.height(q.x, q.y)
				if h < 32.0: continue
				p.put(m.ground(q.x, q.y, .8), s - m.ground(q.x, q.y)); if (await to_point(s + Vector3.UP * 1.2, 1.7 if i % 3 else 3.4, 16.0)) >= 0.0: ok = true; break
			if not ok: bad += 1; print("  spark %d at %s: not reached" % [i, s])
		check(bad == 0, "sparks %d to %d can be reached" % [a, b]); return
	if Game.has("stones"):
		for i in m.valley.stones.size():
			var s: Dictionary = m.valley.stones[i]; var ok := false
			for k in 4:
				var q: Vector3 = s.at + (s.f as Vector3).rotated(Vector3.UP, k * PI * .5) * 26.0; p.put(m.ground(q.x, q.z, .8), -s.f)
				if (await to_point(s.at + s.f * 2.5 + Vector3.UP * .6, 2.6, 12.0)) >= 0.0: ok = true; break
			check(ok, "waystone %d %s" % [i + 1, s.at])
		return
	for i in range(int(Game.opt("from", "0")), mini(int(Game.opt("to", "10")), 10)):
		var r: Dictionary = m.runs.list[i]; m.runs.begin(i); await secs(3.3); var lost := false; var t0: float = m.runs.t
		while m.runs.on >= 0 and not lost: await tick(); lost = (await to_point(r.pts[mini(m.runs.next, r.pts.size() - 1)] + r.dirs[mini(m.runs.next, r.pts.size() - 1)] * 1.5 + Vector3.UP, 2.0, 25.0)) < 0.0
		var tm: float = Game.S.times.get("run%d" % i, 0.0); var pr: Array = m.runs.par(i); check(not lost and tm > 0.0, "%s: %.0f m in %.1f s (gold %.1f, silver %.1f, bronze %.1f)%s" % [r.name, r.len, tm, pr[0], pr[1], pr[2], "" if not lost else "  stuck before hoop %d" % m.runs.next]); m.runs.stop(false)
