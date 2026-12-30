extends "res://tests/base.gd"
## Pressing once instead of holding: the sail and the tether.
func tap(a: String, was := 0.0) -> void:
	p.ctl.fake[a + "!"] = true; p.ctl.fake[a] = 1.0; await tick(); await tick(); await tick(); p.ctl.fake.erase(a); p.ctl.fake.erase(a + "!"); await tick(); await secs(was)
func run() -> void:
	Game.S.awake = ["marrow", "thresher", "heron", "wether"]; m.apply_gifts(); check(p.can_glide and p.can_tether, "it has a sail and a tether")
	for on in [false, true]:
		Game.set_.taps = on; var at: Vector3 = m.ground(Game.world.start.x, Game.world.start.y, 40.0); p.ctl.fake = {}; p.put(at, Vector3.FORWARD); p.vel = Vector3.ZERO; await secs(.6)
		p.hops = p.air_hops; await tap("jump", .9); check(p.gliding == on, "%s: a press in the air, let go: %s" % ["press" if on else "hold", "it sails" if p.gliding else "it falls"])
		if on:
			while p.hops > 0: await tap("jump", .6)
			check(p.gliding, "a last hop, and it still sails"); await tap("jump", .2); check(not p.gliding, "a press closes it"); await tap("jump", .2); check(p.gliding, "and one more opens it"); while not p.grounded: await tick()
			await secs(.2); await tap("jump", .5); check(not p.gliding and not p.sail, "down on the ground it is closed, and a jump is only a jump")
		var ho: Node3D = m.yard.posts[3].hook; p.ctl.fake = {}; p.put(ho.global_position + Vector3(0, -7, 6), Vector3.FORWARD); await secs(.25); var had := p.aim != null; await tap("tether", .1); check(had and (p.rope != null) == on, "a press at a hook, let go: %s" % ("on the rope" if p.rope else "off it"))
		if on: await tap("tether", .1); check(p.rope == null, "a press lets go")
	Game.set_.taps = true; var c: Clamp = m.levels.thresher.clamps[0]; var t := c.at(); p.ctl.fake = {}; p.put(t.origin + t.basis.z * 2.0 + Vector3.UP, -t.basis.z, c.on); await secs(.5); await tap("tether", .3); check(p.rope != null and p.haul, "a pin, taken with a press"); await tap("tether", .2); check(p.rope == null, "and let go with one"); Game.set_.taps = false
