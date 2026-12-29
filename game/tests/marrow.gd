extends "res://tests/base.gd"
## The first giant from beginning to end: climb, break the clamps, open the gate, wake it, check what is given.
func run() -> void:
	var l: Level = m.levels.marrow; var g: Giant = m.giants.marrow
	check(l.clamps.size() == 3, "three clamps"); check(l.perches.size() > 5, "perches"); check(l.sparks.size() == 8, "eight sparks: %d" % l.sparks.size())
	check(g.rise == 0.0 and g.speed == 0.0, "asleep")
	for q in l.perches:
		var t: Transform3D = l.world_at(q.g, q.t); p.put(t.origin + Vector3.UP * 1.2, -t.basis.z, q.g.hull); await secs(.8)
		check(p.perch_key == q.key and p.ride and p.ride.giant == g and p.global_position.distance_to(t.origin) < 2.2, "perch %s holds Burr" % q.key)
		var away := p.global_position; p.put(away + Vector3(0, 40, 0)); await secs(.2); p.ctl.fake["recall!"] = true; await secs(.7); check(p.global_position.distance_to(l.world_at(q.g, q.t).origin) < 2.2, "   and brings it back")
	for c in l.clamps:
		var t: Transform3D = l.world_at(c.g, c.t); var hits := 0
		for i in 8:
			if c.hits >= 3: break
			t = l.world_at(c.g, c.t); var side := t.basis.z * 2.5; var flip: bool = t.basis.y.y < .3; p.ctl.fake = {"roll": 1.0} if flip else {}; p.put(t.origin + side + t.basis.y * (.62 if flip else 1.0), -side, c.g.hull); await secs(.5 if not flip else .1)
			p.charge = 1.0; p.ctl.fake["wish"] = -side.normalized(); p.ctl.fake["kick!"] = true; await secs(.7); hits += 1; p.ctl.fake = {}
		check(c.hits >= 3, "%s broken with %d kicks" % [c.key, hits])
	check(l.left() == 0 and l.gate.open, "the gate opens")
	var ht: Transform3D = l.world_at(l.heart.g, l.heart.t); var gt: Transform3D = l.world_at(l.gate.g, l.gate.t); p.put(gt.origin + gt.basis.z * 5.0 + Vector3.UP, -gt.basis.z, g.hull); await secs(3.0)
	for i in 400:
		ht = l.world_at(l.heart.g, l.heart.t); var d := ht.origin - p.global_position; d.y = 0; if d.length() < 3.0: break
		p.ctl.fake = {"wish": d.normalized()}; await tick()
	check(p.global_position.distance_to(ht.origin) < 3.6, "walks through the gate to the heart %s" % (g.hull.now.affine_inverse() * p.global_position)); p.ctl.fake = {"use!": true}; await secs(.3); check(l.waking, "the waking begins"); await secs(25.0)
	check(not l.waking and g.rise == 1.0, "Marrow stands"); check(Game.is_awake("marrow") and p.can_tether, "the tether is given"); await secs(6.0)
	check(g.speed > 5.0, "and walks: %.1f m/s" % g.speed); check(p.ride and p.ride.giant == g, "with Burr still on it"); check(Game.world.lake_y > 18.0, "the lake is filling: %.1f" % Game.world.lake_y)
