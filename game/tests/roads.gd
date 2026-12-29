extends "res://tests/base.gd"
## Drive every magnet road of a giant from end to end, then follow the routes to its clamps.
## tools/test.sh roads --giants=wether --giant=wether [--road=name | --route=name] [--only=roads|routes] [--state=0|1] [--trace]
## The model file gives `roads` (points and normals) and `routes`: lists of steps, see step().
var g: Giant
func run() -> void:
	g = m.giants[Game.opt("giant", "wether")]; p.can_tether = true
	for l in m.levels.values(): l.set_physics_process(false)   # no rust-eaters or steam in the way
	for walking in ([int(Game.opt("state"))] if Game.has("state") else [0, 1]):
		g.rise = float(walking); g.speed = g.top_speed * walking; g.place(float(Game.opt("s", "260"))); await secs(1.0 + 4.0 * walking)
		var w: String = "walking" if walking else "asleep"
		if not Game.has("route") and Game.opt("only") != "routes":
			for k in g.data.extra.roads:
				if Game.has("road") and Game.opt("road") != k: continue
				for back in [false, true]:
					var r := await drive(k, back, true); check(r == "", "%s road %s%s %s" % [w, k, " backwards" if back else "", r])
		if not Game.has("road") and Game.opt("only") != "roads":
			var rs: Dictionary = g.data.extra.get("routes", {})
			for k in rs:
				if Game.has("route") and Game.opt("route") != k: continue
				var st: Array = rs[k]; put(on("hull"), v3(st[0]), Vector3.FORWARD); await secs(.6); var t := Engine.get_physics_frames(); var bad := ""
				for i in range(1, st.size()):
					bad = await step(st[i]); var q := on("hull").now.affine_inverse() * p.global_position
					if Game.has("trace"): print("    ", st[i], " -> ", q.snapped(Vector3.ONE * .1), " ", bad)
					if bad != "": bad = "step %d %s: %s" % [i, st[i], bad]; break
				check(bad == "", "%s route %s, %.0f s %s" % [w, k, (Engine.get_physics_frames() - t) / 60.0, bad])

func on(part: String) -> MovingPart: return g.hull if part == "hull" else g.turned[part]
func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func put(part: MovingPart, a: Vector3, dir: Vector3) -> void:
	p.ctl.fake = {}; p.put(part.now * a + Vector3.UP * .8, part.now.basis * dir, part)

func drive(k: String, back := false, fresh := false, share := 1.0) -> String:
	var r: Dictionary = g.data.extra.roads[k]; var P := []; var N := []
	for a in r.p: P.append(v3(a))
	for a in r.n: N.append(v3(a))
	if back: P.reverse(); N.reverse()
	if share < 1.0: P.resize(int(P.size() * share)); N.resize(P.size())
	var b := on(r.on); var i := 1; p.ctl.fake = {"roll": 1.0}
	if fresh:
		p.put(b.now * (P[1] + N[1] * .56), b.now.basis * (P[2] - P[1]), b); p.up = b.now.basis * N[1]; p.face = (b.now.basis * (P[2] - P[1])).normalized(); p.vel = p.face * 6.0; await tick()
	else:   # already standing somewhere near its start
		var best := 1e9
		for j in P.size() / 2: var d: float = (b.now * P[j]).distance_to(p.global_position); if d < best: best = d; i = j + 1
	var t := 0.0; var off := 0.0; var stuck := 0.0
	while t < 60.0:
		var q := b.now.affine_inverse() * p.global_position
		while i < P.size() - 1 and (q - P[i]).dot(P[mini(i + 1, P.size() - 1)] - P[i - 1]) > -1.2: i += 1; stuck = 0.0
		if (q - P[-1]).length() < 1.7: return ""
		var ah := i
		while ah < P.size() - 1 and (P[ah] - q).length() < 2.6 and N[ah].dot(N[i]) > .85: ah += 1
		var aim: Vector3 = b.now.basis * (P[ah] + N[ah] * .55 - q)
		p.ctl.fake.wish = aim.normalized() * (clampf(.4 + t, 0.0, 1.0) if not fresh else 1.0)
		if p.mag: off = 0.0
		else: off += 1.0 / 60.0
		stuck += 1.0 / 60.0
		if Game.has("fine") and int(t * 60) % 6 == 0: print("      ", i, " ", q.snapped(Vector3.ONE * .1), " v ", p.vel.snapped(Vector3.ONE * .1), " mag ", p.mag, " gnd ", p.grounded, " up ", p.up.snapped(Vector3.ONE * .1), " ", p.ride.name if p.ride else "-")
		if off > 1.4 or stuck > 4.0: return "%s at point %d of %d %s, wheel at %s" % ["fell off" if off > 1.4 else "stuck", i, P.size(), P[i].snapped(Vector3.ONE * .1), q.snapped(Vector3.ONE * .1)]
		await tick(); t += 1.0 / 60.0
	return "too slow"

