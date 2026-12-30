extends "res://tests/base.gd"
## Presses anything at any moment (--seed= --turns=), in the places where scenes begin. Afterwards Burr must be free again.
const KEYS := [KEY_SPACE, KEY_F, KEY_SHIFT, KEY_Q, KEY_E, KEY_E, KEY_R, KEY_TAB, KEY_P, KEY_ESCAPE, KEY_W, KEY_W, KEY_A, KEY_D, KEY_S, KEY_ENTER, KEY_DOWN, KEY_UP, KEY_LEFT, KEY_RIGHT, KEY_C]
const PADS := [JOY_BUTTON_A, JOY_BUTTON_B, JOY_BUTTON_X, JOY_BUTTON_Y, JOY_BUTTON_START, JOY_BUTTON_BACK, JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]
func send(k: int, on: bool, b: bool) -> void:
	if b: var e := InputEventJoypadButton.new(); e.button_index = k as JoyButton; e.pressed = on; e.pressure = 1.0 if on else 0.0; Input.parse_input_event(e)
	else: var e := InputEventKey.new(); e.physical_keycode = k as Key; e.keycode = k as Key; e.pressed = on; Input.parse_input_event(e)
func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await secs(1.0); var r := RandomNumberGenerator.new(); r.seed = int(Game.opt("seed", "1")); var log := []; var held := {}
	for i in 4: m.valley.stones[i].read = true
	Game.S.awake = ["thresher", "heron", "wether"]; m.apply_gifts(); m.pl.can_tether = true
	for turn in int(Game.opt("turns", "8")):
		Game.testing = false
		for id in m.levels: var l: Level = m.levels[id]; if not Game.is_awake(id): for c in l.clamps: c.hits = 3
		for id in m.levels: m.levels[id]._open(false)
		if not p.frozen and not m.finale.on:
			var w := r.randi() % 4
			if w == 0: p.put(m.runs.list[r.randi() % 9].pts[0] + Vector3.UP)
			elif w == 1: var s: Dictionary = m.valley.stones[r.randi() % 15]; p.put(s.at + s.f * 2.0 + Vector3.UP)
			else: var l: Level = m.levels.values()[r.randi() % m.levels.size()]; var h: Transform3D = l.world_at(l.heart.g, l.heart.t); p.put(h.origin + h.basis.z * 2.6 + Vector3.UP * .8, -h.basis.z, l.heart.g.hull)
		for i in 260:
			var b := r.randf() < .4; var k: int = PADS[r.randi() % PADS.size()] if b else KEYS[r.randi() % KEYS.size()]; var f: Control = get_viewport().gui_get_focus_owner()
			if f is Button and (f.text in ["Quit the game", "Leave to title"]) and (k in [KEY_ENTER, KEY_SPACE] if not b else k == JOY_BUTTON_A): continue
			var on := not held.has([k, b]) or r.randf() < .2; send(k, on, b)
			if on: held[[k, b]] = true
			else: held.erase([k, b])
			for q in r.randi() % 12: await get_tree().process_frame
			if not p.global_position.is_finite() or not p.vel.is_finite(): check(false, "not a number in turn %d" % turn); return
		for q in held: send(q[0], false, q[1])
		held.clear(); await secs(.3); m.ctl.catching = ""; var where := "menu '%s' photo %s run %d scene %s" % [m.menu.page, m.photo_on, m.runs.on, m.busy()]
		for i in 4:
			if m.photo_on: send(KEY_P, true, false); await secs(.1); send(KEY_P, false, false)
			if m.menu.is_open(): send(JOY_BUTTON_B, true, true); await secs(.1); send(JOY_BUTTON_B, false, true)
			await secs(.1)
		await secs(28.0); if m.runs.on >= 0 and m.runs.count <= 0.0: m.runs.stop(false)
		check(m.phase == "play" and not p.frozen and not get_tree().paused and not m.cam.held.is_valid() and not m.menu.is_open() and m.hud.black.modulate.a < .1 and Engine.time_scale == 1.0 and p.run_shape.disabled == p.wheel and p.wheel_shape.disabled != p.wheel, "turn %d: Burr is free after %s; awake %d" % [turn, where, Game.S.awake.size()])
		Game.testing = true; Game.set_.roll_toggle = false; m.pl.latch = false; m.ctl.reset_binds()
