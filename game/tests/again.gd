extends "res://tests/base.gd"
## The real way round, as a player goes: title, options, begin, play, a waking, leave, begin again. Nothing may stay behind, and nothing may stop.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Game.opts.erase("test"); await get_tree().process_frame; reparent(get_tree().root); m = Game.main; await run(); print("RESULT ", "FAIL %d" % fails if fails else "ok"); get_tree().quit(1 if fails else 0)
func until(f: Callable, limit := 40.0) -> bool:
	var t := 0.0
	while t < limit:
		if f.call(): return true
		await get_tree().process_frame; t += get_process_delta_time()
	return false
func fresh() -> void:
	var old := Game.main.get_instance_id(); await until(func(): return not is_instance_id_valid(old)); await until(func(): return is_instance_valid(Game.main) and Game.main.phase == "title"); m = Game.main; p = Game.player
func start() -> void:
	m.begin(); check(await until(func(): return m.phase == "play"), "begins"); await secs(1.0); check(not p.frozen and not m.cam.held.is_valid() and m.hud.black.modulate.a < .5, "Burr can move, the picture is clear")
func run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.SAVE)); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://journey.bak")); Game.testing = false; Game.set_.slot = 1; m.restart(); m.restart(); await fresh(); var count := []
	m.menu.open("options"); await secs(.2); m.menu.back(); await secs(3.0); check(not get_tree().paused and m.hud.black.modulate.a < .01, "options at once, and the title is clear after it"); await start()
	for i in 3:
		Game.S.played = 60.0; Game.S.awake = ["marrow", "thresher", "heron", "wether"] if i else []; m.apply_gifts(); m.pl.wheel = false
		match i:
			0: m.runs.begin(0); await secs(1.0)
			1: m.ctl.fake = {"jump": 1.0}; m.levels.marrow.waking = false; m._notification(NOTIFICATION_APPLICATION_FOCUS_OUT); check(get_tree().paused, "another window: the game waits"); await secs(.2); m.menu.close()
			2: m.travel({"stone": 1}); await tick(); m._notification(NOTIFICATION_APPLICATION_FOCUS_OUT); await secs(1.0); m.menu.close(); await secs(2.0); check(not p.frozen and not m.going and m.hud.black.modulate.a < .1, "a pause while travelling")
		m.menu.open("pause"); await secs(.2); m.restart(); await fresh(); await secs(2.6); count.append([int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), int(OS.get_static_memory_usage() / 1048576)]); check(not m.menu.stack.size() and m.menu.page == "title", "title again"); await start()
	print("  things, nodes, orphans, MB: ", count); check(count[2][1] - count[1][1] < 40 and count[2][0] - count[1][0] < 400, "nothing is left behind")
	# rest at a lamp on a giant, then at a waystone: Leave to title, Continue, and Burr is there
	for where in ["lamp", "stone"]:
		if where == "lamp": var l: Level = m.levels.marrow; var q: Dictionary = l.perches[1]; p.put(l.world_at(q.g, q.t).origin + Vector3.UP * .6, Vector3.ZERO, q.g.hull); await until(func(): return Game.S.at == ["marrow", q.key], 6.0)
		else: var s: Dictionary = m.valley.stones[3]; p.put(s.at + s.f * 2.0 + Vector3.UP * .8, -s.f); await secs(.8); m.ctl.fake = {"use!": true, "use": 1.0}; await until(func(): return Game.S.at == ["stone", 3], 4.0); m.ctl.fake = {}
		var at: Array = Game.S.at.duplicate(); check(at.size() == 2 and (at[0] == "stone") == (where == "stone"), "rests at a %s: %s" % [where, at]); m.menu.open("pause"); await secs(.2)
		for b in m.menu.body.find_children("*", "Button", true, false): if b.text == "Leave to title": b.pressed.emit(); break
		await fresh(); check(str(Game.S.at[0]) == str(at[0]) and (int(Game.S.at[1]) == 3 if where == "stone" else Game.S.at[1] == at[1]), "the save knows it: %s" % [Game.S.at]); await start()
		var to := Vector3.INF
		if where == "stone": to = m.valley.stones[3].at
		else: for q in m.levels.marrow.perches: if q.key == at[1]: to = m.levels.marrow.world_at(q.g, q.t).origin
		check(p.global_position.distance_to(to) < 6.0, "and Burr stands there again: %.1f m from it" % p.global_position.distance_to(to))
	Game.S.awake = Game.ORDER.duplicate(); m.finale.begin(); await secs(1.5); m.restart(); await fresh(); check(not m.finale.on, "leaving while the Round begins"); await start(); m.finale.call_all(); await secs(3.0); m.menu.open("pause"); await secs(7.0); m.menu.close(); check(not m.finale.on, "the Round waits while the game is paused"); check(await until(func(): return m.finale.on), "and comes"); m.finale.begin(); m.menu.open("map"); await secs(.3); m.menu.close(); check(await until(func(): return not p.frozen), "one road"); check(m.travel_spots().is_empty(), "no leaving by the map"); await secs(1.0); check(m.finale.gates.size() == m.finale.walkers.size() + 1 + Finale.LIGHTS.size(), "%d hoops" % m.finale.gates.size()); check(m.weather.force_k == 1.0, "under its own sky")
	Game.testing = true; m.finale._end(); await secs(1.0); check(m.phase == "end", "the end"); Game.testing = false; m.restart(); await fresh(); check(Game.S.ended, "and back at the title"); await start()
	# three journeys
	Game.S = Game.FRESH.duplicate(true); Game.S.played = 100.0; Game.S.awake = ["marrow"]; Game.dirty = true; m.restart(); await fresh(); m.menu._build(); check(not names().has("Journeys"), "one journey: nothing to choose"); m.menu._fresh(); await into(); check(Game.set_.slot == 2 and Game.S.awake.is_empty(), "a new journey goes into the second place"); Game.S.played = 70.0; Game.dirty = true
	m.restart(); await fresh(); m.menu._build(); check(names().has("Journeys") and Game.tell(1).begins_with("1 of 5") and Game.tell(3) == "", "the title offers them: " + Game.tell(1)); m.menu.open("journeys"); await secs(.2); m.menu._go(1); await into(); check(Game.set_.slot == 1 and Game.is_awake("marrow"), "back in the first, as it was")
	Game.set_.slot = 2; Game.load_options(); check(Game.set_.slot == 1, "the choice is remembered"); m.restart(); await fresh(); m.menu._go(3); await into(); Game.S.played = 80.0; Game.S.awake = ["marrow", "heron"]; Game.S.times = {"run0": 30.0}; Game.dirty = true; m.restart(); await fresh(); m.menu._fresh(); check(m.menu.page == "room", "all in use: one has to make room"); m.menu.again_ = 3; m.menu.open("sure"); await secs(.2); check(names().has("Yes, begin again"), "asked first")
	for b in m.menu.body.find_children("*", "Button", true, false): if b.text == "Yes, begin again": b.pressed.emit(); break
	await into(); check(Game.set_.slot == 3 and Game.S.awake.is_empty() and Game.S.times.run0 == 30.0 and Game.tell(1).begins_with("1 of 5") and Game.tell(2) != "", "only that one is gone, its times stay")
	for f in DirAccess.get_files_at("user://"): if f.begins_with("journey"): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))
func names() -> Array: return m.menu.body.find_children("*", "Button", true, false).map(func(b): return b.text)
func into() -> void: var old := Game.main.get_instance_id(); await until(func(): return not is_instance_id_valid(old)); await until(func(): return is_instance_valid(Game.main) and Game.main.phase in ["intro", "play"]); m = Game.main; p = Game.player; m.ctl.fake = {"jump": 1.0}; await until(func(): return m.phase == "play"); m.ctl.fake = {}