## ["part", road, share]: only the first part of it, then stand up
## ["road", name] ["back", name] ["walk", point, part?] ["roll", point, part?] ["hop", point, part?] ["drop", seconds] ["line", anchor] ["wait", seconds]
## ["until", part, point on it, point on the hull, metres]: wait for a turning piece
func step(s: Array) -> String:
	match String(s[0]):
		"road":
			if not p.mag: p.ctl.fake = {}; await secs(.4)
			return await drive(s[1])
		"back": p.ctl.fake = {}; await secs(.4); return await drive(s[1], true)
		"part":
			if not p.mag: p.ctl.fake = {}; await secs(.4)
			var e := await drive(s[1], false, false, s[2]); p.ctl.fake = {}; await secs(.6); return e
		"wait": p.ctl.fake = {}; await secs(s[1]); return ""
		"drop": p.ctl.fake = {}; await secs(s[1]); return "" if p.grounded else "still falling"
		"until":
			p.ctl.fake = {}
			for i in 7800:
				if (on(s[1]).now * v3(s[2])).distance_to(g.hull.now * v3(s[3])) < s[4]: return ""
				await tick()
			return "it never came"
		"line":
			var a := Node3D.new(); a.position = v3(g.marks[s[1]].p); g.mark_on(s[1]).add_child(a); await tick(); var d := a.global_position.distance_to(p.global_position); var h := p._ray(p.global_position + Vector3.UP * .4, a.global_position - (a.global_position - p.global_position).normalized() * .8)
			if d > 34.0 or h: a.free(); return "%.0f m away, %s" % [d, "blocked" if h else "in sight"]
			p.ctl.fake = {"tether": 1.0, "jump!": true}; p.rope = a; p.rope_len = d; p._was_hold = true; p.grounded = false; p.mag = false; p.up = Vector3.UP
			for i in 300: 
				await tick()
				if Game.has("fine"): print("      ", (g.hull.now.affine_inverse() * p.global_position).snapped(Vector3.ONE * .1), " v ", (g.hull.now.basis.inverse() * p.vel).snapped(Vector3.ONE * .1), " len ", snappedf(p.rope_len, .1), " d ", snappedf(a.global_position.distance_to(p.global_position), .1))
				if p.rope == null: break
			p.ctl.fake = {}; var ok := p.rope == null; p.rope = null; a.queue_free(); return "" if ok else "never arrived, %.0f m left" % a.global_position.distance_to(p.global_position)
		"walk", "roll", "hop":
			var b := on(s[2] if s.size() > 2 else "hull"); var to := v3(s[1]); var second := false; var t := 0.0; p.ctl.fake = {"roll": 1.0} if s[0] == "roll" else {}
			if s[0] == "hop": p.ctl.fake = {"jump": 1.0, "jump!": true}
			while t < 9.0:
				var d := b.now * to - p.global_position; var f := Vector3(d.x, 0, d.z); p.ctl.fake.wish = f.normalized() * clampf(f.length() / .7, .0, 1.0) if p.grounded else ((f * 3.0 - Vector3(p.vel.x, 0, p.vel.z)) / 5.0).limit_length(1.0)
				if s[0] == "hop" and not second and t > .12 and p.vel.y < 1.2 and (f.length() > 2.0 or d.y > 0.0): second = true; p.ctl.fake["jump!"] = true
				await tick(); t += 1.0 / 60.0; d = b.now * to - p.global_position
				if Game.has("fine") and int(t * 60) % 6 == 0: print("      ", (b.now.affine_inverse() * p.global_position).snapped(Vector3.ONE * .1), " v ", p.vel.snapped(Vector3.ONE * .1), " ", p.grounded, " ", p.ride.name if p.ride else "-")
				if Vector2(d.x, d.z).length() < (.5 if s[0] != "roll" else 1.3) and absf(d.y) < 1.6 and p.grounded: p.ctl.fake = {}; return ""
				if d.y > 12.0: break
			return "ended at %s, wanted %s" % [(b.now.affine_inverse() * p.global_position).snapped(Vector3.ONE * .1), to]
	return "what is " + str(s[0])
