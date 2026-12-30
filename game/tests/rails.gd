extends "res://tests/base.gd"
## Every railing, from inside, on legs and as a wheel: it stops Burr, and a jump clears it. (--giants=heron, --every=1 for each metre of them)
const UP := Vector3.UP
func ray(a: Vector3, b: Vector3, mask: int) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, mask); q.hit_back_faces = true; return p.get_world_3d().direct_space_state.intersect_ray(q)
func run() -> void:
	p.can_glide = false
	for id in m.levels:
		var l: Level = m.levels[id]; for g: Giant in l.bodies: g.rise = 1.0; g.speed = 0.0; g.turning = 0.0
		await secs(2.0)
		for g: Giant in l.bodies: await _body(id, g)
		await secs(.1)
func _body(id: String, g: Giant) -> void:
	for w in g.get_children():
		if not (w is MovingPart and w.collision_layer == Player.L_RAIL): continue
		var f: PackedVector3Array = (w.get_child(0) as CollisionShape3D).shape.get_faces(); var got := {"walk": 0, "roll": 0, "over": 0}; var bad := {"walk": [], "roll": [], "over": []}; var seen := {}
		for i in range(0, f.size(), 3):
			var n := (f[i + 1] - f[i]).cross(f[i + 2] - f[i]).normalized(); if absf(n.y) > .3: continue
			var wide := 0.0; for k in 3: var e := f[i + k] - f[i + (k + 1) % 3]; e.y = 0; wide = maxf(wide, e.length())
			if wide < .6: continue      # the end of a railing: whoever meets that slips round it
			var lo := Vector3(0, 1e9, 0); for k in 3: if f[i + k].y < lo.y: lo = f[i + k]
			var run := Vector3.ZERO; for k in 3: var e := f[i + (k + 1) % 3] - f[i + k]; run = e if e.slide(UP).length() > run.slide(UP).length() else run
			var cen := (f[i] + f[i + 1] + f[i + 2]) / 3.0; var end_a := cen - run * .5; var stops := maxi(1, floori(run.length() / 2.5)); var tries := []
			for k in stops: for s in [1.0, -1.0]: tries.append([end_a + run * (k + .5) / stops, s])
			for q in tries:
				var mid: Vector3 = q[0]; var s: float = q[1]; mid.y = lo.y + (mid.y - cen.y)
				var key := Vector4i(roundi(mid.x / 2.5), roundi(mid.y / 2.5), roundi(mid.z / 2.5), int(s) * (1 + absi(roundi(n.x)))); if seen.has(key): continue
				var out: Vector3 = n * s; var t: Transform3D = w.now; var c: Vector3 = t * mid; var d: Vector3 = (t.basis * out); d.y = 0; d = d.normalized()
				# a floor to come from, and a clear way to the rail
				var back := 2.0; if ray(c + d * 2.7 + UP * .9, c + d * 2.7 - UP * .7, 1).is_empty() or ray(c + d * 2.7 + UP * .9, c + UP * .9 + d * .4, 1): back = 1.15
				var a := c + d * back + UP * .9; var fl := ray(a, a - UP * 1.6, 1); if fl.is_empty() or fl.normal.y < .8 or absf(fl.position.y - c.y) > .4: continue
				if ray(a, c + UP * .9 - d * .5, 1) or ray(a, c + UP * .9 + d * .4, Player.L_RAIL) or not ray(a, c + UP * .9 - d * .5, Player.L_RAIL) or ray(a, a + UP * 3.5, 1): continue
				seen[key] = true
				for how in ["walk", "roll", "over"]:
					if how == "over" and got.over >= 6: continue
					var turned: Vector3 = d if how != "roll" else d.rotated(UP, .5)
					p.ctl.fake = {"roll": 1.0} if how == "roll" else {}; p.put(fl.position + UP * .75, -turned, g.hull); p.vel = Vector3.ZERO; await secs(.12); if how == "roll": p.vel = -turned * 9.0
					var thru := false; var top := 0.0; var was: Vector3 = w.now.affine_inverse() * p.global_position; var side0: float = (was - mid).dot(out)
					for k in (55 if how != "over" else 70):
						p.ctl.fake["wish"] = -turned
						if how == "over" and k == 4: p.ctl.fake["jump!"] = true; p.ctl.fake["jump"] = 1.0
						await tick(); var at: Vector3 = w.now.affine_inverse() * p.global_position; var feet := at.y - mid.y
						var h := ray(w.now * was, w.now * at, Player.L_RAIL) if how != "over" else {}
						if h or how == "over" and (at - mid).dot(out) < -.3: thru = true; top = feet
						was = at
						if thru: break
					got[how] += 1; var good := thru if how == "over" else not thru
					if not good: bad[how].append("%s from %s (%.1f)" % [mid.snappedf(.1), side0 > 0, top])
		p.ctl.fake = {}
		if got.walk + got.roll == 0: print("     ", id, " ", w.name, ": no floor beside it"); continue
		for how in ["walk", "roll"]: check(bad[how].is_empty(), "%s %s: %s into %d places, through %d %s" % [g.id, w.name, how, got[how], bad[how].size(), str(bad[how].slice(0, 6))])
		check(bad.over.size() * 2 < maxi(got.over, 1), "%s %s: a jump clears it %d of %d %s" % [g.id, w.name, got.over - bad.over.size(), got.over, str(bad.over)])
