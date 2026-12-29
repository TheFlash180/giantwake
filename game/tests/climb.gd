extends "res://tests/base.gd"
## Drive from the ground up each leg of a giant to its back.
func run() -> void:
	var g: Giant = m.giants[Game.opt("giant", "marrow")]
	for walking in [false, true]:
		g.rise = 1.0 if walking else 0.0; g.speed = g.top_speed if walking else 0.0; for h: Giant in m.giants.values(): if h == g or h.leader == g or (g.leader and (h == g.leader or h.leader == g.leader)): h.rise = g.rise; h.speed = g.speed
		for h: Giant in m.giants.values(): if h == g or h.leader == g or (g.leader and (h == g.leader or h.leader == g.leader)): h.place(float(Game.opt("s", "260")) - h.lag)
		await secs(1.0 if not walking else 6.0)
		for i in (range(g.legs.size()) if not Game.has("leg") else [int(Game.opt("leg"))]):
			var r := await climb(g, i); check(r[0], "%s leg %d (tip %.2f): %s, %.1f s, lost the road %d times" % ["walking" if walking else "asleep", i, g.legs[i].tip, "on the back" if r[0] else "stuck at " + r[2], r[1], r[3]])

func climb(g: Giant, i: int) -> Array:
	var l := g.legs[i]; var out := -(l.parts[0][0] as MovingPart).now.basis.z
	# wait for a foot that has just come down
	for w in 600:
		if not l.up and (g.speed == 0.0 or fposmod(g.cycle + l.off, 1.0) < g.swing + .08): break
		await tick()
	out = -(l.parts[0][0] as MovingPart).now.basis.z; out.y = 0; out = out.normalized()
	var a := l.at + out * 26.0; a.y = Game.world.height(a.x, a.z) + 1.0; p.put(a, -out)
	var tip := l.tip; p.ctl.fake = {"roll": 1.0}; var t := 0.0; var lost := 0; var was := false; var missed := false; var best := "the ground"
	while t < 24.0:
		var w := Vector3.ZERO; var on := p.ride
		if p.mag: p.ctl.fake.roll = 1.0; missed = false
		if on == null or not p.mag:
			var to: Vector3 = (l.parts[4][0] as MovingPart).now.origin - p.global_position
			# line up with the mouth of the ramp, which moves with the leg; past it, go back on foot
			var tg := (l.parts[4][0] as MovingPart).now; var tq := tg.affine_inverse() * p.global_position
			if (tq.z > 3.0 or absf(tq.x) > 3.0 and tq.z > -5.0) and p.global_position.y < Game.world.height(p.global_position.x, p.global_position.z) + 1.6: missed = true
			elif tq.z < -9.0: missed = false
			to = tg * (Vector3(6.0 * signf(tq.x) if tq.z > -5.0 and absf(tq.x) < 5.0 else 0.0, -5.0, -14.0) if missed else Vector3(0, -5.0, tq.z + clampf(-tq.z * .5, 3.0, 9.0))) - p.global_position
			p.ctl.fake.roll = 0.0 if missed else 1.0
			if p.global_position.y > l.at.y + 14.0: to = g.hull.now * Vector3(0, 13, l.hip.z) - p.global_position
			to.y = 0; w = to.normalized()
		else:
			var q := on.now.affine_inverse() * p.global_position
			if String(on.name).begins_with("hull"):
				w = on.now.basis * Vector3(-l.side, 0, (l.hip.z - q.z) * .3)
				if absf(q.x) < 9.5 and p.up.y < .8: w = on.now.basis * Vector3(0, 1, (l.hip.z - q.z) * .3)
				if absf(q.x) < 5.0 and q.y > 12.5: p.ctl.fake = {}; await secs(.5); return [p.ride != null, t, "", lost]
				best = "the hull " + str(q.round())
			elif String(on.name).begins_with("coxa") and (g.id != "marrow" or absf(l.hip.z) < 1.0) and q.z > 3.0: p.ctl.fake = {}; return [true, t, "", lost]
			else: w = on.now.basis * Vector3(-q.x * .35, 0, 1); best = String(on.name) + " " + str(q.round())
		p.ctl.fake.wish = w.normalized()
		if was and not p.mag: lost += 1
		was = p.mag
		if Game.has("trace") and int(t * 60) % 12 == 0: print("   %.1f p=%s dy=%.1f %s mag=%s v=%.1f up=%s gnd=%s" % [t, (p.global_position - l.at).snapped(Vector3.ONE * .1), p.global_position.y - Game.world.height(p.global_position.x, p.global_position.z), best, p.mag, p.vel.length(), p.up.snapped(Vector3.ONE * .1), p.grounded])
		await tick(); t += 1.0 / 60.0
	return [false, t, best, lost]
