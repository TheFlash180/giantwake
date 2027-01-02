class_name Mite
extends RefCounted
## A rust-eater that patrols a magnet road. Knocks Burr loose; a kick or real speed knocks it off.

var lv: Level
var g: Giant
var node: Node3D
var legs := []
var eye: ShaderMaterial
var path: Array[Transform3D] = []      # in the giant's space
var start: Transform3D
var s := 0.0
var dir := 1.0
var alive := true
var back := 0.0
var clock := randf() * 9.0
var hurt := 0.0

func _init(l: Level, giant: Giant, t: Transform3D) -> void:
	lv = l; g = giant; start = t; eye = Props.glow(Color(1.0, .22, .06), .9)
	node = Node3D.new(); node.transform = t; g.hull.add_child(node); node.add_child(Props.make("mite")); node.add_child(Props.make("mite_eye", eye))
	for i in 6:
		var h := Node3D.new(); h.position = Vector3((-.22 if i % 2 else .22), .1, (i / 2 - 1) * .36); h.rotation.y = PI if i % 2 else 0.0; node.add_child(h); h.add_child(Props.make("mite_leg")); legs.append(h)

func at() -> Vector3: return g.hull.now * node.transform * Vector3(0, .5, 0)

func _trace() -> void:
	# feel along the road, both ways, and remember it
	var sp := g.get_world_3d().direct_space_state; var hullt := g.hull.seen
	var walk := func(sg: float) -> Array:
		var out := []; var t := hullt * start; var p := t.origin; var up := t.basis.y; var f := -t.basis.z * sg
		for i in 24:
			f = (f - up * f.dot(up)).normalized(); var n := p + f * .5; var ok := false
			for tr in [[n + up * .7, n - up * .9], [n - up * .8 + f * .1, n - up * .8 - f * 1.0]]:
				var q := PhysicsRayQueryParameters3D.create(tr[0], tr[1], 4); var h := sp.intersect_ray(q)
				if h and h.collider.giant == g and h.collider == g.hull_parts[1]:
					var sd := PhysicsRayQueryParameters3D.create(h.position + h.normal * .5, h.position + h.normal * .5 + f * .9, 1); if sp.intersect_ray(sd) and tr[0] == n + up * .7: break
					p = h.position; var ax := up.cross(h.normal); if ax.length() > .001: f = f.rotated(ax.normalized(), up.angle_to(h.normal))
					up = h.normal; ok = true; break
			if not ok: break
			if lv.perches.any(func(q): return q.g == g and (g.hull.seen * q.t.origin).distance_to(p) < 3.4): break      # a lamp is a safe place
			out.append(hullt.affine_inverse() * Transform3D(Basis.looking_at(f * sg, up), p))
		return out
	var a: Array = walk.call(-1.0); a.reverse(); path.clear()
	for t in a: path.append(t)
	path.append(start); s = path.size() - 1.0
	for t in walk.call(1.0): path.append(t)

func step(dt: float, p: Player) -> void:
	if not alive:
		back -= dt
		if air > 0.0: _tumble(dt)
		if back < 0.0 and p.global_position.distance_to(g.hull.now * start.origin) > 45.0: alive = true; node.top_level = false; node.transform = start; node.visible = true; node.reset_physics_interpolation()
		return
	if path.is_empty():
		if p.global_position.distance_to(g.hull.now * start.origin) > 90.0: return
		_trace()
	clock += dt; hurt = maxf(0.0, hurt - dt); var o := at(); var d := p.global_position - o; var close := d.length() < 13.0
	if path.size() > 2:
		var v := 2.2 if not close else 4.6
		if close: var i0 := clampi(int(s), 0, path.size() - 2); var fw := g.hull.now.basis * (path[i0 + 1].origin - path[i0].origin); dir = signf(fw.dot(d)) if absf(fw.dot(d)) > .05 else dir
		if hurt <= 0.0: s += dir * v * dt / .5
		if s <= 0.0: s = 0.0; dir = 1.0
		if s >= path.size() - 1.001: s = path.size() - 1.001; dir = -1.0
		var i := int(s); var t := path[i].interpolate_with(path[i + 1], s - i); if dir < 0.0: t.basis = t.basis * Basis(Vector3.UP, PI)
		t.basis = node.transform.basis.orthonormalized().slerp(t.basis.orthonormalized(), 1.0 - exp(-10.0 * dt)); node.transform = t
	for i in 6: legs[i].rotation.z = sin(clock * 17.0 + i * 2.1) * .28; legs[i].rotation.y = (PI if i % 2 else 0.0) + cos(clock * 17.0 + i * 2.1) * .3
	eye.set_shader_parameter("power", .9 + (1.2 * absf(sin(clock * 9.0)) if close else 0.0))
	var kicks := p.kick_t > .1 and not p.wheel
	if d.length() < (1.95 if kicks else 1.45) and not p.frozen:
		if p.kick_t > 0.0 or (p.wheel and p.rushing()): die(p); return
		if hurt > 0.0 or p.hearts.safe > 0.0: return
		hurt = 1.2; var up := g.hull.now.basis * node.transform.basis.y
		p.knock(d.normalized() * 6.0 + up * 6.5); p.hearts.take(); Sound.play("mite_hit", o, 3); Fx.burst("sparks", o + d * .5, up)

