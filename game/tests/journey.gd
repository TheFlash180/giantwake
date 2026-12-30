extends "res://tests/level.gd"
## The whole game in one go, as it is played: an empty save, the first scene, five giants one after another, the Round, the ending, and what is left after it.
## Nothing of the game is skipped, only the rides from place to place. --from=heron begins there with a save as it would be; --to=heron stops before it. All of it: T=1500 tools/test.sh journey
const STAGES := ["marrow", "thresher", "heron", "wether", "widow", "round", "after"]
class Ear extends Logger:      # every fault in the log counts
	var heard := []
	func _log_error(_f: String, file: String, line: int, code: String, why: String, _e: bool, kind: int, _b: Array[ScriptBacktrace]) -> void: if heard.size() < 40: heard.append("%s %s (%s:%d)" % ["warning" if kind == 1 else "error", why if why else code, file.get_file(), line])
var ear := Ear.new()
var said := 0
var stage := ""
var slow := []                 # the longest pictures of this stage: [ms, where]
var last_us := 0
var table := []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; Game.opts.erase("test"); OS.add_logger(ear); await get_tree().process_frame; reparent(get_tree().root); m = Game.main; await run(); OS.remove_logger(ear)
	print("RESULT ", "FAIL %d" % fails if fails else "ok"); get_tree().quit(1 if fails else 0)
func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec()
	if last_us and is_instance_valid(m): slow.append([(now - last_us) / 1000.0, "%s %.1f%s" % [m.phase, m.clock, " waking" if m.phase == "play" and m.levels.values().any(func(l): return l.waking) else ""]]); slow.sort_custom(func(a, b): return a[0] > b[0]); slow.resize(mini(slow.size(), 3))
	last_us = now
func until(f: Callable, limit := 40.0) -> bool:
	var t := 0.0
	while t < limit:
		if f.call(): return true
		await get_tree().process_frame; t += get_process_delta_time()
	return false
func wipe() -> void: for f in DirAccess.get_files_at("user://"): if f.begins_with("journey"): DirAccess.remove_absolute(ProjectSettings.globalize_path("user://" + f))

## to the title and in again, as the menus do it
func to_title() -> void:
	var old := Game.main.get_instance_id(); m.menu.open("pause"); await secs(.2); m.restart(); await fresh(old)
func fresh(old: int) -> void:
	check(await until(func(): return not is_instance_id_valid(old), 20.0) and await until(func(): return is_instance_valid(Game.main) and Game.main.phase == "title"), "the title"); m = Game.main; p = Game.player; await secs(1.0)
func go_on() -> void:
	m.begin(); check(await until(func(): return m.phase == "play"), "carries on"); await secs(1.2); check(not p.frozen and not m.cam.held.is_valid() and m.hud.black.modulate.a < .5 and not m.hud.cine, "Burr can move, the picture is clear")

func mark() -> void:
	table.append([stage, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_COUNT)), int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)), OS.get_static_memory_usage() / 1048576.0, slow.duplicate()]); var q: Array = table[-1]
	print("  [%s] nodes %d, things %d, resources %d, orphans %d, %.1f MB, longest pictures %s" % [q[0], q[1], q[2], q[3], q[4], q[5], ", ".join(slow.map(func(a): return "%.0f ms (%s)" % a))]); slow.clear(); last_us = 0
	var new := ear.heard.slice(said); said = ear.heard.size(); check(new.is_empty(), "a clean log" if new.is_empty() else "in the log: " + "; ".join(new))

func run() -> void:
	wipe(); Game.testing = false; Game.set_.slot = 1; Game.S = Game.FRESH.duplicate(true); var from := maxi(0, STAGES.find(Game.opt("from", "marrow"))); var to := STAGES.find(Game.opt("to", "")); if to < 0: to = STAGES.size()
	if from:      # as the save would be there
		Game.S.awake = Game.ORDER.slice(0, mini(from, 5)); Game.S.met = Game.S.awake.duplicate(); Game.S.played = 600.0 * from; Game.S.at = [Game.ORDER[mini(from, 5) - 1], ""]; Game.S.stones = ["stone0"]; Game.S.ended = from == 6; Game.dirty = true
		for k in m.levels[Game.S.at[0]].perches: Game.S.at[1] = k.key; break
	var old := Game.main.get_instance_id(); m.restart(); await fresh(old)
	if from and from < 6: await go_on()
	if from == 5: m.finale.call_all()      # as the fifth waking does
	for i in range(from, to):
		stage = STAGES[i]; print(" ", stage); slow.clear(); last_us = 0
		if i < 5: await _giant(stage)
		elif i == 5: await _round()
		else: await _after()
		mark()
	var a: Array = table[0]; var b: Array = table[-1]; if table.size() > 2: check(b[1] - a[1] < 400 and b[4] <= a[4] + 2 and b[5] - a[5] < 60.0, "nothing piles up: %+d nodes, %+d things, %+.1f MB" % [b[1] - a[1], b[2] - a[2], b[5] - a[5]])
	wipe()

