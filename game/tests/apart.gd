extends "res://tests/base.gd"
## No giant puts a foot on anything that was built: the feet's whole way round, against every stone, post and springboard.
func run() -> void:
	m.weather.set_process(false); var things := []
	for i in m.valley.stones.size(): things.append(["stone %d" % i, m.valley.stones[i].at, 2.5])
	for i in m.yard.posts.size(): things.append(["post %d" % i, m.yard.posts[i].at, 2.0])
	for i in m.yard.boards.size(): things.append(["springboard %d" % i, m.yard.boards[i].at, 6.0])
	for q in Life.HOUSES: things.append([q[0], Vector3(Life.VILLAGE.x + q[1], 0, Life.VILLAGE.y + q[2]), 7.0])
	var tracks := {}
	for id in m.giants:
		var g: Giant = m.giants[id]; var was := g.rise; g.rise = 1.0; var t: PackedVector2Array = []
		for l: Giant.Leg in g.legs: for d in range(0, int(g.route_len), 4): var at := g._home(l, d + 1.0); t.append(Vector2(at.x, at.z))
		g.rise = was; tracks[id] = t; print(id, " feet beside the road ", g.legs.map(func(l): return snappedf(absf(l.hip.x + l.out.x * g.reach), .1)))
	for q in things:
		var near := 1e9; var who := ""
		for id in tracks: for p in tracks[id]: var d: float = p.distance_to(Vector2(q[1].x, q[1].z)); if d < near: near = d; who = id
		var room: float = near - q[2] - FOOT[who.get_slice("_", 0)]; print("%-14s %5.1f m from a foot of %s, %.1f to spare" % [q[0], near, who, room]); check(room > 1.0, "%s is out of the way of %s" % [q[0], who])
const FOOT := {"marrow": 7.0, "thresher": 6.0, "heron": 6.0, "wether": 6.0, "widow": 5.0}