## off it goes: away from the boot, turning over and over, off one or two surfaces, and to pieces
var air := 0.0
var fly := Vector3.ZERO
var turn := Vector3.RIGHT
var hits := 0
func die(p: Player) -> void:
	p.hearts.give(); alive = false; back = 40.0; Game.S.mites += 1; Game.dirty = true; var o := at(); var up := (g.hull.now.basis * node.transform.basis.y).normalized()
	var away := o - p.global_position; away = (away - up * away.dot(up)).normalized() if away.length() > .05 else p.face
	var fc := p.face.slide(up); away = (away + (fc.normalized() * 1.2 if fc.length() > .3 else Vector3.ZERO)).normalized(); if away.length() < .5: away = up      # along the road, never into it
	var side := up.cross(away).normalized() if absf(up.dot(away)) < .9 else node.global_basis.x.normalized()
	fly = away * clampf(15.0 + p.vel.dot(away) * .5, 15.0, 34.0) + up * randf_range(7.5, 10.0) + side * randf_range(-3.0, 3.0); turn = (side * -1.0 + away * randf_range(-.4, .4)).normalized(); air = 1.5; hits = 0
	var gt := g.hull.now * node.transform; node.top_level = true; node.global_transform = gt; node.reset_physics_interpolation()
	Sound.play("mite_die", o, 3); Fx.burst("sparks", o, (away + up).normalized(), 1.6); Fx.shock(o - away * .5, away, 1.3); Fx.burst("dust", o, up, .7); lv.main.cam.shake = maxf(lv.main.cam.shake, .3); p.ctl.rumble(.8, 1.0, .18); p.charge = minf(p.charge_max, p.charge + .6); lv.main.hold(.07)

func _tumble(dt: float) -> void:
	air -= dt; fly += Vector3.DOWN * 26.0 * dt; var mid := node.global_basis.y.normalized() * .4; var a := node.global_position + mid; var b := a + fly * dt
	var q := PhysicsRayQueryParameters3D.create(a, b + fly.normalized() * .4, 1 | 4); var h := g.get_world_3d().direct_space_state.intersect_ray(q)
	if h:
		hits += 1; fly = fly.bounce(h.normal) * .5; b = h.position + (h.normal as Vector3) * .42; Fx.burst("sparks", h.position, h.normal, .8); Sound.play("mite_hit", h.position, -4)
		if hits > 1: air = 0.0
	var nb := Basis(turn, 15.0 * dt) * node.global_basis; node.global_transform = Transform3D(nb, b - nb.y.normalized() * .4)      # it turns about its middle
	for i in 6: legs[i].rotation.z = lerpf(legs[i].rotation.z, -1.1, 1.0 - exp(-9.0 * dt)) + sin(air * 60.0 + i) * .08      # drawn in, still kicking
	eye.set_shader_parameter("power", 1.6 * maxf(sin(air * 40.0), 0.0))
	if air <= 0.0: node.visible = false; Fx.burst("sparks", b, Vector3.UP, 1.3); Fx.burst("dust", b, Vector3.UP, 1.0); Sound.play("mite_hit", b, 0)
