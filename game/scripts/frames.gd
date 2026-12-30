class_name MovingPart
extends AnimatableBody3D
## A solid piece of a giant. Physics sees a move one step late, so each piece remembers
## where physics thinks it is (seen) and where it now stands (now). Riders use both.

var seen := Transform3D.IDENTITY
var now := Transform3D.IDENTITY
var carry := Transform3D.IDENTITY   # what a rider's position is multiplied by this step
var giant: Node3D
var fresh := true
var of: MovingPart               # a railing belongs to the floor it stands on: that is what Burr rides

func _init() -> void:
	sync_to_physics = false
	collision_layer = 1 | 2; collision_mask = 0

func move_to(t: Transform3D) -> void:
	seen = now if not fresh else t
	fresh = false; now = t
	carry = now * seen.affine_inverse()
	global_transform = t

static func under(c: Object) -> MovingPart:
	var m := c as MovingPart; return m.of if m and m.of else m

func speed_at(p: Vector3, dt: float) -> Vector3:
	return (carry * p - p) / dt
