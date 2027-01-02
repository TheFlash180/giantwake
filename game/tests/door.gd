extends "res://tests/again.gd"
## From the first screen into the test rooms of the second world by the menu, out of them by the pause menu, and the journey is as it was.
func press(text: String) -> bool:
	for b in m.menu.body.find_children("*", "Button", true, false): if b.text == text: b.pressed.emit(); return true
	return false
func run() -> void:
	if FileAccess.file_exists(Works.KEPT): DirAccess.remove_absolute(Works.KEPT)
	Game.testing = false; Game.set_.slot = 1; Game.S = Game.FRESH.duplicate(true); Game.S.played = 400.0; Game.S.awake = ["marrow", "heron"]; Game.dirty = true; Game.save_game(); m.restart(); await fresh(); check(Game.S.awake == ["marrow", "heron"], "a journey is kept")
	for i in 2:
		m.menu.open("options"); m.menu.tab = 2; m.menu._build(); await secs(.2); var old := Game.main.get_instance_id(); check(press("Second world: a first try"), "the button is there"); await until(func(): return not is_instance_id_valid(old))
		check(await until(func(): return is_instance_valid(Game.main) and Game.main is Works and Game.main.phase == "play"), "in the test rooms"); m = Game.main; p = Game.player; await secs(2.0); check(p.grounded and m.hud.black.modulate.a < .1, "Burr stands there, the picture is clear"); check(FileAccess.file_exists("res://scenes/works.tscn") or ResourceLoader.exists("res://scenes/works.tscn"), "the scene is packed")
		Game.S.played = 9999.0; Game.dirty = true; Game.save_game(); m.menu.open("pause"); await secs(.3); check(press("Leave to title"), "the way back is there"); await fresh(); check(Game.place == "valley" and not m is Works and Game.S.awake == ["marrow", "heron"] and Game.S.played < 500.0, "back, and the journey is as it was")
	# what was done there is still done the next time, and can be begun again
	for i in 3:
		m.menu.open("options"); m.menu.tab = 2; m.menu._build(); await secs(.2); var old := Game.main.get_instance_id(); press("Second world: a first try"); await until(func(): return not is_instance_id_valid(old)); await until(func(): return is_instance_valid(Game.main) and Game.main is Works and Game.main.phase == "play"); m = Game.main; p = Game.player; var w: Works = m; await secs(1.5)
		if i == 0: w.solve("two"); p.put(w.lamps[5][0].origin + Vector3.UP, Vector3.FORWARD); await secs(1.5); check(w.at_lamp == 5, "at the sixth lamp")
		elif i == 1:
			check(w.solved.has("two") and w.gates["two"].k > .99 and p.global_position.distance_to(w.lamps[5][0].origin) < 2.5, "there again, and the door is still open"); old = m.get_instance_id(); m.menu.open("pause"); await secs(.3); check(press("Begin the rooms again"), "begin again is there")
			await until(func(): return not is_instance_id_valid(old)); await until(func(): return is_instance_valid(Game.main) and Game.main.phase == "play"); m = Game.main; p = Game.player; w = m; await secs(1.0); check(w.solved.is_empty() and p.global_position.z > -2.0, "from the start")
			var f := FileAccess.open(Works.KEPT, FileAccess.WRITE); f.store_string("{\"v\": 1, \"hubs\": [1, \"x"); f.close()
		else: check(w.solved.is_empty() and p.global_position.z > -2.0 and p.grounded, "a broken file is no trouble")
		Game.testing = i == 1; m.restart(); await fresh(); Game.testing = false      # the broken file is not to be written over on the way out
	await start(); check(m.levels.size() > 0, "and it goes on")
