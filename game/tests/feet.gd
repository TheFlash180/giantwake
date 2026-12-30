extends "res://tests/base.gd"
## Every shin reaches its foot: asleep where it lies, and all the way round when it walks.
func gap(g: Giant, l: Giant.Leg) -> float: var d := (g.hull.now * l.hip).distance_to(l.at); return maxf(d - (g.thigh + g.shin) * .995, absf(g.shin - g.thigh) + 1.0 - d)
func run() -> void:
	for id in m.giants:
		var g: Giant = m.giants[id]; var o := []; for l in g.legs: o.append(snappedf(maxf(gap(g, l), l.hole), .1))
		var w: float = o.max()
		check(w < .7, "%s where it is found: every leg reaches its foot (%s)" % [id, str(o)])
	for id in ["marrow", "thresher", "heron", "wether", "widow"]:
		if not m.giants.has(id): continue
		var all: Array = m.giants.values().filter(func(g): return g == m.giants[id] or g.leader == m.giants[id]); var g: Giant = m.giants[id]; g.rise = 1.0; g.speed = g.top_speed; var worst := -99.0; var bad := 0; var n := 0; var at := 0.0
		for i in 24:
			for q in all: q.rise = 1.0; q.place(g.route_len * i / 24.0 - q.lag)
			for k in 60 * 4:
				await tick()
				for q in all: for l in q.legs: var x := maxf(gap(q, l), l.hole - 1.5) if not l.up else -99.0; n += 1; bad += 1 if x > .05 else 0; at = q.s if x > worst else at; worst = maxf(worst, x)
		check(bad < n * .02, "%s walking: %.2f%% of the time a leg is too short, by %.2f m at most (at %.0f m)" % [id, 100.0 * bad / n, worst, at])
