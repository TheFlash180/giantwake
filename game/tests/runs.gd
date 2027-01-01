extends "res://tests/base.gd"
## A robot drives the runs against the clock (--from= --to=), then rolls and climbs to the valley's waystones and sparks.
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
	if Game.has("starts"):      # from the map to every ride: on its feet before the arch, and the ride can begin
		for i in m.runs.list.size():
			Game.S.times["run%d" % i] = 99.0; await m.travel({"run": i}); await secs(1.5); var r: Dictionary = m.runs.list[i]; var d: float = p.global_position.distance_to(r.pts[0]); var high: float = p.global_position.y - Game.world.height(p.global_position.x, p.global_position.z)
			check(p.grounded and not p.frozen and d < 5.0 and absf(high) < 1.5, "%s: %.1f m from its arch, %.2f m up" % [r.name, d, high])
		return
	for i in range(int(Game.opt("from", "0")), mini(int(Game.opt("to", "10")), 10)):
		var r: Dictionary = m.runs.list[i]
		if m.runs.WAS.has(i):      # a gold from the old route stays gold, and gives way to a ride of the new one that is as good
			Game.S.times["run%d" % i] = m.runs.WAS[i]; Game.S.ghosts["run%d" % i] = [r.pts[0].x + 90.0, 0.0, r.pts[0].z, 0.0, 0.0, 0.0, 0.0, 0.0]; check(m.runs.held(i) == 3 and m.runs.medal(i, m.runs.WAS[i]) < 3, "%s: the gold from the old route stays" % r.name)
		m.runs.begin(i); await secs(3.3); var lost := false; var t0: float = m.runs.t
		while m.runs.on >= 0 and not lost: await tick(); lost = (await to_point(r.pts[mini(m.runs.next, r.pts.size() - 1)] + r.dirs[mini(m.runs.next, r.pts.size() - 1)] * 1.5 + Vector3.UP, 2.0, 25.0)) < 0.0
		var tm: float = Game.S.times.get("run%d" % i, 0.0); var pr: Array = m.runs.par(i); check(not lost and tm > 0.0, "%s: %.0f m in %.1f s (gold %.1f, silver %.1f, bronze %.1f)%s" % [r.name, r.len, tm, pr[0], pr[1], pr[2], "" if not lost else "  stuck before hoop %d" % m.runs.next]); m.runs.stop(false)
