extends "res://tests/base.gd"
## every mite has room to walk, and none of them comes near a lamp
func run() -> void:
	for id: String in m.levels:
		var l: Level = m.levels[id]
		for i in l.mites.size():
			var mi: Mite = l.mites[i]; mi._trace(); var near := 99.0
			for q in l.perches: if q.g == mi.g: for t: Transform3D in mi.path: near = minf(near, t.origin.distance_to(q.t.origin))
			check(mi.path.size() >= 6 and near > 2.4, "%s %d: walks %.1f m, nearest lamp %.1f m" % [id, i, (mi.path.size() - 1) * .5, near])