func flat(a: Vector3, b: Vector3) -> float: return Vector2(a.x - b.x, a.z - b.z).length()
func near_mark(at: Vector3, r: float) -> bool: return m.goals().any(func(q): return flat(q.at, at) < r)

func _giant(id: String) -> void:
	var l: Level = m.levels[id]; var g: Giant = l.first; var n := Game.ORDER.find(id); var name_ := id.capitalize()
	if n == 0:
		m.begin(); check(await until(func(): return m.phase == "intro"), "a new journey begins"); await secs(3.0); check(m.goals().is_empty() and p.frozen, "the first scene runs"); var c0: float = m.clock
		check(await until(func(): return m.phase == "play", 60.0), "to its end, %.0f s" % (m.clock - c0)); await secs(1.0); check(not p.frozen and not p.wheel and p.grounded and m.hud.hint_id == "move", "Burr stands there, and is told how to move"); check(m.goal_text() == "Find Marrow, the first giant" and m.goals().size() >= 1, "sent to Marrow: " + m.goal_text())
	check(near_mark(g.pos, 100.0), "%s is marked" % name_); check(m.goals().filter(func(q): return not q.has("col")).size() == (1 if n == 0 or n == 4 else 4 - n), "and only what can be woken: %d" % m.goals().size())
	# to its feet
	var away := g.pos + Vector3(sin(n * 1.3), 0, cos(n * 1.3)) * 120.0
	for k in 12: away = g.pos + Vector3(sin(n * 1.3 + k * .5), 0, cos(n * 1.3 + k * .5)) * 120.0; if Game.world.height(away.x, away.z) > Game.world.water_y + 1.0: break
	p.put(m.ground(away.x, away.z, 1.0), g.pos - away); await secs(1.5); check(id in Game.S.met, "seen for the first time"); check(near_mark(g.pos, 90.0), "a foot is marked")
	check(m.goal_text().begins_with("Climb %s" % name_) and m.goal_text().ends_with("%d left" % l.clamps.size()), m.goal_text())
	# the first lamp
	var q: Dictionary = l.perches[0]; var t := l.world_at(q.g, q.t); p.put(t.origin + Vector3.UP * 1.2, -t.basis.z, q.g.hull); await secs(1.0); check(p.perch_key == q.key and Game.S.at == [id, q.key], "the first lamp is lit"); check(m.goals().size() == l.clamps.size() and m.goals().all(func(a): return a.has("col")), "the clamps are marked")
	for i in l.clamps.size():
		var c: Clamp = l.clamps[i]; await _free(l, c, c.kind); check(c.key in Game.S.clamps and c.node == null, "   it is off"); await secs(.5)
		if i == 0:      # a long fall, and back
			if p.perch_on == null: await _lamp(l)
			p.put(p.global_position + g.global_basis.x * 90.0 + Vector3.UP * 30.0); await secs(3.0); p.ctl.fake = {"recall!": true}; await secs(1.0); check(p.ride != null and p.ride.giant in l.bodies, "after a fall, back to the lamp")
		if i == 1 and n in [0, 3]:      # enough for tonight
			await _lamp(l); await to_title(); await go_on(); l = m.levels[id]; g = l.first; check(l.left() == l.clamps.size() - 2 and p.ride and p.ride.giant in l.bodies, "the next evening: on the same giant, %d clamps left" % l.left()); check(m.goal_text().ends_with("%d left" % l.left()), m.goal_text())
		if i == 1 and n == 1: m.menu.open("pause"); await secs(1.0); check(get_tree().paused, "a pause"); m.menu.close(); await secs(.3); check(not get_tree().paused, "and on")
	check(l.left() == 0 and l.gate.open and m.goal_text() == "Wake the heart of %s" % name_, m.goal_text()); await _lamp(l); check(m.goals().size() == 1 and m.goals()[0].has("fill"), "the heart is marked")
	# in, and wake it
	var ht: Transform3D; for k in 3: var gt := l.world_at(l.gate.g, l.gate.t); p.put(gt.origin + gt.basis.z * 3.0 + Vector3.UP, -gt.basis.z, l.gate.g.hull); await secs(1.2 if k < 2 else .5)
	for i in 500:
		ht = l.world_at(l.heart.g, l.heart.t); var d := (ht.origin - p.global_position).slide(Vector3.UP); if d.length() < 3.0: break
		p.ctl.fake = {"wish": d.normalized()}; await tick()
	p.ctl.fake = {"use!": true}; await secs(.3); p.ctl.fake = {}; check(l.waking and p.frozen and m.hud.cine, "the waking begins"); m.menu.open("map"); await secs(.5); m.menu.close(); var c1: float = l.wt
	check(await until(func(): return not l.waking, 40.0), "and runs to its end, %.0f s" % (l.wt - c1)); await secs(.5); check(Game.is_awake(id) and g.rise == 1.0 and not p.frozen and not m.cam.held.is_valid() and p.ride and p.ride.giant in l.bodies, "awake, with Burr on it"); check(FileAccess.get_file_as_string(Game.SAVE).contains('"%s"' % id), "and saved")
	if n == 4: check(m.goals().is_empty() or near_mark(p.global_position, 4000.0), "all five"); return
	await secs(9.5); check(m.goal_text() == ("Climb into the snow and wake Widow" if n == 3 else "Wake the giants, in any order: %d still sleep" % (4 - n)), "next: " + m.goal_text()); await _gift(n); await _between(n)

