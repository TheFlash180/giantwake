extends "res://tests/base.gd"
func run() -> void:
	for id in m.levels: Game.S.awake.append(id)
	m.apply_gifts(); var f: Finale = m.finale; await f.begin(); await secs(.6)
	for i in 100:
		var a: Transform3D = f.frame(f.pd + 7.0, f.lead); p.ctl.fake = {"roll": 1.0, "wish": (a.origin + a.basis.y * .5 - p.global_position).normalized()}; await tick()
		if i % 4 == 0: var q := f.frame(f.pd, f.lead); print("%d pd %.1f loc %.2v v %.1v mag %s gr %s lost %.2f ride %s" % [i, f.pd, q.affine_inverse() * p.global_position, q.basis.inverse() * p.vel, p.mag, p.grounded, p.lost_mag, p.ride != null])
