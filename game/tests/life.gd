extends "res://tests/base.gd"
## The small life of the valley: it comes when a giant wakes, is there when a save is loaded, gets out of Burr's way, and the village can be climbed and left again. --awake=marrow+... is a loaded save.
var l: Life
func seen(g: String) -> int: return l.cells.filter(func(c): return c.get_meta("giant", "") == g and c.visible).size()
func run() -> void:
	l = m.life; m.weather.set_process(false); m.weather.fast = false; var had: Array = Game.S.awake.duplicate()
	for g in ["marrow", "thresher", "heron", "wether"]: check((seen(g) > 0) == (g in had) and l.alive[g] == (1.0 if g in had else 0.0), "%s: %s" % [g, "there from the start" if g in had else "nothing yet"])
	check(l.smoke[0].emitting == ("widow" in had), "chimneys right for this save"); check(m.spark_total() >= 42 and l.finds == 2, "two more sparks to find: %d in all" % m.spark_total())
	for g in Game.ORDER: if not g in Game.S.awake: Game.S.awake.append(g)
	await secs(3.0); var part: float = l.alive.marrow; await secs(22.0)
	for g in ["marrow", "thresher", "heron", "wether"]: check(seen(g) > 0 and l.alive[g] == 1.0, "%s: life has come (%d groups)" % [g, seen(g)])
	check(had.size() > 0 or (part > .05 and part < .3), "it comes little by little"); check(l.smoke[0].emitting, "the chimneys smoke")
	for q in Game.world.routes.values(): for a in q: if Vector2(a[0], a[2]).distance_to(Life.VILLAGE) < 60.0: check(false, "a giant walks through the village"); break
	await sheep(); await climb("mill"); await climb("house_b"); await out(); await wet_night(); cost()

func sheep() -> void:
	var f: Dictionary = l.flocks[0]; p.put(m.ground(f.o.x, f.o.z + 24.0, .8), Vector3.FORWARD); await secs(1.0); var a: Array = f.l.map(func(b): return b.at); var close := 99.0
	p.ctl.fake = {"wish": Vector3(0, 0, -1)}
	for i in 260: await tick(); for b in f.l: close = minf(close, Vector2(b.at.x - p.global_position.x, b.at.z - p.global_position.z).length())
	p.ctl.fake = {}; var gone := 0; for i in a.size(): if a[i].distance_to(f.l[i].at) > 2.0: gone += 1
	check(gone >= 4, "%d of %d sheep trotted off" % [gone, a.size()]); check(close > .7, "none was walked through (nearest %.1f m)" % close)
	p.put(m.ground(f.o.x, f.o.z + 60.0, .8), Vector3.FORWARD); await secs(40.0); check(f.l.all(func(b): return b.at.distance_to(f.o) < 48.0 and absf(b.at.y - Game.world.height(b.at.x, b.at.z)) < .1), "they stay about their own ground"); print("    sheep: ", f.l.map(func(b): return [snappedf(b.down, .1), snappedf(b.up, .1), snappedf(b.v, .1), snappedf(b.wait, .1), roundi(b.at.distance_to(p.global_position))])); check(f.l.filter(func(b): return b.down > .5).size() >= 5, "and graze again")