func _lamp(l: Level) -> void: var q: Dictionary = l.perches[0]; p.perch_key = ""; var t := l.world_at(q.g, q.t); p.put(t.origin + Vector3.UP * 1.2, -t.basis.z, q.g.hull); await secs(1.0)

## what was given really works
func _gift(n: int) -> void:
	match n:
		0:
			var h: Node3D = m.yard.posts[6].hook; var o := h.global_position; p.put(o + Vector3(0, -9, 6), Vector3.FORWARD); p.vel = Vector3(0, 6, -4); p.ctl.fake = {"tether": 1.0}; m.cam.snap(); var ok := false
			for i in 60: await tick(); if p.rope: ok = true; break
			await secs(.6); p.ctl.fake = {}; check(p.can_tether and ok, "the tether catches a hook"); await secs(1.0)
		1: await _board(m.yard.boards[0], "the hard kick throws the springboard")
		2:
			p.put(m.ground(300, 300, 90.0), Vector3.FORWARD); await secs(.5); p.ctl.fake = {"jump": 1.0, "wish": Vector3.FORWARD}; await secs(1.5); check(p.can_glide and p.gliding and p.vel.y > -8.0, "the sail holds: %.1f m/s down" % -p.vel.y); p.ctl.fake = {}; await secs(1.0)
		3: await _board(m.yard.boards[1], "two springs, one after the other")
func _board(b: Dictionary, what: String) -> void:
	p.ctl.fake = {}; var from: Vector3 = b.pins[0].at - b.f * 6.0; p.put(m.ground(from.x, from.z, 1.0), b.f); await secs(1.0); p.charge = p.charge_max; var c0: float = p.charge
	for i in 240:
		if m.yard.fly.size(): break
		p.ctl.fake = {"wish": b.f, "roll": 1.0}; for q in b.pins: if q.t <= 0.0 and p.global_position.distance_to(q.at) < 4.0 and p.kick_t <= 0.0: p.ctl.fake["kick!"] = true
		await tick()
	check(c0 == p.charge_max and m.yard.fly.size() > 0, what); check(await until(func(): return m.yard.fly.is_empty(), 12.0), "   and Burr flies"); p.ctl.fake = {}; await secs(2.0); check(p.global_position.distance_to(b.to) < 60.0 and not p.frozen, "   and lands")

