extends "res://tests/climb.gd"
## How long a clean climb takes, from the first touch of a leg to the heart, on a giant that is awake: the medals in runs.gd (CLIMBS) come from this.
## tools/test.sh times --giants=heron --giant=heron [--n=6]      a few places on its round, each good leg
const LEGS := {"marrow": [0, 1], "thresher": [0, 1], "heron": [0, 1], "wether": [0, 1], "widow": [0, 1, 2]}
func run() -> void:
	if Game.opt("road", "") != "": Game.set_.road_speed = float(Game.opt("road", "1"))
	var id := Game.opt("giant", "marrow"); var l: Level = m.levels[id]; var g: Giant = l.first; Game.S.awake = Game.ORDER.duplicate(); Game.S.met = Game.ORDER.duplicate(); m.apply_gifts(); l._open(false); m.weather.set_process(false)
	for c in l.clamps: c.solid.queue_free(); c.hits = 3
	for h in l.bodies: h.rise = 1.0; h.speed = h.top_speed
	var got := []; var tries := 0
	for n in int(Game.opt("n", "6")):
		for i in LEGS[id]:
			for h: Giant in l.bodies: h.place(300.0 + n * 170.0 - h.lag)
			p.put(m.ground(g.pos.x + 90, g.pos.z + 90, 1.0)); m.runs.drop_climb(); await secs(2.0 + n * .7); Game.S.times.erase("climb_" + id); tries += 1
			var r := await climb(g, i)
			if not r[0]: print("  leg %d at %d: stuck at %s" % [i, n, r[2]]); continue
			var bad := ""
			for w in _on(g, id, i): var q := await go(g, w, true); if not q[0]: bad = q[2]; break
			var at := g.hull.now.affine_inverse() * p.global_position; p.ctl.fake = {}; await secs(.4); var tm: float = Game.S.times.get("climb_" + id, 0.0)
			if tm > 0.0: got.append(tm)
			print("  leg %d at %d: %s" % [i, n, "%.1f s" % tm if tm > 0.0 else "not there: %s, at %s, clock %.1f %s" % [bad, at.round(), m.runs.climb_t, m.runs.climb]])
	got.sort(); check(got.size() > 0, "%s: %d of %d climbs, %s, middle %.1f; medals %s" % [id, got.size(), tries, got, got[got.size() / 2] if got.size() else 0.0, Runs.CLIMBS[id]])

## from the top of a leg to the heart
func _on(g: Giant, id: String, i: int) -> Array:
	var W: Dictionary = g.data.extra.get("ways", {}); var z: float = g.legs[i].hip.z
	match id:
		"marrow": return [[[0, 13, z], [0, 13, -31.0, "w"], [0, 11.3, -46.0, "w", 1.5], [0, 11.3, -56.5, "w", 1.5]]]
		"thresher": return [[[0, 0, 0], [5, 2.32, 11.6, "w", 1.5]], W.heart, [[0, 0, 0], [0, 13.4, .6, "w", 1.5], [0, 13.4, -1.0, "w"]]]
		"heron": var sx := signf(g.legs[i].hip.x); return [[[0, 0, 0], [13.6 * sx, 2.32, -11.8, "w", 1.5]], W.over.map(func(q): var c: Array = q.duplicate(); c[0] *= sx; return c), [[0, 0, 0], [0, 7.6, -6, "w", 1.5]], W.head, [[0, 0, 0], [0, 57.4, -37.4, "w", 1.0]]]
		"wether": var sx := -signf(g.legs[i].hip.x); return [[[0, 0, 0], [-16.4 * sx, 2.5, -16.0, "w", 1.2]], W.up.slice(4, 15).map(func(q): var c: Array = q.duplicate(); c[0] *= sx; return c), [[0, 0, 0], [0.0, 17.3, -14.0, "w", 1.5], [0, 19.2, -7.2, "s", 1.5], [0, 19.2, 1.6, "w", .9]]]
		_: return [[[0, 0, 0], [6.1, 2.3, -11.0, "w", 1.5]], W.up, [[0, 0, 0], [3.857, 13.8, -4.596, "w", 1.5]], W.top, [[0, 0, 0], [0, 27, -.4, "w", 1.0]]]
