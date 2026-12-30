extends "res://tests/base.gd"
## How much of the journey is done, and the chair for whoever has done it all.
func run() -> void:
	var S: Dictionary = Game.S; check(Rest.percent(m) == 0, "nothing yet: 0%"); check(not m.has_paint(Rest.paint()), "her paint waits")
	S.awake = Game.ORDER.duplicate(); S.ended = true; m.apply_gifts(); check(Rest.percent(m) == 35, "five giants and the Round: %d%%" % Rest.percent(m))
	for i in 40: S.sparks.append("valley/%d" % i)
	for id in Game.ORDER: for i in 8: S.sparks.append("%s/0/spark_%d" % [id, i])
	for i in 15: S.stones.append("stone%d" % i)
	for i in 10: S.times["run%d" % i] = m.runs.par(i)[2] - .1
	for id in Game.ORDER: S.times["climb_" + id] = Runs.CLIMBS[id][2] + .0
	S.times.climb_widow = 999.0; check(Rest.percent(m) == 99, "one climb too slow: %d%%" % Rest.percent(m)); S.times.climb_widow = 100.0; check(Rest.percent(m) == 100, "everything: %d%%" % Rest.percent(m))
	var c: Vector3 = m.rest.chair.origin; var q: Vector3 = c + (c - m.valley.stones[14].at).slide(Vector3.UP).normalized() * 1.4; p.put(m.ground(q.x, q.z, 1.0)); await secs(3.0); check("chair" in m.goal_text(), "the goal says: " + m.goal_text()); p.ctl.fake = {"use!": true}; await secs(1.0)
	check(m.rest.sitting, "Burr sits"); var t := 0.0
	while m.rest.sitting and t < 60.0: await tick(); t += 1.0 / 60
	check(not p.frozen and m.has_paint(Rest.paint()) and S.paint == Rest.paint(), "and stands again after %.0f s, in her colours" % t)
