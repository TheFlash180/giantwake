extends "res://tests/base.gd"
## Drives the ways written in a model (extra.ways) from start to end: r = as a wheel, h = hop as a wheel, w = on two legs, j = leap, s = a small steered hop that brakes in the air, d = let go and drop, t = tether to that anchor.
## After the mode may follow how near is near enough and the turning part the point belongs to. u = wait until that point of the turning part is near a place on the hull: [x, y, z, "u", near, part, [x, y, z]]
## tools/test.sh ways --giants=heron --giant=heron [--way=a] [--trace] [--s=900]
func run() -> void:
	p.can_tether = true; var g: Giant = m.giants[Game.opt("giant", "marrow")]
	for l: Level in m.levels.values():      # the ways are about the roads: gates open, clamps gone
		l._open(false); l.set_physics_process(false)   # no rust-eaters or steam in the way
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

## stand still before setting off on the wheel, and look where it goes: as anyone would
func face(g: Giant, w: Array) -> void:
	var on: MovingPart = g.turned[w[5]] if w.size() > 5 and w[5] is String and w[5] != "hull" else g.hull; p.ctl.fake = {}; await secs(.3); var from := p.global_position
	for i in 14: var d := (on.now * Vector3(w[0], w[1], w[2]) - p.global_position).slide(p.up); p.ctl.fake = {"wish": d.normalized() * (.25 if p.global_position.distance_to(from) < .35 else 0.0)}; await tick()

func go(g: Giant, way: Array, from_here := false) -> Array:
	var a: Array = way[0]; var t := 0.0; p.ctl.fake = {}
	if not from_here: p.put(g.hull.now * Vector3(a[0], a[1] + 1.0, a[2]), Vector3.ZERO, g.hull); await secs(.5)
	if not from_here and way.size() > 1 and way[1][3] == "r": await face(g, way[1])
	for i in range(1, way.size()):
		var w: Array = way[i]; var to := Vector3(w[0], w[1], w[2]); var mode: String = w[3]; var near: float = w[4] if w.size() > 4 else (1.6 if mode == "r" else 1.0); var k := 0; var jumped := 0; var roped := false
		var on: MovingPart = g.turned[w[5]] if w.size() > 5 and w[5] != "hull" else g.hull
		p.ctl.fake = {}
		while true:
			var h := on.now; var b := h * to
			if mode == "u":
				if b.distance_to(g.hull.now * Vector3(w[6][0], w[6][1], w[6][2])) < near: break
				if k > 60 * 130: return [false, t, "%d: %s never came" % [i, w[5]]]
				await tick(); k += 1; t += 1.0 / 60.0; continue
			var d := b - p.global_position; var up := h.basis.y
			var fl := d - up * d.dot(up); var close := (b - p.global_position).length() < near + .6 if mode in ["r", "h"] else (fl.length() < near and absf(d.dot(up)) < 1.8)
			if mode == "r" and i + 1 < way.size() and way[i + 1][3] == "r" and d.length() < 3.0:   # gone past it: on to the next. Look round the bend a little before
				var nx: Array = way[i + 1]; var nd := h.basis * (Vector3(nx[0], nx[1], nx[2]) - to)
				if d.dot(nd) < 0.0: break
				d += nd * (1.0 - d.length() / 3.0)
			if close and (mode not in ["j", "s"] or p.grounded): break
			if k > 60 * 9: return [false, t, "%d %s, at %s" % [i, str(w), (h.affine_inverse() * p.global_position).snapped(Vector3.ONE * .1)]]
			var f := {"wish": (d if mode == "r" and p.mag else fl).normalized()}
			if mode == "r":
				f["roll"] = 1.0
				if i + 1 < way.size() and way[i + 1][3] == "d" and d.length() < 9.0 and p.vel.length() > 10.0: f["wish"] = -p.vel.normalized()   # about to let go: brake
			if mode == "d" and not p.grounded: var fv := Vector3(d.x, 0, d.z); f["wish"] = ((fv * 3.0 - Vector3(p.vel.x, 0, p.vel.z)) / 5.0).limit_length(1.0)
			if mode == "w" and fl.length() < 2.0: f["wish"] *= .5
			if mode == "h": f["roll"] = 1.0; f["wish"] = d.normalized(); f["jump"] = 1.0; if k == 1 or (k == 18 and not p.mag): f["jump!"] = 1.0
			if mode == "j":
				if p.wheel: f["roll"] = 1.0 if k < 1 else 0.0
				f["jump"] = 1.0
				if jumped == 0 and k > 2: f["jump!"] = 1.0; jumped = 1
				elif jumped == 1 and not p.grounded and p.vel.y <= 1.0 and d.y > -3.0: f["jump!"] = 1.0; jumped = 2
				if fl.length() < 1.5: f["wish"] *= .4
			if mode == "s":
				f["jump"] = 1.0; var flat := Vector3(d.x, 0, d.z)
				f["wish"] = flat.normalized() * clampf(flat.length() / .7, 0.0, 1.0) if p.grounded else ((flat * 3.0 - Vector3(p.vel.x, 0, p.vel.z)) / 5.0).limit_length(1.0)
				if jumped == 0 and k > (2 if not p.wheel else 20): f["jump!"] = 1.0; jumped = k
				elif jumped > 0 and k > jumped + 7 and not p.grounded and p.vel.y < 1.2 and (flat.length() > 2.0 or d.y > 0.0): f["jump!"] = 1.0; jumped = -1
			if mode == "t":
				p.can_tether = true   # picking up a spark counts the gifts anew
				if p.rope: roped = true
				elif roped and d.length() < 6.0: break
				f["wish"] = Vector3.ZERO; f["tether"] = 1.0 if k % 40 > 9 or p.rope else 0.0
			if mode == "t": p.cam.view = Basis.looking_at(d.normalized(), Vector3.UP); p.cam.cam.global_position = p.global_position - d.normalized() * 2.0
			p.ctl.fake = f
			if Game.has("trace") and k % int(Game.opt("every", "15")) == 0: print("   %d %s at %s mag=%s gnd=%s v=%.1f up=%s on=%s" % [i, mode, (h.affine_inverse() * p.global_position).snapped(Vector3.ONE * .1), p.mag, p.grounded, p.vel.length(), (h.basis.inverse() * p.up).snapped(Vector3.ONE * .1), p.ride.name if p.ride else &"-"])
			await tick(); k += 1; t += 1.0 / 60.0
		if mode in ["w", "s"] and i + 1 < way.size() and way[i + 1][3] == "r": await face(g, way[i + 1])
	return [true, t, ""]
