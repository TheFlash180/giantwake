class_name Points
extends Node3D
## An orange post beside a magnet road. A kick in passing throws it over, and a piece of the road goes to its other place.

const REACH := 5.0
var moves: Slab
var arm: Node3D
var lamp: ShaderMaterial
var cool := 0.0
func _init(t: Transform3D, m: Material, what: Slab) -> void:
	transform = t; moves = what; lamp = Props.glow(Color(1.0, .56, .16), 1.0)
	var a := MeshInstance3D.new(); var c := CylinderMesh.new(); c.top_radius = .16; c.bottom_radius = .22; c.height = 2.6; a.mesh = c; a.material_override = m; a.position.y = .7; add_child(a)
	arm = Node3D.new(); arm.position.y = 2.0; add_child(arm); var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(.24, .24, 1.5); b.mesh = bm; b.position.z = -.6; b.material_override = m; arm.add_child(b)
	var s := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = .42; sm.height = .84; s.mesh = sm; s.position.z = -1.4; s.material_override = lamp; arm.add_child(s)
func kicked(p: Player) -> bool:
	if cool > 0.0 or p.global_position.distance_to(global_position + Vector3.UP) > REACH: return false
	cool = .5; moves.goal = 0.0 if moves.goal > .5 else 1.0; Sound.play("clang", global_position, 2, .9); Sound.play("clamp_break", moves.centre(), 0, 1.2, 40); Fx.burst("sparks", global_position + Vector3.UP * 2.0, Vector3.UP, 1.2); Fx.burst("shine", moves.centre(), Vector3.UP, 4.0); return true
func _process(dt: float) -> void:      # the arm lies along the road, or points up with it
	cool -= dt; arm.rotation.x = lerpf(arm.rotation.x, 1.1 if moves.goal > .5 else 0.0, 1.0 - exp(-10.0 * dt)); lamp.set_shader_parameter("power", 1.0 + .5 * sin(Time.get_ticks_msec() * .004))
