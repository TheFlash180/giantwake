extends "res://tests/again.gd"
## From the first screen into the test rooms of the second world by the menu, out of them by the pause menu, and the journey is as it was.
func press(text: String) -> bool:
	for b in m.menu.body.find_children("*", "Button", true, false): if b.text == text: b.pressed.emit(); return true
	return false
func run() -> void:
	Game.testing = false; Game.set_.slot = 1; Game.S = Game.FRESH.duplicate(true); Game.S.played = 400.0; Game.S.awake = ["marrow", "heron"]; Game.dirty = true; Game.save_game(); m.restart(); await fresh(); check(Game.S.awake == ["marrow", "heron"], "a journey is kept")
	for i in 2:
		m.menu.open("options"); m.menu.tab = 2; m.menu._build(); await secs(.2); var old := Game.main.get_instance_id(); check(press("Second world: a first try"), "the button is there"); await until(func(): return not is_instance_id_valid(old))
		check(await until(func(): return is_instance_valid(Game.main) and Game.main is Works and Game.main.phase == "play"), "in the test rooms"); m = Game.main; p = Game.player; await secs(2.0); check(p.grounded and m.hud.black.modulate.a < .1, "Burr stands there, the picture is clear"); check(FileAccess.file_exists("res://scenes/works.tscn") or ResourceLoader.exists("res://scenes/works.tscn"), "the scene is packed")
		Game.S.played = 9999.0; Game.dirty = true; Game.save_game(); m.menu.open("pause"); await secs(.3); check(press("Leave to title"), "the way back is there"); await fresh(); check(Game.place == "valley" and not m is Works and Game.S.awake == ["marrow", "heron"] and Game.S.played < 500.0, "back, and the journey is as it was")
	await start(); check(m.levels.size() > 0, "and it goes on")
