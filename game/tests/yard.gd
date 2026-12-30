extends "res://tests/base.gd"
## The oilers' things: every line of lamp posts is swung from end to end with the tether, every springboard throws only when it should, every vent lifts a sail, and all their sparks are taken. Then the first walk: from the hollow to Marrow.
func got() -> int: return Game.S.sparks.filter(func(k): return k.begins_with("valley/") and int(k.get_slice("/", 1)) >= Yard.FIRST_SPARK).size()
var near := {}
func _physics_process(_d: float) -> void:
	for s in m.valley.sparks: var k := int(s.key.get_slice("/", 1)); if k >= Yard.FIRST_SPARK: var d: Vector3 = p.global_position - s.node.global_position; if d.length() < (near.get(k, Vector3.ONE * 99) as Vector3).length(): near[k] = d
func left() -> Array: return range(Yard.FIRST_SPARK, 40).filter(func(i): return not "valley/%d" % i in Game.S.sparks)
func run() -> void:
	var y: Yard = m.yard; m.weather.set_process(false); Game.world.set_lake(Game.world.water_y)
	check(m.valley.spots.size() == 40, "forty sparks in the valley"); check(not Game.has("full") or m.spark_total() == 80, "%d in all" % m.spark_total())
	if Game.has("lifts"): await lifts(y); return
	if not Game.has("start"):
		awake(["marrow"])
		for li in Yard.LINES.size(): await line(y, li)
		await tail(y); await board(y.boards[0], 0); await board(y.boards[1], 1); await vents(y)
		check(got() == 10, "their sparks: still hanging %s" % [left().map(func(i): return [i, near.get(i)])])
		await lifts(y)
	await first_walk()

func line(y: Yard, li: int) -> void:
	var l := y.posts.filter(func(q): return q.line == li); var h0: Vector3 = l[0].hook.global_position; var f: Vector3 = (l[1].hook.global_position - h0).slide(Vector3.UP).normalized(); var s := h0 - f * 17.0
	p.put(m.ground(s.x, s.z, .8), f); await secs(.5); var t := 0.0; var worst := ""
	for q in l:
		var h: Node3D = q.hook; var ok := false; var t0 := 0.0
		while t0 < 5.0:
			var d := h.global_position - p.global_position; m.cam.yaw = atan2(-d.x, -d.z); m.cam.pitch = asin(clampf(d.normalized().y, -1, 1)) * .8; m.cam._view(); m.cam.cam.global_position = p.global_position - m.cam.view.z * -5.0
			p.ctl.fake = {"wish": d.slide(Vector3.UP).normalized()}
			if p.rope == h: p.ctl.fake["tether"] = 1.0; ok = true
			elif ok: break
			elif p.aim == h: p.ctl.fake["tether"] = 1.0
			await tick(); t0 += 1.0 / 60
		t += t0
		if not ok: worst = "stopped at post %d, %s from it, %.0f m" % [q.i, h.global_position - p.global_position, h.global_position.distance_to(p.global_position)]; print("    at ", p.global_position, " vel ", p.vel, " aim ", p.aim, " ground ", p.grounded, " wheel ", p.wheel, " eye ", m.cam.eye(), " ", -m.cam.view.z, " ray ", p._ray(p.global_position + Vector3.UP * .4, h.global_position)); break
	p.ctl.fake = {}; check(worst == "", "line %d: %d posts in %.0f s %s" % [li, l.size(), t, worst]); await secs(1.0)

## up the line behind Marrow as she walks, and over the rail
func tail(y: Yard) -> void:
	if y.tail == null: return
	var g: Giant = m.giants.marrow; var s0 := g.s; g.rise = 1.0; g.speed = g.top_speed; await secs(3.0); check(y.tail.visible, "Marrow trails her line")
	for n in 3:
		g.place(500.0 + n * 430.0); await secs(1.5); var h0: Vector3 = y.rungs[0].global_position; var back := g.hull.now.basis.z.slide(Vector3.UP).normalized(); p.put(m.ground(h0.x + back.x * 9, h0.z + back.z * 9, 1.0), -back); var t := 0.0; var i := 0; var held := false
		while t < 20.0 and i < 3:
			var h: Node3D = y.rungs[i]; var d := h.global_position - p.global_position; m.cam.yaw = atan2(-d.x, -d.z); m.cam.pitch = asin(clampf(d.normalized().y, -1, 1)) * .8; m.cam._view(); m.cam.cam.global_position = p.global_position + m.cam.view.z * 5.0
			p.ctl.fake = {"wish": d.slide(Vector3.UP).limit_length(1.0)}
			if p.rope == h: p.ctl.fake["tether"] = 1.0; held = true
			elif held: held = false; i += 1
			elif p.aim == h: p.ctl.fake["tether"] = 1.0
			await tick(); t += 1.0 / 60
		for k in 90: p.ctl.fake = {"wish": (g.hull.now * Vector3(0, 12.5, 32) - p.global_position).slide(Vector3.UP).limit_length(1.0)}; await tick()
		p.ctl.fake = {}; await secs(.4); var q := g.hull.now.affine_inverse() * p.global_position; check(i == 3 and p.grounded and p.ride and q.y > 8.0, "up her line in %.1f s, standing at %s" % [t, q.round()])
	g.rise = 0.0; g.speed = 0.0; g.place(s0)

