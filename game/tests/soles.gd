extends "res://tests/base.gd"
## Burr's feet are on what it stands on: level ground, slopes, a giant's deck; standing and running.
var ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.DOWN, 1)
var flat := 0.0
func off(i: int) -> float:      # how far a sole is from the ground straight below or above it
	var up: Vector3 = m.burr.global_basis.y; var a: Vector3 = m.burr.legs[i][2].global_position
	ray.from = a + up * .5; ray.to = a - up * 1.0; ray.exclude = [p.get_rid()]; var h := p.get_world_3d().direct_space_state.intersect_ray(ray)
	return a.distance_to(h.position) * signf((a - (h.position as Vector3)).dot(up)) - flat if not h.is_empty() else 9.0
func frame() -> void: await get_tree().process_frame
func find(ny: float) -> Vector3:
	for i in 6000:
		var q := Vector3(sqrt(float(i)) * 6.0, 0, 0).rotated(Vector3.UP, i * 2.4) + Vector3(Game.world.start.x, 0, Game.world.start.y); if absf(Game.world.normal(q.x, q.z).y - ny) < .01 and Game.world.height(q.x, q.z) > Game.world.lake_y + 1.0: return q
	return Vector3.INF
func run() -> void:
	for ny in [1.0, .95, .87, .78, .70]:
		var q := find(ny if ny < 1.0 else .998); if q == Vector3.INF: print("  no ground like ", ny); continue
		var n: Vector3 = Game.world.normal(q.x, q.z); var w := 0.0
		for turn in 4:
			p.put(m.ground(q.x, q.z, .7), n.cross(Vector3.UP).normalized().rotated(Vector3.UP, turn * PI / 2) if ny < 1.0 else Vector3.FORWARD); await secs(1.2); await frame()
			if ny == 1.0 and turn == 0: flat = off(0)
			for i in 2: w = maxf(w, absf(off(i)))
		check(w < .09, "standing where the ground leans %d degrees: %.2f m off at most" % [rad_to_deg(acos(ny)), w])
	for ny in [1.0, .92, .84]:
		var q2 := find(ny if ny < 1.0 else .998); var n2: Vector3 = Game.world.normal(q2.x, q2.z); var way := n2.cross(Vector3.UP).normalized() if ny < 1.0 else Vector3.FORWARD
		p.put(m.ground(q2.x, q2.z, .7), way); await secs(.5); p.ctl.fake = {"wish": way}; var sum := 0.0; var k := 0; var deep := 0.0; var h0 := m.burr.crouch as float; var jerk := 0.0
		for t in 90:
			await frame()
			if p.grounded: for i in 2: if m.burr.planted[i]: var o := off(i); sum += absf(o); k += 1; deep = minf(deep, o)
			jerk = maxf(jerk, absf(m.burr.crouch - h0)); h0 = m.burr.crouch
		p.ctl.fake = {}; check(k > 20 and sum / k < .09 and deep > -.22, "running on %d degrees: %.2f m off on average, %.2f into it at worst, the body moves %.3f in a frame at most" % [rad_to_deg(acos(ny)), sum / maxf(k, 1), -deep, jerk])
	for lv: Level in m.levels.values():
		var c = lv.clamps[0]; var at: Transform3D = c.at(); if at.basis.y.y < .3: continue
		p.put(at.origin + at.basis * Vector3(0, .8, 4), -at.basis.z, c.on); await secs(1.5); await frame(); var a2 := maxf(absf(off(0)), absf(off(1))); check(a2 < .1, "%s, by the first clamp: %.2f m off" % [lv.id, a2])
