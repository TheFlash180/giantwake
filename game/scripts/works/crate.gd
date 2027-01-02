class_name Crate
extends MovingPart
## A box Burr can push, kick and pull along, that falls, floats, rides on what it stands on and weighs things down.
## It moves by its own few rules, one direction at a time, and not as loose physics: it never tips, jams or shivers,
## and where it stands is all there is to save or to send.

const WALK := 3.4               # how fast it goes before a push
const TOW := 4.2
const KICK := 9.5
var size := 1.5
var home: Transform3D
var v := Vector3.ZERO
var ring: Node3D                # where the tether takes hold
var floats := false
var rests := false
var by: Array = []              # everyone who can push it
var ray := PhysicsRayQueryParameters3D.new()

func _init(t: Transform3D, mat: Material, s := 1.5) -> void:
	super(); size = s; home = t; process_physics_priority = 5; collision_mask = 1
	var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3.ONE * s; m.mesh = b; m.material_override = mat; add_child(m)
	var c := CollisionShape3D.new(); var q := BoxShape3D.new(); q.size = Vector3(s, s - .04, s); c.shape = q; c.position.y = .02; add_child(c)
	ring = Node3D.new(); ring.position.y = s * .5 + .3      # on top, so it can be seen from a ledge above
	var tor := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = .2; tm.outer_radius = .3; tm.rings = 16; tm.ring_segments = 8; tor.mesh = tm; tor.rotation.x = PI / 2; tor.material_override = mat; ring.add_child(tor)
	ring.set_meta("pull", true); ring.set_meta("tow", TOW * 1.05); add_child(ring); ring.add_to_group("anchor"); ray.collision_mask = 1; ray.exclude = [get_rid()]
func _enter_tree() -> void: move_to(home)
func put_back() -> void: v = Vector3.ZERO; fresh = true; move_to(home)
func kicked(p: Player) -> bool:
	var d := global_position - p.global_position; if absf(d.y) > size * .5 + .8 or Vector2(d.x, d.z).length() > size * .5 + 1.9: return false
	if p.face.dot(d.slide(Vector3.UP).normalized()) < .55: return false
	var a := _along(p.face); v += a * KICK; p.vel *= .2; Sound.play("clang", global_position, 0, .7); Fx.burst("sparks", p.global_position + p.face * .6, -p.face, .8); return true

## the nearest of its four ways
func _along(d: Vector3) -> Vector3:
	var x := global_basis.x; var z := global_basis.z; var a := d.dot(x); var b := d.dot(z); return x * signf(a) if absf(a) > absf(b) else z * signf(b)

func _physics_process(dt: float) -> void:
	var t := now; global_transform = t; var ss := get_world_3d().direct_space_state
	# what it stands on takes it along
	ray.from = t.origin; ray.to = t.origin - Vector3.UP * (size * .5 + .25); var h := ss.intersect_ray(ray); var on: MovingPart = null; rests = not h.is_empty()
	if h: on = h.collider as MovingPart
	if on: global_transform = on.carry * global_transform
	if h: var sit: float = h.position.y + (on.carry.origin.y if on and on.carry.basis.is_equal_approx(Basis.IDENTITY) else 0.0) + size * .5 - global_position.y; if sit > .002 and sit < .5: global_position.y += sit      # never sunk into what carries it
	for p: Player in by: _hands(p, dt)
	var w: WorksWorld = Game.world as WorksWorld; var pool := w.pool_at(global_position) if w else null; floats = false
	var top := pool.y if pool else -1e6; var under := clampf((top - (global_position.y - size * .5)) / size, 0.0, 1.0)
	v.y -= 25.0 * dt
	if under > 0.0: floats = true; v.y += 25.0 * dt * under / .55; v.y *= exp(-5.0 * dt)
	var flat := Vector3(v.x, 0, v.z).move_toward(Vector3.ZERO, (2.2 if floats and not rests else 15.0) * dt); v = Vector3(flat.x, maxf(v.y, -30.0), flat.z)
	for a: Vector3 in [Vector3(0, v.y, 0), global_basis.x * flat.dot(global_basis.x), global_basis.z * flat.dot(global_basis.z)]:
		if a.length_squared() < 1e-8: continue
		var c := move_and_collide(a * dt, false, .01)
		if c and c.get_normal().dot(a.normalized()) < -.5:
			if a.y != 0.0:
				if v.y < -7.0: Sound.play("clang", global_position, -2, .55); Fx.burst("puff", global_position - Vector3.UP * size * .5, Vector3.UP, 1.4)
				v.y = 0.0
			else: v -= a
	var to := global_transform; global_transform = t; move_to(to)

func _hands(p: Player, _dt: float) -> void:
	if p.frozen or p.grip: return
	var d := p.global_position - global_position; var l := global_basis.inverse() * d; var w := p.wish_now(); var gap := size * .5 + .62
	if p.rope == ring:      # on the line: it follows the way Burr walks, one of its four ways at a time, so it can be led along a channel from the bank
		var f := d.slide(Vector3.UP)
		if w.length() > .2 and f.length() > size * .5 + 1.2 and w.dot(f.normalized()) > .2:
			var a := _along(w); v = Vector3(0, v.y, 0) + (a if f.dot(a) > .1 else _along(f)) * TOW
		elif w.length() <= .2 and f.length() > 4.6: v = Vector3(0, v.y, 0) + _along(f) * TOW * .7      # Burr stands: the line comes in
		return
	if p.ride == self or absf(l.y) > size * .5 + .35 or absf(l.x) > gap or absf(l.z) > gap: return
	var on_x := absf(l.x) > absf(l.z); if (absf(l.z) if on_x else absf(l.x)) > size * .5 + .1: return
	var n := -(global_basis.x * signf(l.x) if on_x else global_basis.z * signf(l.z)); var push := w.dot(n); var into := p.world_vel().dot(n)
	if push > .5: v = Vector3(0, v.y, 0) + n * maxf(maxf(WALK * push, minf(into * .55, 11.0) if p.wheel else 0.0), v.dot(n))
