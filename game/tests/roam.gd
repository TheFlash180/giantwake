extends "res://tests/base.gd"
## A controller let loose in the valley as it is, trees and stones and all: how the wheel, the legs and the camera take it. `--slab`: kerbs, a drop, a dead end. `--things`: nothing in the valley may hold Burr
var note := []
var last_v := Basis.IDENTITY
func go(gas: float, x := 0.0) -> void: p.ctl.fake = {"roll": gas, "move": Vector2(x, 0)}
func dry(x: float, z: float) -> bool: return Game.world.depth(Vector3(x, 0, z)) < -1.0
func legs() -> void:
	p.ctl.fake = {"move": Vector2.ZERO}; p.put(m.ground(230, 640, 1.0), Vector3(1, 0, 0)); await secs(.6)
	var t := 0.0; p.ctl.fake = {"move": Vector2(0, -1)}
	while p.vel.length() < 9.0 and t < 2.0: await tick(); t += 1.0 / 60
	var t2 := 0.0; await secs(.5); var a := p.global_position; p.ctl.fake = {"move": Vector2.ZERO}
	while p.vel.length() > .3 and t2 < 2.0: await tick(); t2 += 1.0 / 60
	print("  legs: to full speed %.2f s, to a stop %.2f s and %.1f m" % [t, t2, a.distance_to(p.global_position)])
	p.ctl.fake = {"move": Vector2(0, -1)}; await secs(.6); var f := p.vel.normalized(); p.ctl.fake = {"move": Vector2(0, 1)}; t = 0.0
	while p.vel.normalized().dot(-f) < .9 and t < 2.0: await tick(); t += 1.0 / 60
	print("  turned right round in %.2f s" % t); p.ctl.fake = {"move": Vector2.ZERO}; await secs(.5)
	for hold in [.05, 1.0]:
		var y := p.global_position.y; var top := y; t = 0.0; p.ctl.fake = {"jump!": true, "jump": 1.0, "move": Vector2.ZERO}; await tick()
		while t < 3.0 and not (p.grounded and t > .1): await tick(); t += 1.0 / 60; top = maxf(top, p.global_position.y); if t > hold: p.ctl.fake["jump"] = 0.0
		print("  jump, held %.2f s: %.2f m high, %.2f s" % [hold, top - y, t]); await secs(.4)
func drive() -> void:
	seed(int(Game.opt("seed", "7"))); var stuck := 0; var under := 0; var jerks := 0; var inside := 0; var air := 0; var n := 0; var close := 0; var lost := 0; var hits := {}; var knocks := [0]; var ln := 0.0
	p.landed.connect(func(s): if s > 9.0 and p.wheel: knocks[0] += 1)
	var moved := ["no"]; p.pulled_free.connect(func(): moved[0] = "pulled free"); p.recalled.connect(func(): moved[0] = "set back")
	for r in int(Game.opt("runs", "40")):
		var a := Vector3.ZERO
		for q in 200:
			a = Vector3(randf_range(-1250, 1250), 0, randf_range(-1250, 1250))
			if dry(a.x, a.z) and Game.world.normal(a.x, a.z).y > .9: break
		var d := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU); moved[0] = "no"; go(0.0); p.put(m.ground(a.x, a.z, 1.0), d); await secs(.3); var slow := 0.0; var w := randf() * 9.0; var was: Vector3 = m.cam.cam.global_position; last_v = m.cam.cam.global_basis; var dv := Vector3.ZERO
		for i in 60 * 12:
			go(1.0, sin(i / 60.0 * .9 + w) * .45); var f0 := p.face; var v0 := p.vel; var g0 := p.grounded; await get_tree().process_frame; await tick(); n += 1
			if Game.has("say") and rad_to_deg(f0.angle_to(p.face)) > 40.0: print("    FLIP %.0f deg at %s, %s -> %s, grounded %s -> %s" % [rad_to_deg(f0.angle_to(p.face)), p.global_position, v0, p.vel, g0, p.grounded])
			if not p.grounded: air += 1
			slow = slow + 1.0 / 60 if p.vel.length() < 1.5 else 0.0
			var o := p.global_position; var h: float = Game.world.height(o.x, o.z)
			if o.y < h - .4: under += 1; note.append("under %s by %.1f" % [o, h - o.y])
			var c: Camera3D = m.cam.cam; if c.global_position.y < Game.world.height(c.global_position.x, c.global_position.z) + .1: inside += 1
			var ang := rad_to_deg(last_v.get_rotation_quaternion().angle_to(c.global_basis.get_rotation_quaternion())); last_v = c.global_basis
			var jump := (c.global_position - was - dv).length(); dv = c.global_position - was; was = c.global_position
			if i > 20 and (ang > 5.0 or jump > 1.1): jerks += 1; print("    jerk %.1f deg %.2f m at %s near %.2f spd %.0f, drive %d step %d, moved by the game: %s" % [ang, jump, o, m.cam._near, p.vel.length(), r, i, moved[0]])
			if m.cam._near < .3: close += 1
			if slow > 1.2:
				# out of hill is not stuck: a player steers away, and must then roll off
				slow = 0.0; for j in 150: go(1.0, 1.0); await tick()
				was = m.cam.cam.global_position; last_v = m.cam.cam.global_basis; dv = Vector3.ZERO
				if p.global_position.distance_to(o) < 5.0: stuck += 1; slow = -99.0; note.append("stuck %s face %s slope %.2f" % [o, p.face, Game.world.normal(o.x, o.z).y])
		ln += Vector2(p.global_position.x - a.x, p.global_position.z - a.z).length()
	check(stuck + under + inside == 0, "never stuck, never under the ground"); check(jerks <= 4, "the camera keeps calm: %d jolts" % jerks)
	print("  drives: %.0f%% in the air, stuck %d, frames under the ground %d, camera under %d, camera jerks %d, close up %.1f%%, hard knocks %d, %.0f m a drive" % [100.0 * air / n, stuck, under, inside, jerks, 100.0 * close / n, knocks[0], ln / float(Game.opt("runs", "40"))])
	for q in note.slice(0, 24): print("    ", q)
