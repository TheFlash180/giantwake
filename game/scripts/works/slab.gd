class_name Slab
extends MovingPart
## A solid piece that goes from one place to another: a gate, a lift, a ramp, a bridge. `k` is how far it has gone.

var from: Transform3D
var way: Callable               # k -> where it stands, seen from `from`
var k := 0.0
var goal := 0.0
var speed := 1.0                # of its whole way, each second
func _init(t: Transform3D, size: Vector3, off: Vector3, mat: Material, w: Callable) -> void:
	super(); from = t; way = w; var m := MeshInstance3D.new(); var b := BoxMesh.new(); b.size = size; m.mesh = b; m.position = off; m.material_override = mat; add_child(m)
	var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = size; c.shape = s; c.position = off; add_child(c)
func centre() -> Vector3: return now.origin
func _enter_tree() -> void: move_to(from * (way.call(k) as Transform3D))
func _physics_process(dt: float) -> void: k = move_toward(k, goal, speed * dt); move_to(from * (way.call(k) as Transform3D))
