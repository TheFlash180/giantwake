extends "res://tests/journey.gd"
## Leaving for the title at every awkward moment, and beginning again. Each time all is well, and the log stays clean.
func run() -> void:
	wipe(); Game.testing = false; Game.set_.slot = 1; Game.S = Game.FRESH.duplicate(true); Game.S.awake = ["marrow", "wether", "widow"]; Game.S.met = Game.ORDER.duplicate(); Game.S.played = 900.0; Game.dirty = true; var old := Game.main.get_instance_id(); m.restart(); await fresh(old)
	for what in ["rope on a pin", "winding", "just kicked", "springboard", "chair", "photo", "run", "waking", "travel", "round", "ending"]:
		await go_on(); print(" ", what); var was: Dictionary = {"awake": Game.S.awake.duplicate()}
		match what:
			"rope on a pin": var c: Clamp = m.levels.thresher.clamps[0]; var t := c.at(); p.put(t.origin + t.basis.z * 2.0 + Vector3.UP, -t.basis.z, c.on); await secs(.5); p.ctl.fake = {"tether": 1.0}; await secs(.2); p.ctl.fake["wish"] = t.basis.z; await secs(.3); check(p.rope != null and p.haul, "the rope is on")
			"winding":
				var c: Clamp = m.levels.heron.clamps[0]; var t := c.at(); p.ctl.fake = {"roll": 1.0}; p.put(t.origin + t.basis.z * 2.6 + t.basis.y * .62, -t.basis.z, c.on)
				for i in 90: p.ctl.fake["wish"] = -c.at().basis.z; await tick()
				check(p.grip == c, "on the roller")
			"just kicked":
				var c: Clamp = m.levels.heron.clamps[0]
				for i in 3: c._out()
				m.levels.heron._snap(c, p.global_position)      # in the short stop of the last blow
			"springboard": Game.S.awake.append("thresher"); m.yard._throw(m.yard.boards[0], p); await secs(1.5); check(p.frozen, "in the air"); Game.S.awake.erase("thresher")
			"chair": m.rest.sit(); await secs(3.0); check(m.rest.sitting, "sitting")
			"photo": m.photo(true); await secs(.4)
			"run": m.runs.begin(1); await secs(1.0)
			"waking": var l: Level = m.levels.thresher; p.put(l.world_at(l.heart.g, l.heart.t).origin + Vector3(2, 1, 0), Vector3.LEFT, l.heart.g.hull); await secs(.2); l.wake(); await until(func(): return l.wt > 13.0); was.awake.append("thresher")
			"travel": m.travel({"giant": "marrow"})
			"round": Game.S.awake = Game.ORDER.duplicate(); was.awake = Game.S.awake; m.finale.begin(); await until(func(): return not p.frozen); await secs(1.0)
			"ending": Game.S.awake = Game.ORDER.duplicate(); was.awake = Game.S.awake; await m.finale.begin(); await secs(.5); m.finale._end(); await secs(5.0)
		old = Game.main.get_instance_id(); m.restart(); await fresh(old); check(Engine.time_scale == 1.0 and not get_tree().paused and Game.S.awake == was.awake, "as it was"); var new := ear.heard.slice(said); said = ear.heard.size(); check(new.is_empty(), "a clean log" if new.is_empty() else "in the log: " + "; ".join(new))
	wipe()