func climb(what: String) -> void:
	var t: Transform3D; for h in l.homes: if h[0] == what: t = h[1]
	var way := []; var n: int = Game.S.sparks.size()
	if what == "mill":
		way.append([Vector3(0, .6, 4.6), false])
		for i in range(0, 30, 2): var a := deg_to_rad(90 + i * 21); way.append([Vector3(cos(a) * 3.3, .85 + i * .36, sin(a) * 3.3), false])
		way.append([Vector3(cos(deg_to_rad(699)) * 3.3, 11.2, sin(deg_to_rad(699)) * 3.3), false]); way.append([Vector3(cos(deg_to_rad(690)) * 1.7, 11.4, sin(deg_to_rad(690)) * 1.7), true]); way.append([Vector3(0, 11.4, .9), false])
	else: way = [[Vector3(4.15, .4, 4.2), false], [Vector3(4.15, 3.2, -1.9), false], [Vector3(3.9, 3.2, -2.6), false], [Vector3(4.4, 4.5, -3.6), true], [Vector3(3.7, 5.4, -4.1), true], [Vector3(2.9, 6.6, -2.6), true], [Vector3(.4, 8.7, -.4), false], [Vector3(.2, 8.7, 1.4), false], [Vector3(0, 10, 1.4), true]]
	p.put(t * (way[0][0] + Vector3(0, .9, 1.5)), -t.basis.z); await secs(.4)
	for i in way.size():
		var to: Vector3 = t * way[i][0]; var tm := 0.0; var j := false
		while tm < 5.0:
			var d := to - p.global_position; var fl := Vector2(d.x, d.z).length()
			if fl < .75 and absf(d.y) < 1.5: break
			p.ctl.fake["wish"] = Vector3(d.x, 0, d.z).limit_length(1.0) * clampf(fl * .7, .3, .75)
			if way[i][1] and p.grounded and not j and (fl < 1.7 or tm > .5): p.ctl.fake["jump!"] = true; p.ctl.fake["jump"] = 1.0; j = true
			elif p.grounded and j and tm > 1.6: j = false
			await tick(); tm += 1.0 / 60
		if tm >= 5.0: p.ctl.fake = {}; check(false, "%s: stuck before step %d, at %s" % [what, i, t.affine_inverse() * p.global_position]); return
	p.ctl.fake = {}; await secs(.6); check(Game.S.sparks.size() == n + 1, "%s: up it, and the spark is found" % what)

## a rainy night is a night: lamps and windows are lit (the rain once brought its daylight along)
func wet_night() -> void:
	var g: Giant = m.giants.marrow; var w: Node = m.weather; w.set_process(true); w.day = .82; w.rain_t = 20.0; p.put(m.ground(g.pos.x + 60.0, g.pos.z + 60.0, 1.5), Vector3.FORWARD)
	for i in 30: w.fast = true; await tick()
	check(w.here == "marrow" and Fx.it.rain_want > .8, "it rains by Marrow"); check(l.lamps[0].visible and l.lamps[0].light_energy > 2.0, "the village lamps burn in it (%.1f)" % l.lamps[0].light_energy); check(w.shown.energy < .8, "and it is dark (sun %.2f, stars %.2f)" % [w.shown.energy, w.shown.stars])
	w.set_process(false)

## from anywhere in the village a player who holds one way and hops gets out
func out() -> void:
	var bad := 0; var r := RandomNumberGenerator.new(); r.seed = 3
	for i in 40:
		var a := r.randf() * TAU; var d := sqrt(r.randf()) * 21.0; var at: Vector3 = m.ground(Life.VILLAGE.x + cos(a) * d, Life.VILLAGE.y + sin(a) * d, .8); p.put(at, Vector3.FORWARD); await tick(); await tick(); var from := p.global_position; var free := false
		for k in 4:
			var w := Vector3(cos(a + k * TAU / 4), 0, sin(a + k * TAU / 4)); p.ctl.fake = {"wish": w}
			for q in 75: if q % 30 == 10: p.ctl.fake["jump!"] = true; p.ctl.fake["jump"] = 1.0
			for q in 75:
				if q % 30 == 10: p.ctl.fake["jump!"] = true
				await tick()
			if Vector2(p.global_position.x - from.x, p.global_position.z - from.z).length() > 4.0: free = true; break
		if not free: bad += 1; print("    held at ", from - l.centre)
	p.ctl.fake = {}; check(bad == 0, "nowhere to get stuck (%d of 40 places)" % bad)

func cost() -> void:
	var worst := 0.0
	for q in [["the village", l.centre], ["the sheep", l.flocks[0].o], ["the lake's edge", l.frogs.values()[0][0][0]], ["far away", Vector3(1000, 80, -200)]]:
		p.put(q[1] + Vector3(2, 1, 0), Vector3.FORWARD); var a := Time.get_ticks_usec(); for i in 300: l.bell = 9.0; l._process(1.0 / 60)
		var ms := (Time.get_ticks_usec() - a) / 300000.0; worst = maxf(worst, ms); print("    script at %s: %.3f ms a frame" % [q[0], ms])
	check(worst < .4, "costs under 0.4 ms")