## between two giants
func _between(n: int) -> void:
	p.ctl.fake = {}
	match n:
		0:      # a waystone, then away and back by the map
			var s: Dictionary = m.valley.stones[0]; p.put(m.ground(s.at.x + s.f.x * 2.6, s.at.z + s.f.z * 2.6, .8), -s.f); await secs(.6); p.ctl.fake = {"use!": true}; await secs(.4); check(s.read and "stone0" in Game.S.stones and m.valley.reading == 0, "a waystone is read"); await secs(1.0); p.ctl.fake = {"use!": true}; await secs(.4); check(m.valley.reading < 0, "and put away")
			await _travel("Marrow's heart"); check(p.ride and p.ride.giant.name.to_lower().contains("marrow") or p.ride and p.ride.giant in m.levels.marrow.bodies, "by the map onto Marrow"); await _travel("Waystone 1"); check(p.global_position.distance_to(s.at) < 6.0, "and back to the stone")
			p.put(Vector3(0, 40, 0)); await secs(6.0); check(Game.world.depth(p.global_position) < .5, "out of deep water by itself")
		1:      # a run
			await _run(0)
		2:
			var old := Game.main.get_instance_id(); m.menu.open("pause"); await secs(.2); m.restart(); await fresh(old); await go_on(); check(Game.S.awake.size() == 3 and p.can_glide and p.strong and p.can_tether, "home for the night, and all of it still there")
func _travel(what: String) -> void:
	m.menu.open("map"); await secs(.3); var at := {}
	for q in m.travel_spots(): if q.name == what: at = q
	check(at.size() > 0, "the map offers " + what); m.menu.close(); m.travel(at); await secs(2.0); check(not m.going and not p.frozen and m.hud.black.modulate.a < .1, "there")
func _run(i: int) -> void:
	var r: Dictionary = m.runs.list[i]; p.put(r.pts[0] + Vector3.UP * 1.2, r.dirs[0]); await secs(.8); p.ctl.fake = {"use!": true}; await secs(.3); check(m.runs.on == i, "a run begins at its hoop"); await secs(3.3); var lost := false
	while m.runs.on >= 0 and not lost: var k := mini(m.runs.next, r.pts.size() - 1); lost = (await to_point(r.pts[k] + r.dirs[k] * 1.5 + Vector3.UP, 2.0, 25.0)) < 0.0
	p.ctl.fake = {}; check(not lost and Game.S.times.has("run%d" % i), "and is finished in %.1f s" % Game.S.times.get("run%d" % i, 0.0)); await secs(1.0)

func _round() -> void:
	var f: Finale = m.finale; check(await until(func(): return f.on, 12.0), "the Round begins by itself"); check(await until(func(): return not p.frozen, 15.0), "and Burr is let go"); await secs(.5); check(p.ride != null, "on the road"); check(m.goals().size() == 1, "the next hoop is marked"); var f0: int = Game.S.falls
	for i in 60 * 260:
		if f.ending: break
		var a: Transform3D = f.frame(f.pd + 7.0, f.lead); p.ctl.fake = {"roll": 1.0, "wish": (a.origin + a.basis.y * .5 - p.global_position).normalized()}; _gaps(f); await tick()
		if i == 1200: m.menu.open("pause"); await secs(.5); m.menu.close()
	p.ctl.fake = {}; check(f.ending, "ridden to the end in %.0f s, %d falls, %d of %d lights" % [f.t, Game.S.falls - f0, f.got, f.beads.size()]); var old := Game.main.get_instance_id(); await secs(4.0); mark(); stage = "ending"
	await fresh_after(old); check(Game.S.ended and Game.S.times.get("round", 0.0) > 0.0, "the end is written down")
func fresh_after(old: int) -> void:
	var t0 := Engine.get_physics_frames(); check(await until(func(): return not is_instance_id_valid(old), 120.0), "the ending plays out, %.0f s" % ((Engine.get_physics_frames() - t0) / 60.0)); await fresh(old)

func _after() -> void:
	check(m.menu.page == "title", "the title"); await go_on(); check(m.goal_text() == "The valley is awake. Ride where you like." and m.goals().all(func(q): return q.has("col")), m.goal_text()); check(p.ride != null and p.ride.giant.hull != null, "Burr wakes on the giant it rode last"); await secs(12.0); check(not m.finale.on, "the Round doesn't begin again by itself")
	for id in m.levels: check(m.levels[id].first.rise == 1.0 and m.levels[id].left() == 0, "%s walks" % id)
	await _travel("Waystone 1"); await _travel("Widow's heart"); check(p.ride and p.ride.giant in m.levels.widow.bodies, "on the Widow"); check(m.travel_spots().any(func(q): return q.has("round")), "the Round can be ridden again")
	for q in m.travel_spots(): if q.has("round"): m.travel(q)
	check(await until(func(): return m.finale.on and not p.frozen, 15.0), "and is"); await secs(2.0); await to_title(); await go_on(); check(not m.finale.on and p.grounded or p.ride != null, "left half way, and all is well"); check(Game.S.ended and Game.S.awake.size() == 5, "nothing is lost")
