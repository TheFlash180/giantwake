extends "res://tests/base.gd"
## Somebody who gets no further is told again what to do; somebody who stands still, rides a run or takes steps is left alone.
func far(at: Vector3) -> void: p.put(at, Vector3.FORWARD); await secs(1.2)
func pace(s: float) -> void:      # walks to and fro: no step, but not a pause either
	var k := 0
	for i in int(s * 60.0):
		if i % 90 == 0: k += 1; p.ctl.fake = {"wish": Vector3.RIGHT if k % 2 else Vector3.LEFT}
		await tick()
	p.ctl.fake = {}
func run() -> void:
	m.weather.set_process(false); m.phase = "play"; var g: Guide = m.guide; await secs(2.0); var mr: Giant = m.giants.marrow; mr.speed = 0.0
	await far(m.ground(mr.pos.x + 500.0, mr.pos.z, 1.0)); g.since = 0.0; g.said = 0; await secs(25.0); var held := g.since; await secs(10.0); check(g.since - held < 1.0 and held > 15.0, "standing still is a pause: %.0f s, then %.0f" % [held, g.since])
	g.since = Guide.AFTER[0] - 2.0; g.last = ""; m.hud.queue.clear(); await pace(4.0); check(g.last == ("" if m.hud.hint_id not in ["", "lost"] else "lost"), "it waits for another hint to go"); m.hud.hint_id = ""; m.hud.hint_t = 0.0; await pace(3.0); check(g.last == "lost" and g.said == 1 and m.hud.hint_id == "lost", "far from everything: the way (%s, %s)" % [g.last, m.hud.hint_id]); var n := g.said; await pace(20.0); check(g.said == n, "and not again at once")
	Game.S.stones.append("stone5"); await pace(1.5); check(g.since < 3.0 and g.said == 0 and "read stone5" in g.diary[-1] and "help given" in g.diary[-1], "a step: it starts afresh. " + g.diary[-1].strip_edges())
	await far(m.ground(mr.pos.x + 70.0, mr.pos.z, 1.0)); check(g.which() == "climb", "beside Marrow: how to climb (%s)" % g.which())
	var l: Level = m.levels.marrow; var c = l.clamps[0]; var t := l.world_at(c.g, c.t, c.on); p.put(t.origin + t.basis.y * .8 + t.basis.z * 4.0, -t.basis.z, mr.hull); await secs(.5); check(p.ride != null and g.which() == c.lesson(), "at a clamp: its own lesson (%s)" % g.which())
	for x in l.clamps: x.hits = 3
	check(g.which() == "heart", "all loose: the heart"); for x in l.clamps: x.hits = 0
	check(g.which() == c.lesson(), "and back"); p.put(m.ground(mr.pos.x + 500.0, mr.pos.z, 1.0), Vector3.FORWARD); p.perch_on = mr.hull; g.tumbles = 2; await secs(1.0); check(g.which() == "recall", "after two falls: the lamp (%s)" % g.which())
	m.runs.begin(0); await secs(1.0); check(g.since == 0.0, "a run is not being stuck"); m.runs.stop(); Game.set_.hints = false; g.since = 200.0; m.hud.hint_id = ""; m.hud.hint_t = 0.0; await pace(3.0); check(m.hud.hint_id != "lost", "no hints for who has turned them off")
	check("The journey" in m.gauge.text() and "no step for" in m.gauge.text(), "the report tells it"); print(g.text())
