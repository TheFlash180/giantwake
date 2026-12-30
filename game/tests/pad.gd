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
	for pg in ["options", "credits", "journeys", "room", "sure"]:
		m.menu.open(pg); await secs(.3)
		if pg == "options":
			for i in m.menu.TABS.options.size(): await walk("options %d" % i); await press(JOY_BUTTON_RIGHT_SHOULDER); await secs(.1)
		elif pg == "credits": check(at() != null, pg)
		else: await walk(pg)
		await press(JOY_BUTTON_B); await secs(.1); check(m.menu.page == "title", pg + " left with B")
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
	m.menu.open("pause"); m.menu.remember.clear(); m.menu._build(); await secs(.2); await press(JOY_BUTTON_DPAD_DOWN); await press(JOY_BUTTON_A); await secs(.2); check(m.menu.page == "map", "A opens the map: " + m.menu.page)
	await press(JOY_BUTTON_B); await secs(.1); check(m.menu.page == "pause", "B goes back to the pause page"); await press(JOY_BUTTON_START); await secs(.1); check(not m.menu.is_open(), "Start closes it")
	check(m.ctl.pad, "the game knows a controller is in use")
	m.menu.open("paint"); await secs(.2); await press(JOY_BUTTON_A); await press(JOY_BUTTON_B); await secs(.1); check(not m.menu.is_open(), "paint")
func stick(ax: int, v: float) -> void:
	for q in [v, 0.0]: var e := InputEventJoypadMotion.new(); e.axis = ax; e.axis_value = q; Input.parse_input_event(e); await get_tree().process_frame; await get_tree().process_frame
