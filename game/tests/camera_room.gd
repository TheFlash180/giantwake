extends "res://tests/base.gd"
## Whoever wakes up at a lamp sees Burr: the camera has room at every lamp of every giant from the first moment on, and a step behind it too,
## where posts and walls stand close.
func run() -> void:
	for id in m.levels:
		var l: Level = m.levels[id]; var n := 0
		for q in l.perches: for step: float in [0.0, 1.5]:
			var t: Transform3D = l.world_at(q.g, q.t); p.put(t.origin + Vector3.UP * 1.0 + t.basis.z * step, -t.basis.z, q.g.hull); var room := 99.0
			for i in 32: await tick(); room = minf(room, m.cam.cam.global_position.distance_to(p.global_position)) if i > 1 else room
			n += int(room > 2.0)
			if room <= 2.0: print("   close: %s, %.1f behind it: %.1f m" % [q.key, step, room])
		check(n == l.perches.size() * 2, "%s: room for the camera at %d of %d places" % [id, n, l.perches.size() * 2])
