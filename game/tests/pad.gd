extends "res://tests/base.gd"
## The whole of the menus with a controller and nothing else: every page is opened, walked through to the end, and left again. A page must always show which thing is chosen.
func press(b: int) -> void:
	for on in [true, false]:
		var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = on; e.pressure = 1.0 if on else 0.0; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
func at() -> Control: return get_viewport().gui_get_focus_owner()
func name_of() -> String: var f := at(); return "-" if f == null else (f.text if f is Button and f.text != "" else str(f.get_meta("n", f.name)))
func walk(what: String) -> void:
	var seen := {}; var total := 0
	for b in m.menu.body.find_children("*", "Button", true, false): if b.focus_mode != Control.FOCUS_NONE and not b.disabled: total += 1
	var lost := false
	for k in [JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_RIGHT if m.menu.page in ["map", "paint"] else JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_UP]:
		for i in total + 2:
			if at() == null: lost = true
			else: seen[at()] = true
			await press(k)
	check(not lost and (seen.size() >= total or m.menu.page == "map"), "%s: %d of %d reached" % [what, seen.size(), total])
func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; m.title(); await secs(.3)
	check(m.menu.page == "title" and at() != null, "title, on: " + name_of()); await walk("title")
	for pg in ["options", "credits", "journeys", "room", "sure", "trouble", "rivals"]:
		m.menu.open(pg); await secs(.3)
		if pg == "options":
			for i in m.menu.TABS.options.size(): await walk("options %d" % i); await press(JOY_BUTTON_RIGHT_SHOULDER); await secs(.1)
		elif pg == "credits": check(at() != null, pg)
		else: await walk(pg)
		await press(JOY_BUTTON_B); await secs(.1); check(m.menu.page == "title", pg + " left with B")
	# the speed test, all of it, and stopped half way
	m.menu.open("options"); m.menu.tab = 0; m.menu._build(); await secs(.2); m.menu.open("bench"); await secs(.3); await walk("bench"); var q0: int = m.gfx.level; var near := func() -> int: return 1 if Game.world.flora == null else Game.world.flora.grass.filter(func(n): return n.visible).size()
	m.speed_test(); await secs(.1); check(m.bench != null and at() != null, "the speed test runs, and can be stopped"); while m.bench: await get_tree().process_frame
	await secs(.3); check(m.benched.size() == 4 and m.menu.page == "bench", "it has four results"); check(Bench.PARTS.all(func(q): return Array(m.bench_text.split("\n")).any(func(l: String): return l.begins_with(q) and l.substr(26).split(" ", false).size() == 4)) and m.gfx.own_scale, "its report tells what every part costs, by a giant and in the forest"); print(m.bench_text); await walk("bench, done"); check(m.gfx.level == q0 and Game.world.sun.shadow_enabled and Game.world.water.visible and m.giants.values().all(func(g): return g.visible) and near.call() > 0, "everything is back as it was")
	m.speed_test(); await secs(.3); await press(JOY_BUTTON_B); while m.bench: await get_tree().process_frame
	check(m.menu.page == "options" and m.gfx.level == q0 and Game.world.sun.shadow_enabled, "B stops it"); m.menu.open("title", true); await secs(.2)
	# a new version: the line in the menu, and its page in every state
	var u := Updates; u.new_ = {"version": "9.0.0", "size": 250000000, "notes": ["One", "Two", "Three", "Four", "Five", "Six", "Seven"]}; u.last_fail = "No connection."
	for tx in [1.0, 1.4]:
		Game.set_.text = tx
		for st in [u.FOUND, u.LOADING, u.READY, u.STUCK]:
			u.state = st; u.plan = "close" if st != u.FOUND else ""
			for pg in ["title", "pause", "update"]:
				m.menu.open(pg, true); await secs(.3); if tx == 1.0: await walk("%s, new version %d" % [pg, st])
				for b in m.menu.body.find_children("*", "Button", true, false): if b.get_global_rect().end.y > m.menu.root.size.y - 100.0: check(false, "%s %d: “%s” is off the page at letters %.1f" % [pg, st, b.text, tx])
	Game.set_.text = 1.0; u.state = u.NONE; u.new_ = {}; u.plan = ""; m.menu.open("title", true); await secs(.2)
	m.menu.close(); m.phase = "play"; Game.S.stones = ["stone0", "stone3"]; for i in [0, 3]: m.valley.stones[i].read = true
	Game.S.awake = ["marrow"]
	for pg in ["pause", "journal", "map", "paint"]:
		m.menu.open(pg); await secs(.3); check(get_tree().paused, pg + " stops the world")
		if pg == "journal":
			for i in 3: await walk("journal %d" % i); await press(JOY_BUTTON_LEFT_SHOULDER); await secs(.1)
		else: await walk(pg)
		await press(JOY_BUTTON_B); await secs(.1); check(not m.menu.is_open() and not get_tree().paused, pg + " left with B")
	m.menu.open("options"); await secs(.2); var o0 := str(Game.set_)
	for i in 3:
		for k in 8: await press(JOY_BUTTON_DPAD_RIGHT); await press(JOY_BUTTON_DPAD_DOWN)
		await press(JOY_BUTTON_RIGHT_SHOULDER)
	check(str(Game.set_) != o0, "options change with left and right"); m.menu.close()
	m.menu.open("pause"); await secs(.2); var f0 := at(); await stick(JOY_AXIS_LEFT_Y, 1.0); check(at() != f0, "the stick moves the choice"); m.menu.close(); await secs(.1)
	# the map with the stick and the triggers
	m.menu.open("map"); await secs(.4); var mv: MapView = m.menu.body.get_child(0); var axis := func(a: int, x: float): var e := InputEventJoypadMotion.new(); e.axis = a; e.axis_value = x; Input.parse_input_event(e)
	var z0 := mv.zoom; axis.call(JOY_AXIS_TRIGGER_RIGHT, 1.0); await secs(.5); axis.call(JOY_AXIS_TRIGGER_RIGHT, 0.0); await secs(.3); check(mv.zoom > z0 * 1.5, "the map comes nearer: %.2f to %.2f" % [z0, mv.zoom])
	var c0 := mv.mid; axis.call(JOY_AXIS_LEFT_Y, -1.0); await secs(.6); axis.call(JOY_AXIS_LEFT_Y, 0.0); await secs(.3); check(mv.mid.y < c0.y - 60.0, "the stick moves it: %.0f m north" % (c0.y - mv.mid.y)); check(at() is Button, "and something is still chosen")
	axis.call(JOY_AXIS_TRIGGER_LEFT, 1.0); await secs(1.6); axis.call(JOY_AXIS_TRIGGER_LEFT, 0.0); await secs(.3); check(mv.zoom < 1.05 and mv.mid.length() < 600.0, "and all of it at once: %.2f" % mv.zoom); m.menu.close(); await secs(.2)
	# marks of one's own: on a bare place, on a run, away again, no more than five, and reached
	Game.S.way = []; m.menu.open("map"); await secs(.4); mv = m.menu.body.get_child(0); await press(JOY_BUTTON_X); var one: int = Game.S.way.size(); await press(JOY_BUTTON_X); check(one == 1 and Game.S.way.is_empty(), "X marks the chosen place, and X again takes it away: %d, %s" % [one, Game.S.way])
	axis.call(JOY_AXIS_LEFT_X, 1.0); await secs(.7); axis.call(JOY_AXIS_LEFT_X, 0.0); await secs(.3); await press(JOY_BUTTON_X); check(Game.S.way.size() == 1, "X marks what is in the middle: %s" % [Game.S.way])
	# A goes to a ride that was ridden once, and never sets a mark
	m.menu.close(); await secs(.2); var t0: Dictionary = Game.S.times.duplicate(); Game.S.way = []; Game.S.times.erase("run7")
	for ridden in [false, true]:
		if ridden: Game.S.times["run7"] = 38.23
		m.menu.open("map"); await secs(.4); mv = m.menu.body.get_child(0); var bell: int = range(mv.spots.size()).filter(func(i): return mv.spots[i].name == "Bell round")[0]; (mv.spots[bell].b as Button).grab_focus(); await secs(.2); check(m.menu.map_go == ridden, "the foot of the page says what A does: %s" % ridden)
		await press(JOY_BUTTON_A); await secs(1.5); var off: float = p.global_position.distance_to(m.runs.starts()[7]); check(Game.S.way.is_empty() and m.menu.is_open() != ridden and (off < 5.0) == ridden and not (ridden and p.frozen), "A on Bell round, ridden %s: %.0f m from its start, marks %s, page open %s, frozen %s" % [ridden, off, Game.S.way, m.menu.is_open(), p.frozen])
		if m.menu.is_open(): m.menu.close(); await secs(.2)
	Game.S.times = t0; m.menu.open("map"); await secs(.4); mv = m.menu.body.get_child(0)
	for k in 6: m.way.toggle([100.0 + k * 40.0, 700.0])
	check(Game.S.way.size() == 5, "five at most: %d" % Game.S.way.size()); mv._mark_at(Vector2(100, 700)); check(Game.S.way.size() == 4, "a mark is taken away where it stands"); m.menu.close(); await secs(.2)
	Game.S.way = [[p.global_position.x + 60.0, p.global_position.z], "marrow"]; await secs(.2); check(m.way.goals().size() == 1 and m.way.beams[0].visible, "it stands in the valley")
	p.put(m.ground(p.global_position.x + 55.0, p.global_position.z, .7), Vector3.RIGHT); await secs(.4); check(Game.S.way == ["marrow"], "and goes when Burr is there: %s" % [Game.S.way]); Game.S.way = []
	m.menu.open("pause"); m.menu.remember.clear(); m.menu._build(); await secs(.2); await press(JOY_BUTTON_DPAD_DOWN); await press(JOY_BUTTON_A); await secs(.2); check(m.menu.page == "map", "A opens the map: " + m.menu.page)
	await press(JOY_BUTTON_B); await secs(.1); check(m.menu.page == "pause", "B goes back to the pause page"); await press(JOY_BUTTON_START); await secs(.1); check(not m.menu.is_open(), "Start closes it")
	check(m.ctl.pad, "the game knows a controller is in use")
	m.menu.open("paint"); await secs(.2); await press(JOY_BUTTON_A); await press(JOY_BUTTON_B); await secs(.1); check(not m.menu.is_open(), "paint")
func stick(ax: int, v: float) -> void:
	for q in [v, 0.0]: var e := InputEventJoypadMotion.new(); e.axis = ax; e.axis_value = q; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
