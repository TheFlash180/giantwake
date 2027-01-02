class_name Pool
extends Node3D
## A basin: its water stands as high as it is told, and finds its way there.

var box: AABB                   # the whole basin, from its floor to its rim
var y := 0.0                    # where the water stands
var goal := 0.0
var flow := 2.2                 # metres a second
var node: MeshInstance3D

func _init(b: AABB, at: float) -> void:
	box = b; y = at; goal = at; node = MeshInstance3D.new(); var p := PlaneMesh.new(); p.size = Vector2(b.size.x, b.size.z); node.mesh = p; node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new(); m.albedo_color = Color(.10, .42, .44, .72); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.roughness = .06; m.metallic = .1; node.material_override = m; add_child(node); _show()
func holds(p: Vector3) -> bool: return p.x > box.position.x and p.x < box.end.x and p.z > box.position.z and p.z < box.end.z and p.y > box.position.y - .5 and p.y < box.end.y + 30.0
func _physics_process(dt: float) -> void: if y != goal: y = move_toward(y, goal, flow * dt); _show()
func _show() -> void: node.position = Vector3(box.get_center().x, y, box.get_center().z); node.visible = y > box.position.y + .02
