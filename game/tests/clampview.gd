extends "res://tests/base.gd"
## How much room the camera has at every clamp: Burr comes up to it from eight sides and stands there. tools/test.sh clampview
func run() -> void:
	Game.S.met = Game.ORDER.duplicate(); p.can_tether = true; var poor := 0
	for id: String in m.levels:
		for i in m.levels[id].clamps.size():
			var c: Clamp = m.levels[id].clamps[i]; var out := []; var wheel: bool = c.at().basis.y.y < .6
			for a in 8:
				var t: Transform3D = c.at(); var d := t.basis * Vector3(sin(a * PI / 4), 0, cos(a * PI / 4)) * 3.2; var o := t.origin + d
				var h: Dictionary = p._ray(o + t.basis.y * 1.4, o - t.basis.y * 1.6, 1)
				if h.is_empty(): out.append("  -- "); continue      # nothing to stand on
				p.put(h.position + h.normal * (.6 if wheel else .8), -d, h.collider as MovingPart)
				if wheel: p.wheel = true; p.up = h.normal; p.mag = true
				p.ctl.fake = {"roll": .5, "brake": 1.0, "wish": -d.normalized() * .05} if wheel else {}; m.cam.snap(); await secs(2.0)
				if p.global_position.distance_to(c.at().origin) > 6.0: out.append(" off "); continue
				var cam: float = m.cam.cam.global_position.distance_to(p.global_position); var hid: bool = m.cam._hidden(p.get_world_3d().direct_space_state, c.at().origin + c.at().basis.y * 1.2, m.cam.cam.global_position); out.append("%4.1f%s" % [cam, "h" if hid else " "]); poor += int(cam < 2.6)
			print("    %-9s %d %-6s %s" % [id, i, "wheel" if wheel else "legs", " ".join(out)])
	check(poor == 0, "the camera has room at every clamp (%d places without)" % poor)
