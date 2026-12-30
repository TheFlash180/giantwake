extends "res://tests/base.gd"
## Up Marrow's leg with the stick alone, held forward, with the view leaning fully, half and not at all: the same push must go up the same road.
func run() -> void:
	var g: Giant = m.giants.marrow; var got := []; Game.S.met.append("marrow")
	for k in [1.0, .5, 0.0]:
		m.cam.tilt = k; var l := g.legs[0]; var out: Vector3 = -(l.parts[0][0] as MovingPart).now.basis.z; out.y = 0; out = out.normalized(); var a := l.at + out * 26.0; p.put(m.ground(a.x, a.z, 1.0), -out); await secs(.4)
		p.ctl.fake = {"roll": 1.0, "move": Vector2(0, -1)}; var top := -1e9; var t := 0.0; var lean := 0.0; var mags := 0.0
		while t < 9.0:
			await tick(); t += 1.0 / 60; if Game.has("trace") and int(t * 60) % 30 == 0: print("  %.1f %s v %.1f wheel %s pad %s hit %s" % [t, p.global_position.snapped(Vector3.ONE * .1) - l.at.snapped(Vector3.ONE * .1), p.vel.length(), p.wheel, p.ctl.pad, p._ray(p.global_position, p.global_position + p.face * 2.0).get("collider")])
			top = maxf(top, p.global_position.y - l.at.y); if p.mag: mags += 1.0 / 60; lean = maxf(lean, rad_to_deg(m.cam.frame.y.angle_to(Vector3.UP)))
		got.append(top); check(top > 15.0, "lean %.1f: %.0f m up, %.1f s on the road, the view leaned %.0f degrees at most" % [k, top, mags, lean])
	p.ctl.fake = {}; m.cam.tilt = 1.0
