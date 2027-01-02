extends "res://tests/base.gd"
## hearts: a mite takes one, a lamp and a beaten mite give them back, none left means the last lamp, a fall costs nothing, and off is off
func bite(l: Level) -> bool:
	var h: int = p.hearts.n; var hit := [false]; var f := func() -> void: hit[0] = true
	p.knocked.connect(f); var mi: Mite = l.mites[0]; var t := 0.0
	while t < 6.0 and not hit[0]:
		if not p.frozen and int(t * 60) % 12 == 0: p.put(mi.at() + mi.g.hull.now.basis * mi.node.transform.basis.y * .5, Vector3.ZERO, mi.g.hull)
		await tick(); t += 1.0 / 60
	p.knocked.disconnect(f); print("    bitten ", hit[0], ", hearts ", h, " to ", p.hearts.n); return hit[0]
func run() -> void:
	var l: Level = m.levels.marrow; var h: Hearts = p.hearts; var q: Dictionary = l.perches[1]; var mi: Mite = l.mites[0]
	p.set_perch(l.world_at(q.g, q.t), q.g.hull); p.go_perch(); await secs(1.0); check(h.n == 3, "three to begin with")
	check(await bite(l) and h.n == 2, "a mite takes one"); var was: int = h.n; check(not h.take() and h.n == was, "and for a moment nothing more")
	await secs(1.6); mi.die(p); check(h.n == 3, "a beaten mite gives one back"); mi.alive = true; mi.node.top_level = false; mi.node.transform = mi.start; mi.node.visible = true; mi.air = 0.0
	await bite(l); await secs(1.6); p.perch_key = ""; var at := l.world_at(q.g, q.t); p.put(at.origin + Vector3.UP * .8, -at.basis.z, q.g.hull); await secs(1.0); check(h.n == 3, "a lamp fills them")
	for i in 3: await bite(l); await secs(1.7)
	var t := 0.0
	while t < 4.0 and (h.n < 3 or p.frozen): await tick(); t += 1.0 / 60
	await secs(.3); check(h.n == 3 and not p.frozen and p.global_position.distance_to(l.world_at(q.g, q.t).origin) < 6.0, "none left: back at the lamp with all three (%.1f m from it)" % p.global_position.distance_to(l.world_at(q.g, q.t).origin))
	var lo := p.global_position; p.put(lo + Vector3.UP * 30.0, Vector3.ZERO, p.ride); await secs(3.0); check(h.n == 3, "a fall costs none")
	m.runs.on = 0; check(not h.take(), "nor does a hit in a run against the clock"); m.runs.on = -1
	h.safe = 0.0; Game.set_.hearts = false; check(await bite(l) and h.n == 3 and h.safe == 0.0, "turned off: thrown about, and nothing lost"); Game.set_.hearts = true
