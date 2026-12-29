extends "res://tests/base.gd"
## Drives the ways written in a model (extra.ways) from start to end: r = as a wheel, h = hop as a wheel, w = on two legs, j = leap, d = let go and drop, t = tether to that anchor.
## tools/test.sh ways --giants=heron --giant=heron [--way=a] [--trace] [--s=900]
func run() -> void:
	p.can_tether = true; var g: Giant = m.giants[Game.opt("giant", "marrow")]
	for l: Level in m.levels.values():      # the ways are about the roads: gates open, clamps gone
		l._open(false)
		for c in l.clamps: c.solid.queue_free(); c.hits = 3
	for k in g.marks:
		if String(k).begins_with("anchor"): var a := Marker3D.new(); a.add_to_group("anchor"); a.name = k; g.hull.add_child(a); a.transform = g.hull.now.affine_inverse() * g.mark(k)
	for walking in [false, true]:
		for h: Giant in m.giants.values(): h.rise = 1.0 if walking else 0.0; h.speed = h.top_speed if walking else 0.0
		for h: Giant in m.giants.values(): h.place(float(Game.opt("s", "260")) - h.lag)
		await secs(4.0)
		for k in g.data.extra.get("ways", {}):
			if Game.has("way") and Game.opt("way") != k: continue
			var r := await go(g, g.data.extra.ways[k]); check(r[0], "%s way %s: %s, %.1f s" % ["walking" if walking else "asleep", k, "there" if r[0] else "stuck before " + r[2], r[1]])

func go(g: Giant, way: Array) -> Array:
	var a: Array = way[0]; p.put(g.hull.now * Vector3(a[0], a[1] + 1.0, a[2]), Vector3.ZERO, g.hull); p.ctl.fake = {}; await secs(.5); var t := 0.0
	for i in range(1, way.size()):
		var w: Array = way[i]; var to := Vector3(w[0], w[1], w[2]); var mode: String = w[3]; var near: float = w[4] if w.size() > 4 else (1.6 if mode == "r" else 1.0); var k := 0; var jumped := 0
		p.ctl.fake = {}
		while true:
			var h := g.hull.now; var b := h * to; var d := b - p.global_position; var up := h.basis.y
			var fl := d - up * d.dot(up); var close := d.length() < near + .6 if mode in ["r", "h"] else (fl.length() < near and absf(d.dot(up)) < 1.8)
			if close and (mode != "j" or p.grounded): break
			if k > 60 * 9: return [false, t, "%d %s, at %s" % [i, str(w), (h.affine_inverse() * p.global_position).snapped(Vector3.ONE * .1)]]
			var f := {"wish": (d if mode == "r" and p.mag else fl).normalized()}
			if mode == "r": f["roll"] = 1.0
			elif mode == "w" and fl.length() < 2.0: f["wish"] *= .5
			if mode == "h": f["roll"] = 1.0; f["wish"] = d.normalized(); f["jump"] = 1.0; if k == 1 or (k == 18 and not p.mag): f["jump!"] = 1.0
			if mode == "j":
				if p.wheel: f["roll"] = 1.0 if k < 1 else 0.0
				f["jump"] = 1.0
				if jumped == 0 and k > 2: f["jump!"] = 1.0; jumped = 1
				elif jumped == 1 and not p.grounded and p.vel.y <= 1.0 and d.y > -3.0: f["jump!"] = 1.0; jumped = 2
				if fl.length() < 1.5: f["wish"] *= .4
			if mode == "t": f["tether"] = 1.0
			if mode == "t": p.cam.view = Basis.looking_at(d.normalized(), Vector3.UP)
			p.ctl.fake = f
			if Game.has("trace") and k % int(Game.opt("every", "15")) == 0: print("   %d %s at %s mag=%s gnd=%s v=%.1f up=%s on=%s" % [i, mode, (h.affine_inverse() * p.global_position).snapped(Vector3.ONE * .1), p.mag, p.grounded, p.vel.length(), (h.basis.inverse() * p.up).snapped(Vector3.ONE * .1), p.ride.name if p.ride else &"-"])
			await tick(); k += 1; t += 1.0 / 60.0
	return [true, t, ""]