## walk, jump and roll about at a thing, come down on top of it, then try to leave: it must let go
func things() -> void:
	seed(3); var at := []; var bad := 0; var n := 0
	for q in m.yard.posts: at.append(["post", q.at])
	at.append(["fallen post", m.yard.fallen]); for q in m.yard.boards: at.append(["board", q.at]); for v in m.yard.vents: at.append(["vent", v.at])
	for i in m.valley.stones.size(): at.append(["waystone %d" % i, m.valley.stones[i].at])
	at.append(["chair", m.rest.chair.origin])
	for c in m.life.get_children(): if c is StaticBody3D: at.append(["village", c.global_position])
	for t in 40: var q: Vector3 = Game.world.flora.tree_spots[randi() % Game.world.flora.tree_spots.size()]; at.append(["tree", Vector3(q.x, Game.world.height(q.x, q.y), q.y)])
	if Game.has("only"): at = at.filter(func(a): return a[0].begins_with(Game.opt("only")))
	for a in at: for k in 3:
		var o: Vector3 = a[1]; var h := randf() * TAU; var d := Vector3(sin(h), 0, cos(h)); var wheel := k == 1; p.ctl.fake = {"wish": Vector3.ZERO}
		if k == 2: p.put(o + d * randf_range(.2, 1.6) + Vector3.UP * randf_range(3.0, 6.0), -d)
		else: p.put(m.ground(o.x + d.x * 6.0, o.z + d.z * 6.0, 1.0), -d)
		for i in 60 * 4:
			var w := (o - p.global_position).slide(Vector3.UP).normalized().rotated(Vector3.UP, sin(i * .05 + h) * .9)
			p.ctl.fake = {"wish": w}; if wheel: p.ctl.fake["roll"] = 1.0
			if i % 50 == 20 and k != 1: p.ctl.fake["jump!"] = true; p.ctl.fake["jump"] = 1.0
			await tick()
		var b := p.global_position; var ok := false; n += 1
		for e in 6:
			var w := Vector3.FORWARD.rotated(Vector3.UP, h + e * TAU / 6.0)
			for i in 90: p.ctl.fake = {"wish": w}; p.ctl.fake.merge({"jump!": true, "jump": 1.0} if i % 40 == 10 else {}); await tick(); if p.global_position.distance_to(b) > 5.0 and p.global_position.distance_to(o) > 3.0: ok = true; break
			if ok: break
		var u := p.global_position.y - Game.world.height(p.global_position.x, p.global_position.z)
		if not ok or u < -.5: bad += 1; print("    held by ", a[0], " at ", o, " Burr at ", b, " way ", k)
	check(bad == 0, "nothing in the valley holds Burr: %d of %d tries" % [bad, n])
