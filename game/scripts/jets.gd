class_name Jets
extends Node3D
## Two small jets under Burr, burning while the sail is out: they show that it is gliding, which way it is pushing, and how hard.

var p: Player
var core: Node3D
var on := 0.0
var flames := []
var lamp: OmniLight3D
var smoke: GPUParticles3D

func _init(player: Player, body: Node3D) -> void: p = player; core = body

func _ready() -> void:
	top_level = true; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; process_priority = 21      # after Burr has moved
	var cone := CylinderMesh.new(); cone.top_radius = .115; cone.bottom_radius = .035; cone.height = 1.0; cone.radial_segments = 20; cone.rings = 6; cone.cap_top = false; cone.cap_bottom = false
	var nozzle := CylinderMesh.new(); nozzle.top_radius = .075; nozzle.bottom_radius = .115; nozzle.height = .13; nozzle.radial_segments = 20; nozzle.cap_bottom = false
	var iron := StandardMaterial3D.new(); iron.albedo_color = Color(.09, .085, .08); iron.metallic = .8; iron.roughness = .5; iron.cull_mode = BaseMaterial3D.CULL_DISABLED
	for s in [-1.0, 1.0]:
		var hold := Node3D.new(); add_child(hold); var n := MeshInstance3D.new(); n.mesh = nozzle; n.material_override = iron; hold.add_child(n)
		var f := MeshInstance3D.new(); f.mesh = cone; f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; var m := ShaderMaterial.new(); m.shader = load("res://shaders/jet.gdshader"); m.set_shader_parameter("seed", s * 3.7); f.material_override = m; hold.add_child(f)
		flames.append([hold, n, f, m, s])
	lamp = OmniLight3D.new(); lamp.light_color = Color(1.0, .62, .28); lamp.omni_range = 5.0; lamp.light_energy = 0.0; lamp.shadow_enabled = false; add_child(lamp)
	smoke = Fx.it._burst(46, .75, Fx.it.puff, Color(.86, .84, .8, .20), Vector2(.14, .6), Vector2(.4, 1.0), 14.0, Vector3(0, -2.0, 0), 1.2, false); smoke.one_shot = false; smoke.explosiveness = 0.0; smoke.emitting = false; add_child(smoke)
	p.gliding_changed.connect(func(g: bool): if g: Sound.play("thrust", Vector3.INF, -6); Fx.burst("puff", global_position - Vector3.UP * .4, Vector3.DOWN, .8))
	visible = false

func _process(dt: float) -> void:
	on = move_toward(on, 1.0 if p.gliding else 0.0, dt * (9.0 if p.gliding else 5.0)); visible = on > .01; smoke.emitting = p.gliding
	if not visible: return
	global_position = core.global_position; var flat := Vector3(p.vel.x, 0, p.vel.z); var push := clampf(flat.length() / p.GLIDE, 0, 1)
	# they blow down to hold it up, and backwards to drive it on
	var fw := flat.normalized() if flat.length() > .5 else p.face; var dir := (Vector3.DOWN * lerpf(1.0, .62, push) - fw * push * .95 + Vector3.DOWN * p.wind_lift * -.02).normalized()
	var side := core.global_basis.x.normalized(); var y := -dir; var x := (side - y * side.dot(y)).normalized(); var b := Basis(x, y, x.cross(y))
	for q in flames:
		var hold: Node3D = q[0]; var at: Vector3 = core.global_basis.orthonormalized() * Vector3(q[4] * .20, -.27, .10)
		hold.global_transform = Transform3D(b, core.global_position + at); (q[1] as Node3D).scale = Vector3.ONE * minf(on * 1.6, 1.0)
		var ln := (.55 + push * .55 + randf() * .10) * on; (q[2] as Node3D).position = Vector3(0, -.05 - ln * .5, 0); (q[2] as Node3D).scale = Vector3(1.0, ln, 1.0); (q[3] as ShaderMaterial).set_shader_parameter("power", on)
	lamp.global_position = core.global_position + dir * .8; lamp.light_energy = on * (1.1 + randf() * .25)
	smoke.global_position = core.global_position + dir * .9
