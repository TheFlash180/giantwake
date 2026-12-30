extends "res://tests/base.gd"
func run() -> void:
	for id in m.levels: for g: Giant in m.levels[id].bodies: g.rise = 1.0; g.speed = g.top_speed if g.leader == null else 0.0
	for id in m.levels: m.levels[id]._open(false)
	await secs(2.0)
	for q in [["wether",range(-28,-9,2),range(0,16,2)],["heron",range(8,27,2),range(-22,-3,2)],["widow",range(-16,17,2),range(20,41,2)],["thresher",range(-22,23,2),range(-20,65,3)]]:
		var g: Giant = m.levels[q[0]].bodies[-1]; print(g.id, " x ", q[1], " side of heights: first from above / first from below")
		for z in q[2]:
			var r := []
			for x in q[1]:
				var t := g.hull.seen; var h: Dictionary = p._ray(t * Vector3(x, 75, z), t * Vector3(x, -60, z)); var h2: Dictionary = p._ray(t * Vector3(x, -14, z), t * Vector3(x, 75, z)); r.append(("%5.1f/%5.1f" % [(t.affine_inverse() * h.position).y, (t.affine_inverse() * h2.position).y if h2 else 99.0]) if h and h.collider is MovingPart else "     .     ")
			print("%4d " % z, " ".join(r))