func box(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new(); b.collision_layer = 1; var c := CollisionShape3D.new(); var q := BoxShape3D.new(); q.size = size; c.shape = q; b.add_child(c); m.add_child(b); b.global_position = at; return b
## kerbs, a drop, a dead end: on a flat slab high up, by the triggers and the stick
func slab() -> void:
	p.ctl.pad = true; var o := Vector3(200, 220, 300); var f := Vector3.FORWARD; var all := [box(o - Vector3.UP * .5, Vector3(60, 1, 300))]; await secs(.2); var go := func(gas: float, x := 0.0, br := 0.0) -> void: p.ctl.fake = {"roll": gas, "move": Vector2(x, -1.0 if absf(x) < .9 else 0.0), "brake": br}
	for h in [.12, .25, .4, .6]:
		var k := box(o + f * 60.0 + Vector3.UP * h * .5, Vector3(60, h, 40)); all.append(k)
		for ang in [0.0, .6]:
			for wheel in [true, false]:
				go.call(0.0); p.put(o + f * 24.0 + Vector3(-12.0 * ang * 1.4, 1, 0), f.rotated(Vector3.UP, -ang)); await secs(.4); go.call(1.0 if wheel else 0.0); var lo := 99.0; var jolt := 0.0
				for i in 60 * (3 if wheel else 6): var v0 := p.vel; await tick(); lo = minf(lo, p.vel.slide(Vector3.UP).length()) if -(p.global_position.z - o.z) > 36.0 else lo; jolt = maxf(jolt, (p.vel - v0).length())
				if h < .5 and ang == 0.0: check(lo > (16.0 if wheel else 9.0) and jolt < 6.0, "%s over a kerb of %.2f m: slowest %.1f m/s, hardest knock %.1f" % ["the wheel" if wheel else "legs", h, lo, jolt]); continue
				print("    kerb %.2f m, %s at %d degrees: over %s, slowest %.1f, hardest knock %.1f" % [h, "wheel" if wheel else "legs", rad_to_deg(ang), p.global_position.y > o.y + h + .4 or -(p.global_position.z - o.z) > 78.0, lo, jolt])
		all.erase(k); k.queue_free(); await tick()
	# off the end at full speed and down on the slab below: does it roll on
	var low := box(o + f * 210.0 - Vector3.UP * 7.0, Vector3(60, 1, 160)); go.call(0.0); p.put(o + f * 90.0 + Vector3.UP, f); await secs(.4); go.call(1.0); var best := 0.0; var air := 0; var after := 0.0
	for i in 60 * 6:
		await tick(); if p.global_position.y > o.y - 1.0: best = p.vel.slide(Vector3.UP).length()
		elif not p.grounded: air += 1
		elif after == 0.0: after = p.vel.slide(Vector3.UP).length()
	print("    off a 6.5 m drop at %.1f m/s: %.1f s in the air, rolls on at %.1f" % [best, air / 60.0, after]); low.queue_free()
	# a dead end 6 m wide: in, brake, out again
	for x in [-3.5, 3.5]: all.append(box(o + f * 20.0 + Vector3(x, 2, 0), Vector3(1, 4, 24)))
	all.append(box(o + f * 32.0 + Vector3.UP * 2, Vector3(8, 4, 1))); go.call(0.0); p.put(o + f * 10.0 + Vector3.UP, f); await secs(.4); go.call(.6); await secs(2.0); var out := 0.0
	while out < 10.0 and -(p.global_position.z - o.z) > 6.0:
		var a := p.face.signed_angle_to(-f, Vector3.UP); p.ctl.fake = {"roll": .5 if absf(a) < 1.0 else .15, "move": Vector2(clampf(-a * 1.6, -1, 1) if absf(a) < 2.9 else 1.0, 0)}; await tick(); out += 1.0 / 60
	check(out < 6.0, "out of a dead end 6 m wide in %.1f s" % out)
	# legs: off the edge late, and a press before the ground
	p.ctl.fake = {"wish": f}; p.put(o + f * 140.0 + Vector3.UP, f); while p.global_position.y > o.y - .2 and p.air_t < .08: await tick()
	p.ctl.fake["jump!"] = true; p.ctl.fake["jump"] = 1.0; await tick(); await tick(); check(p.vel.y > 5.0, "a jump a moment after the edge still counts")
	for b in all: b.queue_free()
## at every clamp and gate, facing it: can the player see Burr
func seen() -> void:
	p.ctl.pad = true; var bad := 0; var n := 0
	for id in m.levels:
		var lv: Level = m.levels[id]
		for i in lv.clamps.size():
			var c: Clamp = lv.clamps[i]; var line := ""
			for a in 8:
				var q := c.at(); var d := q.basis * Vector3(sin(a * PI / 4), 0, cos(a * PI / 4)); p.ctl.fake = {"wish": Vector3.ZERO}; p.put(q.origin + d * 3.4 + q.basis.y * .7, -d, c.on); await secs(1.2)
				if p.global_position.distance_to(q.origin) > 5.0: line += "  -"; continue      # nowhere to stand
				var r: float = m.cam.dist * m.cam._near; n += 1; line += " %.1f" % r; if r < 2.0: bad += 1
			print("    ", id, " ", i, " ", c.kind, ": metres from the eye to Burr", line)
	check(bad < n * .1, "at the clamps the camera has room: too close in %d of %d" % [bad, n])
func run() -> void:
	if Game.has("seen"): await seen(); p.ctl.fake = {}; p.ctl.pad = false; return
	if Game.has("slab"): await slab(); p.ctl.fake = {}; p.ctl.pad = false; return
	if Game.has("things"): await things(); p.ctl.fake = {}; return
	p.ctl.pad = true; await legs(); await drive()
	p.ctl.fake = {}; p.ctl.pad = false