## the quick ways up the other four, each from three places on its walk
func lifts(y: Yard) -> void:
	awake(["marrow", "thresher", "heron", "wether", "widow"]); var saw: Dictionary = Game.S.times.duplicate(true)
	for id in y.lifts.on:
		var first: Giant = m.levels[id].first; var g: Giant = y.lifts.on[id].g; var d: Dictionary = y.lifts.on[id]; var s0 := first.s
		first.rise = 1.0; first.speed = first.top_speed; for b in m.levels[id].bodies: b.turning = 1.0
		for n in 3:
			for b in m.levels[id].bodies: b.place(first.s + (first.route_len * .31 if b == first else 0.0) - b.lag)
			p.put(m.ground(g.pos.x + 60, g.pos.z, 1.0), Vector3.FORWARD); await secs(2.0); var t := 0.0; var fast := 0.0; var o := low(id, d); var side := (o - g.pos).slide(Vector3.UP).normalized(); var back := g.hull.now.basis.z.slide(Vector3.UP).normalized()
			var a := o + (back if id == "thresher" else side) * 14.0; p.put(m.ground(a.x, a.z, 1.0), -side); p.charge = 1.0; await secs(.4); var up := false; var done := false; var t0 := 0.0
			while t < 40.0 and not done:
				var q := g.hull.now.affine_inverse() * p.global_position; var f := {}; o = low(id, d); var to := (o - p.global_position).slide(Vector3.UP)
				match id:
					"thresher": f["wish"] = to.limit_length(1.0); if to.length() < 2.0 and p.kick_t <= 0.0: f["kick!"] = true
					"heron":
						up = up or q.y > 5.0; f["jump"] = 1.0 if q.y < 40.0 else 0.0; f["wish"] = ((g.hull.now * Vector3(13, 0, -12) - p.global_position).slide(Vector3.UP) if up else to).limit_length(4.0) / 4.0
						if up and q.x < 14.5: f.erase("jump")
						if p.grounded and not up and to.length() < 5.0: f["jump!"] = true
					"wether":
						var h: Vector3 = d.hook.global_position; var e := h - p.global_position; m.cam.yaw = atan2(-e.x, -e.z); m.cam.pitch = asin(clampf(e.normalized().y, -1, 1)) * .8; m.cam._view(); m.cam.cam.global_position = p.global_position + m.cam.view.z * 5.0
						f["wish"] = to.limit_length(1.0) if p.rope == null and not up else Vector3.ZERO; up = up or p.rope != null
						if p.rope or not up and p.aim == d.hook and to.length() < 9.0: f["tether"] = 1.0
					"widow":
						f["wish"] = to.limit_length(1.5) / 1.5; up = up or d.k > 0.0 and p.ride == d.solid
						if up and d.k > 20.0 and d.v == 0.0: f["wish"] = (g.hull.now * Vector3(-9, 0, 28.5) - p.global_position).slide(Vector3.UP).limit_length(1.0)
				if Game.has("say") and int(t * 60) % 12 == 0: print("%.1f %s" % [t, q.round()], " rope ", p.rope, " up ", d.get("up"), " vel ", p.vel.round(), " to ", roundi(to.length()), " aim ", p.aim)
				p.ctl.fake = f; await tick(); t += 1.0 / 60; fast = maxf(fast, p.vel.length() if p.ride else 0.0)
				t0 = t0 + 1.0 / 60 if p.grounded and p.ride == g.hull and q.y > 2.0 else 0.0; done = t0 > .3
			p.ctl.fake = {}; await secs(1.5); var e2 := g.hull.now.affine_inverse() * p.global_position; check(done and p.grounded and p.ride == g.hull and m.runs.climb == "", "up %s in %.1f s (%.0f m/s at most), standing at %s" % [id, t, fast, e2.round()])
		first.rise = 0.0; first.speed = 0.0; for b in m.levels[id].bodies: b.place(s0 - b.lag)
	check(Game.S.times == saw, "and none of it counts as a climb")
