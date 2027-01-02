class_name Plate
extends Node3D
## A plate that wants something heavy on it. Burr will do, but Burr can't stay.

signal pressed(on: bool, stays: bool)      # stays: by something that will not walk away
var size := 2.0
var down := false
var stays := false
var things: Array = []          # crates
var by: Array = []
var top: MeshInstance3D
var lamp: ShaderMaterial
func _init(at: Vector3, s := 2.0) -> void:
	position = at; size = s; lamp = Props.glow(Color(.4, .85, 1.0), .5); top = MeshInstance3D.new(); var b := BoxMesh.new(); b.size = Vector3(s, .12, s); top.mesh = b; top.material_override = lamp; add_child(top)
func _over(p: Vector3, reach: float) -> bool: var d := p - global_position; return absf(d.x) < size * .5 and absf(d.z) < size * .5 and d.y > -.1 and d.y < reach
func _physics_process(_dt: float) -> void:
	var box := things.any(func(c: Crate): return c.rests and _over(c.now.origin - Vector3.UP * c.size * .5, .22)); var on := box or by.any(func(p: Player): return p.grounded and _over(p.global_position, 1.0))
	if on == down and box == stays: return
	if on != down: top.position.y = -.05 if on else 0.0; lamp.set_shader_parameter("power", 1.8 if on else .5); Sound.play("clang", global_position, -2, 1.3 if on else .9)
	down = on; stays = box; pressed.emit(on, box)
