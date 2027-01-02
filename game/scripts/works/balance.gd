class_name Balance
extends Node3D
## Two floors on one rope: what is heavier on the left goes down, and the right goes up by as much. Left alone they stand level.

const BURR := 2.0
const CRATE := 1.5
var left: Slab
var right: Slab
var things: Array = []          # crates
var by: Array = []
var u := 0.0                    # how far the left one is down
var goal := 0.0
var size: Vector3
var deep: float
var beam: Node3D
var ropes: Array[MeshInstance3D] = []
func _init(l: Vector3, r: Vector3, s: Vector3, way: float, m: Material) -> void:
	size = s; deep = way; left = Slab.new(Transform3D(Basis.IDENTITY, l), s, Vector3.ZERO, m, func(k: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3.DOWN * way * k)); right = Slab.new(Transform3D(Basis.IDENTITY, r), s, Vector3.ZERO, m, func(k: float) -> Transform3D: return Transform3D(Basis.IDENTITY, Vector3.UP * way * k))
	for q in [left, right]: q.speed = .7; add_child(q)
	beam = Node3D.new(); beam.position = (l + r) * .5 + Vector3.UP * (way + 7.0); add_child(beam); var b := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(absf(r.x - l.x), .5, .5); b.mesh = bm; b.material_override = m; beam.add_child(b)
	for i in 2: var o := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = .07; cm.bottom_radius = .07; cm.height = 1.0; cm.radial_segments = 8; o.mesh = cm; o.material_override = m; add_child(o); ropes.append(o)
func _on(s: Slab, p: Vector3) -> bool: var d := p - s.now.origin; return absf(d.x) < size.x * .5 and absf(d.z) < size.z * .5 and d.y > -.2 and d.y < 1.6
func _load(s: Slab) -> float:
	var w := 0.0
	for c: Crate in things: if c.rests and _on(s, c.now.origin): w += CRATE
	for p: Player in by: if p.ride == s or p.grounded and _on(s, p.global_position): w += BURR
	return w
func _physics_process(_dt: float) -> void:
	var was := goal; goal = 1.0 if _load(left) > _load(right) + .01 else 0.0
	if goal != was: Sound.play("ratchet", left.global_position, 2, .7)
	left.goal = goal; right.goal = goal; u = left.k
	for i in 2:      # the ropes end where the beam's ends are
		var s: Slab = [left, right][i]; var top := beam.position + Vector3((-1.0 if i == 0 else 1.0) * absf(right.from.origin.x - left.from.origin.x) * .5, 0, 0); var lean := (-.9 if i == 0 else .9) * (u - .5) * 2.0; top.y += lean; var foot := s.now.origin; ropes[i].position = (top + foot) * .5; (ropes[i].mesh as CylinderMesh).height = maxf(top.y - foot.y, .1)
	beam.rotation.z = (u - .5) * 2.0 * .9 / (absf(right.from.origin.x - left.from.origin.x) * .5)
