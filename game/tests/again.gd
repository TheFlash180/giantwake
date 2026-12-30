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
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.SAVE)); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://journey.bak")); Game.testing = false; m.restart(); m.restart(); await fresh(); var count := []
	m.menu.open("options"); await secs(.2); m.menu.back(); await secs(3.0); check(not get_tree().paused and m.hud.black.modulate.a < .01, "options at once, and the title is clear after it"); await start()
	for i in 3:
		Game.S.played = 60.0; Game.S.awake = ["marrow", "thresher", "heron", "wether"] if i else []; m.apply_gifts(); m.pl.wheel = false
		match i:
			0: m.runs.begin(0); await secs(1.0)
			1: m.ctl.fake = {"jump": 1.0}; m.levels.marrow.waking = false; m._notification(NOTIFICATION_APPLICATION_FOCUS_OUT); check(get_tree().paused, "another window: the game waits"); await secs(.2); m.menu.close()
			2: m.travel({"stone": 1}); await tick(); m._notification(NOTIFICATION_APPLICATION_FOCUS_OUT); await secs(1.0); m.menu.close(); await secs(2.0); check(not p.frozen and not m.going and m.hud.black.modulate.a < .1, "a pause while travelling")
		m.menu.open("pause"); await secs(.2); m.restart(); await fresh(); await secs(2.6); count.append([int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), int(OS.get_static_memory_usage() / 1048576)]); check(not m.menu.stack.size() and m.menu.page == "title", "title again"); await start()
	print("  things, nodes, orphans, MB: ", count); check(count[2][1] - count[1][1] < 40 and count[2][0] - count[1][0] < 400, "nothing is left behind")
	Game.S.awake = Game.ORDER.duplicate(); m.finale.begin(); await secs(1.5); m.restart(); await fresh(); check(not m.finale.on, "leaving while the Round begins"); await start(); m.finale.call_all(); await secs(3.0); m.menu.open("pause"); await secs(7.0); m.menu.close(); check(not m.finale.on, "the Round waits while the game is paused"); check(await until(func(): return m.finale.on), "and comes"); m.finale.begin(); m.menu.open("map"); await secs(.3); m.menu.close(); check(await until(func(): return not p.frozen), "one road"); check(m.travel_spots().is_empty(), "no leaving by the map"); await secs(1.0); check(m.finale.gates.size() == m.finale.walkers.size() + 1, "%d hoops" % m.finale.gates.size()); check(m.weather.force_k == 1.0, "under its own sky")
	Game.testing = true; m.finale._end(); await secs(1.0); check(m.phase == "end", "the end"); Game.testing = false; m.restart(); await fresh(); check(Game.S.ended, "and back at the title"); await start()
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Game.SAVE)); DirAccess.remove_absolute(ProjectSettings.globalize_path("user://journey.bak"))
