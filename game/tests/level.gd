extends "res://tests/base.gd"
## Any giant from beginning to end (--id=): climb, break the clamps, open the gate, wake it, check what is given.
func run() -> void:
	var id := Game.opt("id", "marrow"); var l: Level = m.levels[id]; var g: Giant = l.first
	if id != "marrow": Game.S.awake.append("marrow"); m.apply_gifts()
	var r0 := g.rise; if id != "marrow": g.rise = 0.0 if id == "widow" else 1.0; g.speed = 0.0 if id == "widow" else g.top_speed
	check(l.clamps.size() >= 3, "%d clamps" % l.clamps.size()); check(l.perches.size() > 5, "perches"); check(l.sparks.size() == 8, "eight sparks: %d" % l.sparks.size())
	if id == "marrow": check(g.rise == 0.0 and g.speed == 0.0, "asleep")
	for q in (l.perches if not Game.has("heart") else []):
		var t: Transform3D = l.world_at(q.g, q.t); p.put(t.origin + Vector3.UP * 1.2, -t.basis.z, q.g.hull); await secs(.8)
		check(p.perch_key == q.key and p.ride and p.ride.giant in l.bodies and p.global_position.distance_to(l.world_at(q.g, q.t).origin) < 2.2, "perch %s holds Burr" % q.key)
		var away := p.global_position; p.put(away + Vector3(0, 40, 0)); await secs(.2); p.ctl.fake["recall!"] = true; await secs(.7); check(p.global_position.distance_to(l.world_at(q.g, q.t).origin) < 2.2, "   and brings it back")
	if Game.has("heart"): for c in l.clamps: c.hits = 3; l._snap(c, p.global_position)
	var spare := true
	for c: Clamp in l.clamps.duplicate():
		if c.hits < 3: await _free(l, c, c.kind)
		if spare and c.kind != "kick" and l.left(): spare = false; var s := Clamp.new(l, c.g, c.key.get_slice("/", 2), c.key + "_again", c.t, c.on); l.clamps.append(s); await _free(l, s, "kick"); Game.S.clamps.erase(s.key); l.clamps.erase(s)
	check(l.left() == 0 and l.gate.open, "the gate opens")
	var ht: Transform3D = l.world_at(l.heart.g, l.heart.t); var gt: Transform3D = l.world_at(l.gate.g, l.gate.t); p.put(gt.origin + gt.basis.z * 5.0 + Vector3.UP, -gt.basis.z, l.gate.g.hull); await secs(3.0); gt = l.world_at(l.gate.g, l.gate.t); p.put(gt.origin + gt.basis.z * 1.5 + Vector3.UP, -gt.basis.z, l.gate.g.hull); await secs(.4)
	print("   gate %s heart %s in body %d" % [l.gate.g.hull.now.affine_inverse() * gt.origin, l.heart.g.hull.now.affine_inverse() * ht.origin, l.bodies.find(l.heart.g)])
	for i in 400:
		ht = l.world_at(l.heart.g, l.heart.t); var d := ht.origin - p.global_position; d.y = 0; if d.length() < 3.0: break
		p.ctl.fake = {"wish": d.normalized()}; await tick()
	check(p.global_position.distance_to(ht.origin) < 3.9, "walks through the gate to the heart %s" % (l.heart.g.hull.now.affine_inverse() * p.global_position)); p.ctl.fake = {"use!": true}; await secs(.3); check(l.waking, "the waking begins"); await secs(15.0); check(l.turns.size() > 1 and l.shut < 8.0, "no tree before the lens (%.1f, turned %s)" % [l.shut, l.turns]); check(m.weather.wave_t > 1.0, "its wave runs over the valley (%.1f s)" % m.weather.wave_t); await secs(10.0)
	check(not l.waking and g.rise == 1.0, "it stands"); check(Game.is_awake(id), "it is awake"); await secs(6.0); check(m.weather.wave_t < 0.0, "and is over")
	check(g.speed > g.top_speed * .9, "and walks: %.1f m/s" % g.speed); check(p.ride and p.ride.giant in l.bodies, "with Burr still on it"); if id == "marrow": check(Game.world.lake_y > 18.0, "the lake is filling: %.1f" % Game.world.lake_y)

## one clamp, by its own way or by kicking alone
func _free(l: Level, c: Clamp, way: String) -> void:
	var tries := 0; var t0 := Engine.get_physics_frames(); var flip: bool = c.at().basis.y.y < .3; var gate := c.lv.left(); p.ctl.fake = {}
	while c.hits < 3 and tries < 9:
		tries += 1; var t := c.at(); var s := 1.0 if tries % 2 else -1.0; var side := t.basis.z * s
		match way:
			"kick", "toll":
				p.ctl.fake = {"roll": 1.0} if flip else {}; p.put(t.origin + side * 2.5 + t.basis.y * (.62 if flip else 1.0), -side, c.on); await secs(.5 if not flip else .1)
				if way == "toll":      # waits for the bell, as a player would
					for i in 400:
						if absf(c.clock - Clamp.OPEN) < .1: break
						await tick(); if flip: p.vel = Vector3.ZERO
				p.charge = 1.0; p.ctl.fake["wish"] = -(c.at().basis.z * s).normalized(); p.ctl.fake["kick!"] = true; await secs(.7)
			"drive":
				p.ctl.fake = {"roll": 1.0}; p.put(t.origin + side * 2.6 + t.basis.y * .62, -side, c.on)
				for i in 420:
					if c.hits >= 3: break
					p.ctl.fake["wish"] = -(c.at().basis.z * s).normalized(); await tick()
			"pull":
				p.put(t.origin + side * 2.0 + Vector3.UP, -side, c.on); await secs(.5)
				check(p.aim != null and p.aim.has_meta("pull"), "      a ring in sight"); p.ctl.fake = {"tether": 1.0}
				for i in 200:
					await tick(); if i > 3 and p.rope == null: break
					p.ctl.fake["wish"] = (c.at().basis.z * s).normalized()
				check(p.global_position.distance_to(c.at().origin) < 7.0 and (c.at().affine_inverse() * p.global_position).y > -1.0, "      still beside it, on the same floor")
		p.ctl.fake = {}
	if way != "kick": check(c.missed == 0, "      never by a kick that did not tell: %d" % c.missed)
	check(c.hits >= 3, "%s freed by %s in %d tries, %.1f s" % [c.key, way, tries, (Engine.get_physics_frames() - t0) / 60.0]); if c.lv.left() != gate - 1: check(false, "counted once")
