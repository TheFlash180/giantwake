extends "res://tests/base.gd"
## A controller let loose in the valley as it is, trees and stones and all: how the wheel, the legs and the camera take it. tools/test.sh roam --full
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
	seed(7); var stuck := 0; var under := 0; var jerks := 0; var inside := 0; var air := 0; var n := 0; var close := 0; var lost := 0; var hits := {}; var knocks := [0]; var ln := 0.0
	p.landed.connect(func(s): if s > 9.0 and p.wheel: knocks[0] += 1)
	for r in int(Game.opt("runs", "40")):
		var a := Vector3.ZERO
		for q in 200:
			a = Vector3(randf_range(-1250, 1250), 0, randf_range(-1250, 1250))
			if dry(a.x, a.z) and Game.world.normal(a.x, a.z).y > .9: break
		var d := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU); go(0.0); p.put(m.ground(a.x, a.z, 1.0), d); await secs(.3); var slow := 0.0; var w := randf() * 9.0; var was: Vector3 = m.cam.cam.global_position; last_v = m.cam.cam.global_basis; var dv := Vector3.ZERO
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
			if i > 20 and (ang > 5.0 or jump > 1.1): jerks += 1; if Game.has("say"): print("    jerk %.1f deg %.2f m at %s near %.2f spd %.0f" % [ang, jump, o, m.cam._near, p.vel.length()])
			if m.cam._near < .3: close += 1
			if slow > 1.2: stuck += 1; slow = -99.0; note.append("stuck %s face %s slope %.2f" % [o, p.face, Game.world.normal(o.x, o.z).y])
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
func run() -> void:
	if Game.has("things"): await things(); p.ctl.fake = {}; return
	p.ctl.pad = true; await legs(); await drive()
	p.ctl.fake = {}; p.ctl.pad = false
