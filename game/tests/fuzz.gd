extends "res://tests/base.gd"
## The first screen and its options with anything pressed in any order, a speed test in between too: there must always be a page to see and something chosen.
func run() -> void:
	var r := RandomNumberGenerator.new(); r.seed = int(Game.opt("seed", "1")); m.menu.close(); m.title(); await secs(.3); var log_ := []; var bad := ""; var pages := {}
	var allowed := ["options", "bench", "credits", "journeys", "title", "journal", "map", "paint", "rivals"]; var keys := [KEY_ESCAPE, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_Q, KEY_E, KEY_TAB]; var pads := [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_START, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_BACK]
	for i in int(Game.opt("n", "900")):
		var k := r.randi() % 100; var what := ""; var bs: Array = m.menu.body.find_children("*", "Button", true, false).filter(func(b): return not b.disabled and b.is_visible_in_tree())
		if k < 45 and bs.size():
			var b: Button = bs[r.randi() % bs.size()]; var t := b.text; if m.menu.page == "title" and not (t.begins_with("Opt") or t.begins_with("Cred")): continue
			if t.begins_with("Open the") or t in ["Speed report", "Journey 1", "Journey 2", "Journey 3"] or m.menu.page == "journeys": continue
			if b is Ui.Row: b.grab_focus(); await _key([KEY_LEFT, KEY_RIGHT][r.randi() % 2]); what = "row"
			else: b.pressed.emit(); what = "click " + t; if r.randi() % 4 == 0 and is_instance_valid(b): b.pressed.emit(); what += " twice"
		else:
			var still: bool = m.menu.page in ["title", "journeys"]
			if k < 72:
				var c: int = keys[r.randi() % keys.size()]
				if still and c == KEY_ENTER: c = KEY_ESCAPE
				what = "key " + OS.get_keycode_string(c as Key); await _key(c)
			else:
				var c: int = pads[r.randi() % pads.size()]
				if still and c == JOY_BUTTON_A: c = JOY_BUTTON_B
				what = "pad %d" % c
				for d in [true, false]: var e := InputEventJoypadButton.new(); e.button_index = c as JoyButton; e.pressed = d; Input.parse_input_event(e); await get_tree().process_frame
		if m.ctl.catching != "": await _key(KEY_ESCAPE)
		if r.randi() % 40 == 0 and m.menu.page == "bench" and m.bench == null: m.speed_test(); what += " +speed test"
		log_.append(m.menu.page + ": " + what); pages[m.menu.page] = true
		for f in r.randi() % 5: await get_tree().process_frame
		if m.phase != "title": bad = "left the title"; break
		if m.menu.fell > 0 or not m.menu.is_open() or not m.menu.root.visible: bad = "an empty screen"; break
	if bad == "": await secs(.6); while m.bench: await get_tree().process_frame
	if bad == "" and m.menu.body.modulate.a < .9: bad = "the page is not to be seen: %.2f" % m.menu.body.modulate.a
	check(bad == "", "anything pressed in any order on the first screen: %s, pages %s" % [bad if bad else "always a page", pages.keys()])
	if bad: print("  last: ", log_.slice(-12))
func _key(k: int) -> void:
	for d in [true, false]: var e := InputEventKey.new(); e.physical_keycode = k as Key; e.keycode = k as Key; e.pressed = d; Input.parse_input_event(e); await get_tree().process_frame
