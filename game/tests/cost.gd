extends "res://tests/base.gd"
## What each part costs, in thousandths of a second, on this machine and without the picture.
func t(what: String, f: Callable, n := 200) -> void:
	var a := Time.get_ticks_usec(); for i in n: f.call()
	print("  %-34s %.3f ms" % [what, (Time.get_ticks_usec() - a) / 1000.0 / n])
func run() -> void:
	await steps("at the beginning, three asleep")
	await secs(1.0); var d := 1.0 / 60; Game.S.awake = Game.ORDER.duplicate(); m.apply_gifts()
	for k in m.giants: t("giant " + k, m.giants[k]._physics_process.bind(d))
	for k in m.levels:
		var l: Level = m.levels[k]; var c := l.heart; p.put(l.world_at(c.g, c.t).origin + Vector3(4, 1, 0)); p.frozen = true; await tick(); t("level, near " + k, l._physics_process.bind(d))
		t("   looking for a hook", p._find_anchor)
	p.frozen = false
	for n: Array in [["player", p._physics_process], ["runs", m.runs._physics_process], ["valley", m.valley._physics_process], ["valley, each picture", m.valley._process], ["main", m._process], ["camera", m.cam._process], ["burr", m.burr._process], ["hud", m.hud._process], ["weather, one turn", func(x): m.weather.tick = 0.0; m.weather._process(x)], ["world", Game.world._process], ["effects", m.fx._process], ["gfx", m.gfx._process]]: t(n[0], n[1].bind(d))
	t("marks", m.goals); Game.S.awake = Game.ORDER.duplicate(); await m.finale.begin(); await secs(.5); m.finale.pd = 500.0
	t("the Round, each step", m.finale._physics_process.bind(0.0)); t("the Round, each picture", m.finale._process.bind(d))
	p.frozen = true; Game.S.awake = []
	print("  whole steps, on the Round: "); await steps("everything"); m.finale.set_process(false); await steps("without its picture"); m.finale.set_physics_process(false); m.finale.on = false; await steps("without the road moving")
	for g in m.giants.values(): g.set_physics_process(false)
	await steps("giants standing still"); m.process_mode = Node.PROCESS_MODE_DISABLED; process_mode = Node.PROCESS_MODE_ALWAYS; await steps("nothing at all")
func steps(what: String) -> void:
	for i in 20: await get_tree().process_frame
	var a := Time.get_ticks_usec(); for i in 200: await get_tree().process_frame
	print("  %-34s %.3f ms" % [what, (Time.get_ticks_usec() - a) / 200000.0])
