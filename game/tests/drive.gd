extends "res://tests/base.gd"
## A controller at the wheel: the trigger sets the speed, the stick only steers, the other trigger brakes; and the sail.
func go(gas: float, x := 0.0, lt := 0.0) -> void: p.ctl.fake = {"roll": gas, "move": Vector2(x, 0), "brake": lt}
func flat() -> Array:      # the most level straight in the valley
	var best := []; var bs := 1e9
	for i in range(-1400, 1400, 100): for j in range(-1400, 1400, 100): for a in 4:
		var d := Vector2.from_angle(a * PI / 4.0); var lo := 1e9; var hi := -1e9; var wet := false
		for k in range(0, 260, 13): var h: float = Game.world.height(i + d.x * k, j + d.y * k); lo = minf(lo, h); hi = maxf(hi, h); wet = wet or Game.world.depth(Vector3(i + d.x * k, h, j + d.y * k)) > -1.0
		if not wet and hi - lo < bs: bs = hi - lo; best = [Vector3(i, 0, j), Vector3(d.x, 0, d.y)]
	print("  level to ", snappedf(bs, .1), " m"); return best
func speed() -> float: return p.vel.length()
func start(gas: float, t: float) -> void: go(0.0); p.put(m.ground(at.x, at.z, 1.0), dir); p.vel = Vector3.ZERO; await secs(.5); go(gas); await secs(t)
var at: Vector3
var scares := 0
var dir: Vector3
func run() -> void:
	p.ctl.pad = true; var f := flat(); at = f[0]; dir = f[1]
	var got := []
	for g in [.3, .5, .75, 1.0]: await start(g, 5.0); got.append(snappedf(speed(), .1))
	check(got[0] < got[1] - 3 and got[1] < got[2] - 3 and got[2] < got[3] - 2 and got[3] > 21.0, "the further the trigger, the faster: %s m/s" % str(got))
	await start(1.0, 4.0); var v0 := speed(); go(1.0, 0.0, 0.0); go(0.0, 0.0, 1.0); var t := 0.0
	while speed() > .5 and t < 4.0: await tick(); t += 1.0 / 60
	check(t < 1.1 and p.wheel, "the brake: from %.0f m/s to a stop in %.2f s, still a wheel" % [v0, t])
	await secs(1.0); check(p.wheel and speed() < .3, "and it stays put while it is held")
	await start(1.0, 4.0); v0 = speed(); go(1.0, 0.0, 1.0); await secs(1.2); check(speed() < 6.0, "the brake beats the throttle: %.1f m/s" % speed())
	var fe: Feel = m.feel; await start(1.0, 3.0); var h1 := p.ctl.hums; await secs(.5); check(fe.now.y > .03 and fe.now.y < .3 and fe.edge == 0.0 and p.ctl.hums > h1, "earth is felt under the wheel, lightly: %s" % str(fe.now.snappedf(.01)))
	p.ctl.rumble(1, 1, .3); h1 = p.ctl.hums; for i in 9: await tick()
	check(p.ctl.hums == h1, "a knock is not talked over"); go(0.0, 0.0, 1.0); await secs(1.5); check(fe.now == Vector2.ZERO, "standing still: nothing")
	for q in [[.25, 2.0, 14.0], [1.0, 45.0, 100.0]]:
		await start(1.0, 3.5); var h0 := p.vel.normalized(); go(1.0, q[0]); await secs(1.0); var a := absf(rad_to_deg(h0.slide(Vector3.UP).signed_angle_to(p.vel.slide(Vector3.UP), Vector3.UP)))
		check(a > q[1] and a < q[2], "stick at %.2f for a second at %.0f m/s: turned %.0f degrees" % [q[0], speed(), a])
	await start(1.0, 3.0); go(0.0); await secs(.6); check(p.wheel, "off the trigger at speed: it rolls on, %.0f m/s" % speed()); await secs(9.0); check(not p.wheel, "and stands up once it is slow")
	go(0.0, 1.0); p.put(m.ground(at.x, at.z, 1.0), dir); go(.2, 1.0); await secs(.2); var y0 := p.face; await secs(.7); check(rad_to_deg(y0.angle_to(p.face)) > 60.0, "turns on the spot when slow: %.0f degrees" % rad_to_deg(y0.angle_to(p.face)))
	# landings: the same fall, on the flat, and along a slope
	var got2 := [0.0]; var cb := func(v: float): got2[0] = maxf(got2[0], v)
	m.cam.dip = 0.0; p.landed.connect(cb); go(0.0); p.put(m.ground(at.x, at.z, 9.0), dir); go(.5); var low := 0.0; var give := 0.0
	for i in 150: await tick(); low = minf(low, m.cam.dip); give = minf(give, m.burr.squash)
	check(got2[0] > 12.0 and low < -.05 and give < -.05, "down on the flat: a blow of %.0f m/s, the view dips %.2f m, the tyre gives %.2f" % [got2[0], -low, -give]); await secs(1.0); check(absf(m.cam.dip) < .01, "and the view is back")
	p.ground_n = Vector3(0, 1, 1).normalized(); check(p._blow(Vector3(0, -20, 20), 20.0) < .1 and p._blow(Vector3(0, -20, 0), 20.0) < 15.0 and p._blow(Vector3(0, -5, -30), 5.0) <= 9.0, "along a slope it is a touch, against one no more than a knock"); p.landed.disconnect(cb)
	# up a leg by hand: a driver who only has the stick and the triggers
	var g: Giant = m.giants.marrow; var l := g.legs[0]; Game.S.met.append("marrow"); var out: Vector3 = -(l.parts[0][0] as MovingPart).now.basis.z; out.y = 0; out = out.normalized(); var b := l.at + out * 26.0; p.put(m.ground(b.x, b.z, 1.0), -out); var up_ := 0.0; t = 0.0; var held := false; var wob := 0.0
	while t < 12.0 and up_ < 18.0:
		var w := (l.parts[4][0] as MovingPart).now.origin - p.global_position
		if p.mag and p.ride: var q := p.ride.now.affine_inverse() * p.global_position; w = p.ride.now.basis * Vector3(-q.x * .35, 0, 1); wob = maxf(wob, absf(q.x)) if p.global_position.y > l.at.y + 6.0 else 0.0
		w = (w - p.up * w.dot(p.up)).normalized(); go(.75, clampf(-p.face.signed_angle_to(w, p.up) * 1.6, -1, 1)); await tick(); t += 1.0 / 60; up_ = maxf(up_, p.global_position.y - l.at.y); if fe.edge > 0.0 and p.mag and up_ > 5.0: scares += 1
		if up_ > 9.0 and not held and p.up.y < .6:
			held = true; go(0.0, 0.0, 1.0); await secs(1.0); var y1 := p.global_position.y; await secs(1.0); check(p.mag and absf(p.global_position.y - y1) < .3, "the brake holds it on the wall (slipped %.2f m)" % absf(p.global_position.y - y1))
	var calm := scares; check(up_ >= 18.0 and held, "up the leg at three quarters: %.0f m in %.1f s, at most %.1f m off the middle" % [up_, t, wob])
	var hue := Vector2.ZERO; var warn := 0.0; t = 0.0
	go(0.0); p.put(m.ground(b.x, b.z, 1.0), -out); var off := false
	while t < 12.0 and not (off and not p.mag):
		var w := (l.parts[4][0] as MovingPart).now.origin - p.global_position
		if p.mag and p.ride: var q := p.ride.now.affine_inverse() * p.global_position; w = p.ride.now.basis * Vector3(-q.x * .35, 0, 1)
		off = off or p.mag and p.global_position.y > l.at.y + 6.0; w = (w - p.up * w.dot(p.up)).normalized(); go(.75, .35 if off else clampf(-p.face.signed_angle_to(w, p.up) * 1.6, -1, 1)); await tick(); t += 1.0 / 60
		if off and p.mag: if fe.edge > 0.0: warn += 1.0 / 60
		if off and p.mag and fe.edge == 0.0 and hue == Vector2.ZERO: hue = fe.now
	check(calm == 0, "no false alarm on the middle of the road (%d)" % calm); check(hue.x > hue.y, "a magnet road purrs: %s" % str(hue.snappedf(.01))); check(warn > .2 and off and not p.mag, "steered over the side: the edge is felt %.2f s before the wheel is off" % warn)
	# the sail
	p.can_glide = true; p.put(m.ground(at.x, at.z, 60.0), dir); p.vel = dir * 4.0; p.ctl.fake = {"jump": 1.0, "wish": dir}; await secs(2.5); var y2 := p.global_position; await secs(2.0); var d := p.global_position - y2
	check(p.gliding and -d.y / 2.0 > 3.5 and d.slide(Vector3.UP).length() / 2.0 > 17.0, "the sail: %.1f m/s forward, %.1f down" % [d.slide(Vector3.UP).length() / 2.0, -d.y / 2.0])
	p.ctl.fake = {}; p.ctl.pad = false
