extends "res://tests/base.gd"
## Faults that once were: menus and buttons as in the real game (not as a test), saves that are broken, a waking that is skipped, a restart.
func key(k: int, on: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k as Key; e.keycode = k as Key; e.pressed = on; Input.parse_input_event(e)
func pad(b: int, on: bool) -> void: var e := InputEventJoypadButton.new(); e.button_index = b as JoyButton; e.pressed = on; e.pressure = 1.0 if on else 0.0; Input.parse_input_event(e)
func frame(n := 1) -> void: for i in n: await get_tree().process_frame
func tap(k: int, b := false) -> void:
	await frame(4)
	for on in [true, false]: (pad if b else key).call(k, on); await frame(3)
func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; await secs(1.0); Game.testing = false; Engine.max_fps = 0
	await tap(KEY_ESCAPE); check(m.menu.page == "pause", "Esc opens the pause page"); await tap(KEY_ESCAPE); check(not m.menu.is_open(), "Esc closes it and it stays closed: '%s'" % m.menu.page); m.menu.close()
	await tap(JOY_BUTTON_START, true); check(m.menu.page == "pause", "Start opens"); await tap(JOY_BUTTON_START, true); check(not m.menu.is_open(), "Start closes"); m.menu.close()
	await tap(KEY_TAB); check(m.menu.page == "map", "Tab opens the map"); await tap(KEY_TAB); check(not m.menu.is_open(), "Tab closes it"); m.menu.close(); await secs(.3)
	var hops := [0, 0]; p.hopped.connect(func(_a): hops[0] += 1); p.recalled.connect(func(): hops[1] += 1)
	m.menu.open("pause"); await frame(4); await tap(JOY_BUTTON_A, true); await secs(.2); check(not m.menu.is_open() and hops[0] == 0, "A on 'Carry on' is not a jump (%d)" % hops[0])
	m.menu.open("pause"); await frame(4); await tap(JOY_BUTTON_B, true); await secs(.2); check(not m.menu.is_open() and hops[1] == 0, "B out of the menu does not bring Burr back (%d)" % hops[1])
	m.photo(true); await frame(4); await tap(JOY_BUTTON_B, true); await secs(.2); check(not m.photo_on and hops[1] == 0, "B out of a photo does not either (%d)" % hops[1])
	await tap(JOY_BUTTON_A, true); await secs(.3); check(hops[0] == 1, "A jumps again after that")
	m.menu.open("options"); m.menu._tab(4); await frame(3); m.menu._wait_catch("kick", false); m.menu.close(); await get_tree().create_timer(.4).timeout; check(m.ctl.catching == "", "leaving the page stops the wait for a key")
	m.ctl.rebind("jump", KEY_F, false); check(m.ctl.code("jump", 0) == KEY_F and m.ctl.code("kick", 1) != KEY_F, "one key, one job"); m.ctl.rebind("fwd", KEY_UP, false); key(KEY_UP, true); await frame(2); check(m.ctl.look().length() < .01 and m.ctl.move().y < -.5, "an arrow for walking does not turn the camera"); key(KEY_UP, false); m.ctl.reset_binds(); await frame(2); key(KEY_UP, true); await frame(2); check(m.ctl.look().length() > .5, "and does again when all is put back"); key(KEY_UP, false); await frame(3)
	# saves
	var good := Game.S.duplicate(true); Game.S.awake = ["marrow"]; Game.S.sparks = ["valley/1"]; Game.S.at = ["stone", 3]; Game.S.times = {"run0": 31.5}; Game.S.ghosts = {"run0": [1.0, 2.0, 3.0]}
	Game.ghost_text = ""
	for i in 2: Game.dirty = true; Game.save_game()
	var texts := {"empty": "", "cut off": FileAccess.get_file_as_string(Game.SAVE).left(120), "a list": "[1,2]", "odd version": '{"v":"x"}', "not text": "\u0001\u0002{{"}
	for k in texts:
		_file(Game.SAVE, texts[k]); Game.S = Game.FRESH.duplicate(true); Game.load_game(); check(Game.is_awake("marrow") and Game.S.sparks.size() == 1 and Game.S.ghosts.run0 == [1.0, 2.0, 3.0], "a save that is %s: the copy is used" % k)
		Game.dirty = true; Game.save_game(); _file(Game.SAVE, ""); Game.S = Game.FRESH.duplicate(true); Game.load_game(); check(Game.is_awake("marrow"), "   and is still good afterwards"); Game.dirty = true; Game.save_game()
	_file(Game.SAVE, '{"v":1,"awake":["marrow",3,"bob","marrow"],"at":[4,null],"sparks":[1,"valley/2"],"paints":["a",1],"times":{"run0":"x","run1":3},"ghosts":{"run0":7,"run1":["q"]},"paint":99,"played":"no","later":5}'); Game.S = Game.FRESH.duplicate(true); Game.load_game()
	check(Game.S.awake == ["marrow"] and Game.S.at == [] and Game.S.sparks == ["valley/2"] and Game.S.paints == [1] and Game.S.times.size() == 1 and Game.S.ghosts.is_empty(), "nonsense in a save is left out: %s" % Game.S); m.apply_paint(); check(m.runs.golds() >= 0, "and does no harm")
	_file(Game.CFG, "[options]\nquality=7\nwindow=9\ntext=50\nfov=\"wide\"\nkeys={\"jump\": 70, \"kick\": [1], \"dance\": 3}\npads={\"jump\": \"x\", \"use\": 900}\n"); Game.load_options(); check(Game.set_.keys == {"jump": 70} and Game.set_.pads == {}, "only buttons that are buttons"); m.ctl.bind(); check(Game.set_.quality == 3 and Game.set_.window == 2 and Game.set_.text == 1.4 and Game.set_.fov == 68.0, "options out of range are brought back"); m.gfx.apply(); m.ctl.reset_binds(); Game.set_.text = 1.0; Game.S = good
	for f in [Game.SAVE, "user://journey.bak", Game.CFG]: DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	Game.testing = true
	# a scene takes Burr off the rope, and a run ends where a springboard throws
	Game.S.awake = ["marrow", "thresher"]; m.apply_gifts(); p.rope = m.yard.posts[3].hook; p.haul = false; p.gliding = true; p.frozen = true; await secs(.1); check(p.rope == null and not p.gliding, "no rope and no sail while a scene has Burr"); p.frozen = false
	m.runs.begin(0); await secs(3.3); check(m.runs.on == 0 and not p.frozen, "a run"); m.yard._throw(m.yard.boards[0], p); check(p.frozen and m.runs.on < 0, "the springboard ends it and keeps hold of Burr"); await secs(8.0); check(not p.frozen and m.yard.fly.is_empty(), "until it lands")
	m.rest.sitting = true; check(m.travel_spots().is_empty() and m.busy(), "nobody travels away from the chair"); m.rest.sitting = false
	m.hinted.clear(); m.hud.hint_id = ""; m.hud.hint_t = 0.0; m.hud.queue.clear(); m.hint("jump", 5.0); m.hint("water", 5.0); m.hud.cinema(true); check(m.hinted.has("jump") and not m.hinted.has("water"), "a lesson nobody saw is said again"); m.hud.cinema(false)
	Game.set_.roll_toggle = true; m.hud.say_hint("drive"); check(m.hud.hint.get_child(0) is Label and m.hud.hint.get_child(0).text == "Press", "press, not hold, for who chose that"); Game.set_.roll_toggle = false; Game.S.awake = []; m.apply_gifts()
	# a waking cut short, begun as a wheel
	var l: Level = m.levels.marrow; for c in l.clamps: c.hits = 3; l._snap(c, p.global_position)
	var ht: Transform3D = l.world_at(l.heart.g, l.heart.t); p.ctl.fake = {"roll": 1.0}; p.put(ht.origin + ht.basis.z * 2.6 + Vector3.UP * .8, -ht.basis.z, l.heart.g.hull); for i in 3: await tick()
	m.runs.on = 0; m.runs.hoops.clear(); l.wake()
	check(m.runs.on < 0 and l.waking, "a waking ends a run"); check(not p.run_shape.disabled and p.wheel_shape.disabled, "Burr is on its legs, not only drawn so"); check(m.travel_spots().is_empty(), "no travelling away"); p.ctl.fake = {"jump": 1.0}
	await secs(4.5); check(not l.waking and Game.is_awake("marrow"), "cut short"); p.ctl.fake = {}; await secs(3.0); var at: Vector3 = l.heart.g.hull.now.affine_inverse() * p.global_position; var h0: Vector3 = l.heart.t.origin; check(p.ride and p.ride.giant == l.first and at.distance_to(h0) < 5.0, "Burr still stands by the heart (%.1f m)" % at.distance_to(h0))
	# back to a lamp high up must not count as a climb
	p.put(m.ground(0, 700, 1.0)); await secs(1.0); m.runs.climb = ""; p.set_perch(l.world_at(l.heart.g, l.heart.t) * Transform3D(Basis.IDENTITY, Vector3(0, .5, 6)), l.heart.g.hull); p.go_perch(); await secs(1.0); check(m.runs.climb == "", "going back to a lamp starts no climb")
	# out of the world, not a number, under the risen lake
	p.set_perch(Transform3D(Basis.IDENTITY, m.ground(0, 700, 1.0)), null); p.put(Vector3(2047, 900, 0)); await secs(.3); check(p.global_position.x < 100, "the edge of the world"); p.vel = Vector3.ONE * NAN; await secs(.3); check(p.global_position.is_finite() and p.vel.is_finite(), "not a number")
	check(Game.world.depth(Vector3(Game.world.start.x, 0, Game.world.start.y)) < 0.0, "the beginning is dry")
	Game.world.set_lake(30.0); var low := Vector3.ZERO; for i in 4000: var q := Vector3(randf_range(-900, 400), 0, randf_range(-800, 1900)); if Game.world.depth(q) > 5.0: low = m.ground(q.x, q.z, .6); break
	p.dry = low; p.put(low); await secs(2.0); check(Game.world.depth(p.global_position) < 0.0, "a dry place that the lake has covered is not used")
	await m.travel({"stone": 2, "at": Vector3.ZERO, "name": ""}); await secs(.5); check(not p.frozen and not m.going, "travel")
	# the speed report counts what it is told
	var ga: Gauge = m.gauge; ga.places.clear(); ga.hitches.clear(); for i in 990: ga.note("The valley", 10.0, 5.0, 2.0)
	for i in 10: ga.note("The valley", 80.0 + i, 5.0, 2.0)
	var gq: Dictionary = ga.places["The valley"]; var said := ga.text(); print(said)
	check(gq.n == 1000 and Gauge.slowest(gq.holes, 1000) >= 80.0 and Gauge.slowest(gq.holes, 1000) < 81.5 and ga.hitches.size() == 10 and ga.hitches[0].ms == 89.0 and "Longest hitches" in said and not OS.get_user_data_dir() in said, "the speed report"); ga.places.clear(); ga.hitches.clear()
	Game.S.ghosts = {}; for i in 10: Game.S.ghosts["run%d" % i] = range(3000).map(func(k): return snappedf(k * 1.37, .01))
	Game.ghost_text = ""; Game._text(); var t0 := Time.get_ticks_usec(); Game._text(); print("  a save with ten ghosts: %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0)); Game.S.ghosts = {}
	t0 = Time.get_ticks_usec(); for i in 200: m.valley._process(.01)
	print("  turning sparks: %.3f ms" % ((Time.get_ticks_usec() - t0) / 200000.0)); t0 = Time.get_ticks_usec(); for i in 200: m.hud._process(.0); m._teach(); m.goals()
	print("  hud, hints, marks: %.3f ms" % ((Time.get_ticks_usec() - t0) / 200000.0))
func _file(path: String, text: String) -> void: var f := FileAccess.open(path, FileAccess.WRITE); f.store_string(text); f.close()
