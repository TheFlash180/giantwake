class_name Hub
extends Node3D
## An empty hub in the shape of Burr's wheel. Burr rolls in, and is the missing cog: the right trigger turns the machine, the left one turns it back.
## `k` is how far it has been turned. It stays where it is left, unless it slips.

signal turned(k: float)
var on: MovingPart               # what it stands on
var t: Transform3D
var side := 1.0                  # for Player.take
var k := 0.0
var rate := .3                   # of the whole way, each second with the trigger all the way in
var slip := 0.0
var who: Player
var by: Array = []
var cool := 0.0
var left: Player                 # has just jumped out
var last := 0.0
var drum: Node3D
var lamp: ShaderMaterial

func _init(t_: Transform3D, mat: Material, rate_ := .3, slip_ := 0.0) -> void:
	t = t_; rate = rate_; slip = slip_; on = MovingPart.new(); on.move_to(Transform3D.IDENTITY); add_child(on); transform = Transform3D.IDENTITY
	lamp = Props.glow(Color(1.0, .56, .16), .5)
	for q in [[Vector3(-.62, .55, 0), Vector3(.28, 1.1, 1.7)], [Vector3(.62, .55, 0), Vector3(.28, 1.1, 1.7)], [Vector3(0, .8, -1.05), Vector3(1.52, 1.6, .4)]]:
		var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = q[1]; m.mesh = b; m.material_override = mat; m.transform = t * Transform3D(Basis.IDENTITY, q[0]); on.add_child(m)
		var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = q[1]; c.shape = s; c.transform = m.transform; on.add_child(c)
	drum = Node3D.new(); drum.transform = t * Transform3D(Basis.IDENTITY, Vector3(0, 2.1, -1.05)); add_child(drum)
	var r := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = .42; tm.outer_radius = .58; tm.rings = 24; tm.ring_segments = 8; r.mesh = tm; r.rotation.z = PI / 2; r.material_override = lamp; drum.add_child(r)
	var bar := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(.1, 1.0, .1); bar.mesh = bm; bar.material_override = lamp; drum.add_child(bar)

func seat(_s: float) -> Transform3D: return t * Transform3D(Basis.IDENTITY, Vector3(0, Player.R, -.15))
var turning_ := 0.0
var w := 0.0                     # how fast it goes round, for the sound (as a Clamp has it)
func turning() -> float: return turning_

func _physics_process(dt: float) -> void:
	cool = maxf(0.0, cool - dt); turning_ = 0.0
	if who and (who.grip != self or who.frozen): if who.grip == self: who.let_go()
	if who and who.grip != self:      # out it goes, backwards, and it is not caught again before it has been outside
		if not who.frozen: who.vel = t.basis.z * 6.0 + Vector3.UP * 5.5
		left = who; who = null; cool = .3
	if left and left.global_position.distance_to(t.origin) > 2.3: left = null
	if who == null:
		for p: Player in by:
			var l := t.affine_inverse() * p.global_position; var near := absf(l.x) < 1.15 and l.z > -.9 and l.z < 1.9 and l.y > -.3 and l.y < 1.6
			if not near: continue
			if p != left and p.wheel and cool <= 0.0 and p.grip == null and p.rope == null and not p.frozen and (p.wish_now().dot(-t.basis.z) > .2 or p.vel.dot(-t.basis.z) > 1.0): who = p; p.take(self); Sound.play("mag_on", p.global_position, -1, .8); p.ctl.rumble(.5, .6, .12); break
			elif not p.wheel: Game.main.prompt("roll", "Roll in and be the wheel")
	if who:
		var go := who.ctl.strength("roll") - who.ctl.strength("brake"); var was := k; k = clampf(k + go * rate * dt, 0.0, 1.0); turning_ = go if k != was else 0.0; Game.main.prompt("jump", "Out of the hub")
		if k != was: who.ctl.rumble(.14, .1, .05); if floorf(k * 12.0) != floorf(was * 12.0): Sound.play("ratchet", who.global_position, 0, 1.0 if go > 0.0 else .8, 12)
		elif absf(go) > .3 and was != last: Sound.play("clang", who.global_position, -5, .8, 10)      # it is at its end
		last = was
	w = absf(turning_) * 2.0
	if slip == 0.0 and turning_ == 0.0 and minf(k, 1.0 - k) < .05: k = move_toward(k, roundf(k), rate * .5 * dt)      # nearly at its end: it clicks home
	if who == null and slip > 0.0 and k > 0.0: k = maxf(0.0, k - slip * dt)
	drum.basis = t.basis * Basis(Vector3.RIGHT, -k * 9.0); lamp.set_shader_parameter("power", 1.6 if who else .35 + .25 * sin(Time.get_ticks_msec() * .003)); turned.emit(k)
func put_back() -> void: if who: who.let_go(); k = 0.0; turned.emit(k)
