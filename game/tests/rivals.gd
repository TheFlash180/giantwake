extends "res://tests/base.gd"
## A friend's rides: written, sent on, read again, ridden against; and files that are broken or made to do harm are left out.
func put(n: String, t: String) -> void: var f := FileAccess.open(Rivals.DIR + n, FileAccess.WRITE); f.store_string(t); f.close()
func tidy() -> void:
	var d := DirAccess.open(Rivals.DIR)
	if d: for n in d.get_files(): d.remove(n)
func ride(i: int, tm: float) -> Array:
	var r: Dictionary = m.runs.list[i]; var c := Curve3D.new(); for q in r.pts: c.add_point(q + Vector3.UP)
	var o := []; var n := int(tm * 10.0) + 1; for k in n: var q := c.sample_baked(c.get_baked_length() * k / (n - 1)); o.append_array([snappedf(q.x, .01), snappedf(q.y, .01), snappedf(q.z, .01)])
	return o
func run() -> void:
	tidy(); m.runs.rivals.read(); m.weather.set_process(false); var R: Runs = m.runs; var v: Rivals = R.rivals; check(v.friends.is_empty() and v.ahead(0, 0.0).is_empty(), "nobody yet"); check(not v.write(), "nothing to send before a first ride")
	Game.S.times.run0 = 40.0; Game.S.ghosts.run0 = ride(0, 40.0); check(v.write() and FileAccess.file_exists(Rivals.DIR + Rivals.MINE), "my file is written")
	var mine := FileAccess.get_file_as_string(Rivals.DIR + Rivals.MINE); v.read(); check(v.friends.is_empty(), "my own file is no friend"); check(not "/home" in mine and mine.length() < 60000, "it holds rides and nothing else: %d letters" % mine.length())
	put("Thabo.json", mine); var name_: String = Story.RUNS[0][0]
	put("Ann.JSON", JSON.stringify({"rides": {name_: [35.0, ride(0, 35.0)], "No such run": [3.0, []], Story.RUNS[2][0]: [60.0, ride(2, 60.0)]}})); put("Bo.json", JSON.stringify({"rides": {name_: [30.0, ride(0, 30.0)]}}))
	var far := ride(0, 30.0); far[4] = 1e30
	var bad := {"empty": "", "text": "hello", "half": mine.left(300), "list": "[1,2]", "no rides": "{\"rides\":7}", "word": JSON.stringify({"rides": {name_: ["x", ride(0, 30.0)]}}), "far": JSON.stringify({"rides": {name_: [30.0, far]}}),
		"too fast": JSON.stringify({"rides": {name_: [2.0, ride(0, 2.0)]}}), "wrong run": JSON.stringify({"rides": {name_: [30.0, ride(2, 30.0)]}}), "lies": JSON.stringify({"rides": {name_: [12.0, ride(0, 30.0)]}}), "huge": "[" + "1,".repeat(1600000) + "1]"}
	for k in bad: put(k + ".json", bad[k])
	put("notes.txt", "x"); v.read(); check(v.friends.map(func(f): return f.name) == ["Ann", "Bo", "Thabo"], "three friends: %s" % [v.friends.map(func(f): return f.name)]); check(v.refused.size() == bad.size(), "%d of %d broken files are refused: %s" % [v.refused.size(), bad.size(), v.refused])
	check(v.ahead(0, 0.0).name == "Thabo" and v.ahead(0, 38.0).name == "Ann" and v.ahead(0, 33.0).name == "Bo" and v.ahead(0, 29.0).name == "Bo" and v.ahead(1, 9.0).is_empty(), "the one just ahead rides along"); check(Rivals._clean("  a\tb\n" + "x".repeat(40)).length() <= 18, "a long name is cut")
	Game.S.times.run0 = 33.0; Game.S.ghosts.run0 = ride(0, 33.0); R.begin(0); check(R.rival.name == "Bo" and R.rival_node.visible and R.ghost_node.visible and "Bo" in m.hud.split_l.text, "he stands beside you: " + m.hud.split_l.text)
	await secs(5.0); var a := R.rival_node.global_position; var g := R.ghost_node.global_position; check(a.distance_to(R.list[0].pts[0]) > 15.0 and a.distance_to(g) > 1.5, "he rides, and is ahead of you: %.1f m" % a.distance_to(g)); check(R.rival_tag.visible and R.rival_tag.text == "Bo", "his name is over him")
	for k in range(1, R.list[0].pts.size()): R.next = k; p.put(R.list[0].pts[k] + Vector3.UP, R.list[0].dirs[k]); await get_tree().physics_frame; await get_tree().physics_frame
	check(R.on < 0 and not R.rival_node.visible and "Ahead of Bo" in m.hud.split_l.text, "won: " + m.hud.split_l.text); R.begin(2); check(R.rival.name == "Ann", "another run, another friend"); R.stop(); check(not R.rival_node.visible and not R.rival_tag.visible and m.hud.split_l.text == "", "given up"); tidy()
