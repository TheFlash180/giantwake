extends "res://tests/base.gd"
## The last road: a robot holds the wheel and steers along it, over whatever giants there are. It must never fall more than twice.
func run() -> void:
	for id in m.levels: m.finale.name = "Finale"; Game.S.awake.append(id)
	m.apply_gifts(); var f: Finale = m.finale; await f.begin(); await secs(.6); check(p.ride != null, "Burr stands on the road")
	var wl: Level = m.levels[f._id_of(f.walkers[0])]; var wq: Dictionary = wl.perches[0]; for q in wl.perches: if wl.world_at(q.g, q.t).origin.y > wl.world_at(wq.g, wq.t).origin.y: wq = q
	var wt := wl.world_at(wq.g, wq.t); f.pd = float(f.walkers[0].get_meta("round")); p.put(wt.origin + Vector3.UP, -wt.basis.z, wq.g.hull); await secs(.8); var on_back: bool = p.ride != null and p.ride.giant != null; await secs(1.8); check(on_back and p.ride != null and p.ride.giant == null and Game.S.falls == 1, "from a giant's back Burr comes back to the road"); Game.S.falls = 0
	var total := f.rows * Finale.STEP; print("  road %.0f m, %d gates, highest %.0f m" % [total, f.gates.size(), Array(f.cy).max()]); var slow := 0.0; var steep := 0.0
	for i in range(1, f.rows): steep = maxf(steep, absf(f.cy[i] - f.cy[i - 1]) / Finale.STEP)
	check(steep < .75, "never too steep: %.2f" % steep); var last := 0.0; var t0 := Time.get_ticks_usec(); var n := 0; var wide := 0.0
	for i in 60 * 220:
		if f.ending: break
		var a: Transform3D = f.frame(f.pd + 7.0, f.lead); var w := (a.origin + a.basis.y * .5 - p.global_position).normalized(); p.ctl.fake = {"roll": 1.0, "wish": w}; _gaps(f); await tick(); n += 1; var q := f.frame(f.pd, f.lead).affine_inverse() * p.global_position; wide = maxf(wide, absf(q.x))
		if Game.has("trace") and i % 6 == 0 and f.pd > f.out_at + 110.0: print("  %.0f loc %.2v mag %s" % [f.pd, q, p.mag])
		if i % 900 == 899: print("   %4.0f m  %4.1f m/s  falls %d" % [f.pd, p.vel.length(), Game.S.falls]); if f.pd - last < 20.0: slow += 1; last = f.pd
	print("  furthest from the middle %.1f m of %.1f" % [wide, Finale.HALF]); check(f.ending, "reaches the end in %.0f s with %d falls" % [f.t, Game.S.falls]); check(Game.S.falls <= 2, "the road holds"); check(slow == 0, "never stuck"); print("  %.2f ms for each step of the game" % ((Time.get_ticks_usec() - t0) / 1000.0 / n))
