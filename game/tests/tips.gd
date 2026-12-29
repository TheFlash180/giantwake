extends "res://tests/base.gd"
## Where can a giant sleep? For places along its road: how its ramps meet the ground (0.1 to 0.6 is easy to climb).
## tools/test.sh tips --giants=widow --giant=widow
func run() -> void:
	var g: Giant = m.giants[Game.opt("giant", "marrow")]; g.rise = 0.0; g.speed = 0.0; print("road ", int(g.route_len), " m")
	for s in range(0, int(g.route_len), 20):
		g.place(float(s)); await tick(); await tick(); var t := []; for l in g.legs: t.append(snappedf(l.tip, .01))
		if Game.has("where") and s % 100 == 0: print("  s=", s, " at ", g.pos.round(), " tips ", t)
		var low := 9.0; var high := -9.0; for x in t: low = minf(low, x); high = maxf(high, x)
		if low > .08 and high < .6: print("  s=", s, " ", t)