func low(id: String, d: Dictionary) -> Vector3:
	match id:
		"thresher": return d.board.pins[0].at
		"heron": var h: Vector3 = d.g.hull.now * Lifts.AIR; return m.ground(h.x, h.z)
		"wether": var w: Vector3 = d.g.hull.now * Lifts.ROPE; return m.ground(w.x, w.z)
	return d.solid.now.origin

func board(b: Dictionary, k: int) -> void:
	for can in [false, true]:
		awake(["marrow", "thresher", "heron", "wether"].slice(0, [1, 3][k] + int(can))); p.charge = p.charge_max; var a: Vector3 = b.pins[0].at - b.f * 6.0; p.put(m.ground(a.x, a.z, .8), b.f); await secs(.6); p.charge = p.charge_max; var flown := false; var t := 0.0
		while t < 4.0 and not flown:
			p.ctl.fake = {"wish": b.f}
			for q in b.pins: if q.t <= 0.0: if p.global_position.distance_to(q.at) < 4.2 and p.kick_t < .1: p.ctl.fake["kick!"] = true
			await tick(); t += 1.0 / 60; flown = m.yard.fly.size() > 0
		p.ctl.fake = {}; check(flown == can, "board %d %s" % [k, "throws with the gift" if can else "holds without it"])
		if flown:
			while m.yard.fly.size(): await tick()
			await secs(1.5); check(p.global_position.distance_to(b.to) < 25.0 and p.grounded, "board %d lands %.0f m from its mark, %.0f m up" % [k, p.global_position.distance_to(b.to), p.global_position.y - b.at.y])
			if k == 0: await walk_to(m.ground(728, 20, 1.1), 8.0)
func awake(a: Array) -> void: Game.S.awake = a; m.apply_gifts()
func walk_to(at: Vector3, limit: float) -> float:
	var t := 0.0; var still := 0.0
	while t < limit and p.global_position.distance_to(at) > 1.5:
		p.ctl.fake = {"wish": (at - p.global_position).slide(Vector3.UP).normalized()}; still = still + 1.0 / 60 if p.vel.slide(Vector3.UP).length() < 3.0 else 0.0
		if still > .3: p.ctl.fake["jump!"] = true; p.ctl.fake["jump"] = 1.0
		await tick(); t += 1.0 / 60
	p.ctl.fake = {}; return t

func vents(y: Yard) -> void:
	for i in y.vents.size():
		var v: Dictionary = y.vents[i]; awake(["marrow", "heron"])
		if i == 0: p.put(v.at + Vector3.UP * 1.0, Vector3.FORWARD); await secs(.5)
		var t := 0.0; var top := -1e9; p.ctl.fake = {"jump!": true, "jump": 1.0}; await tick()
		while t < 14.0 and p.global_position.y < v.at.y + v.high - 4.0: var d: Vector3 = (v.at - p.global_position).slide(Vector3.UP); p.ctl.fake = {"jump": 1.0, "wish": d.limit_length(6.0) / 6.0}; await tick(); t += 1.0 / 60; top = maxf(top, p.global_position.y)
		check(p.global_position.y > v.at.y + v.high - 6.0, "vent %d lifts %.0f m in %.0f s" % [i, top - v.at.y, t])
		if i + 1 < y.vents.size():
			var n: Vector3 = y.vents[i + 1].at; t = 0.0
			while t < 25.0 and (n - p.global_position).slide(Vector3.UP).length() > 3.0 and not p.grounded: p.ctl.fake = {"jump": 1.0, "wish": (n - p.global_position).slide(Vector3.UP).normalized()}; await tick(); t += 1.0 / 60
			check((n - p.global_position).slide(Vector3.UP).length() < 7.0, "and from there the sail reaches the next vent, %.0f m above it" % (p.global_position.y - n.y))
	p.ctl.fake = {}; await secs(1.0)

func first_walk() -> void:
	p.put(m.ground(Game.world.start.x, Game.world.start.y, 1.0), Vector3(-.2, 0, -1)); await secs(.5); var g: Giant = m.giants.marrow; var t := 0.0; var wait := 0.0; var last := 1e9
	while t < 90.0 and Vector2(g.pos.x - p.global_position.x, g.pos.z - p.global_position.z).length() > 45.0:
		var to := Vector3(-256, 0, 794) if p.global_position.x < -262.0 else g.pos; p.ctl.fake = {"wish": (to - p.global_position).slide(Vector3.UP).normalized()}
		if t > 9.0: p.ctl.fake["roll"] = 1.0
		if p.vel.length() < 2.5 and t > 1.0: p.ctl.fake["jump!"] = true; p.ctl.fake["jump"] = 1.0
		await tick(); t += 1.0 / 60
	p.ctl.fake = {}; check(t < 60.0, "from the hollow to Marrow in %.0f s" % t)
