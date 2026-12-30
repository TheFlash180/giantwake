extends "res://tests/base.gd"
## The last road: a robot holds the wheel and steers along it, over whatever giants there are. It must never fall more than twice.
func run() -> void:
	for id in m.levels: m.finale.name = "Finale"; Game.S.awake.append(id)
	m.apply_gifts(); var f: Finale = m.finale; await f.begin(); await secs(.6); check(p.ride != null, "Burr stands on the road")
	var spot := {}      # the back of a giant close under the road
	for g: Giant in f.walkers: for k in range(-30, 31):
		var d0: float = float(g.get_meta("round")) + k * 1.5; var a0 := f.frame(d0, f.lead).origin; for x in [-9.0, -6.0, -3.0, 0.0, 3.0, 6.0, 9.0]: var o0 := a0 + f.frame(d0, f.lead).basis.x * float(x); var h := p._ray(o0 + Vector3.DOWN * .6, o0 + Vector3.DOWN * 11.5); if h and h.collider is MovingPart and h.collider.giant and h.normal.y > .85 and (spot.is_empty() or h.position.distance_to(a0) < spot.far): spot = {at = h.position, d = d0, on = h.collider, far = h.position.distance_to(a0)}
	check(spot.size() > 0, "a giant's back %.1f m under the road" % spot.get("far", 99.0)); f.pd = spot.d; p.put(spot.at + Vector3.UP, Vector3.FORWARD, spot.on); await secs(.8); var on_back: bool = p.ride != null and p.ride.giant != null; await secs(1.8); check(on_back and p.ride != null and p.ride.giant == null and Game.S.falls == 1, "from there Burr comes back to the road"); Game.S.falls = 0
	var total := f.rows * Finale.STEP; print("  holes ", f.holes, " out ", f.out_at); print("  road %.0f m, %d gates, highest %.0f m" % [total, f.gates.size(), Array(f.cy).max()]); var slow := 0.0; var steep := 0.0
	for i in range(1, f.rows): if not f._hole(i) and not f._hole(i - 1): steep = maxf(steep, absf(f.cy[i] - f.cy[i - 1]) / Finale.STEP)
	check(steep < .42, "never too steep: %.2f" % steep); var last := 0.0; var t0 := Time.get_ticks_usec(); var n := 0; var wide := 0.0
	for i in 60 * 220:
		if f.ending: break
		var a: Transform3D = f.frame(f.pd + 7.0, f.lead); var w := (a.origin + a.basis.y * .5 - p.global_position).normalized(); p.ctl.fake = {"roll": 1.0, "wish": w}; _gaps(f); await tick(); n += 1; var q := f.frame(f.pd, f.lead).affine_inverse() * p.global_position; wide = maxf(wide, absf(q.x))
		if Game.has("trace") and i % 6 == 0 and f.pd > float(Game.opt("trace")) and f.pd < float(Game.opt("trace")) + 130.0 and Game.S.falls < 1: print("  %.0f loc %.2v mag %s rope %s aim %s can %s dist %.0f v %.1f road y %.1f pitch %.2f" % [f.pd, q, p.mag, p.rope != null, p.aim != null, p.can_tether, (f.hooks[1].node.global_position - p.global_position).length(), p.vel.length(), f.frame(f.pd, f.lead).origin.y, -f.frame(f.pd, f.lead).basis.z.y])
		if i % 900 == 899: print("   %4.0f m  %4.1f m/s  falls %d" % [f.pd, p.vel.length(), Game.S.falls]); if f.pd - last < 20.0: slow += 1; last = f.pd
	print("  furthest from the middle %.1f m of %.1f" % [wide, Finale.HALF]); check(f.ending, "reaches the end in %.0f s with %d falls" % [f.t, Game.S.falls]); check(Game.S.falls <= 2, "the road holds"); check(slow == 0, "never stuck"); print("  %.2f ms for each step of the game" % ((Time.get_ticks_usec() - t0) / 1000.0 / n))
