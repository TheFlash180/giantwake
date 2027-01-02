class_name Track
extends Slab
## A piece of magnet road along a line of frames, standing still or moved as one (`way`, as every Slab).

const STEP := 1.25
const HALF := 3.0
const ACROSS := 4
var frames: Array[Transform3D] = []
func _init(f: Array[Transform3D], glow := Color(1.0, .56, .16), w := Callable()) -> void:
	var still := func(_k: float) -> Transform3D: return Transform3D.IDENTITY
	super(Transform3D.IDENTITY, Vector3.ONE, Vector3.ZERO, null, w if w.is_valid() else still)
	for c in get_children(): c.free()      # no block: a road in its place
	collision_layer = 1 | 2 | 4; frames = f
	var v: PackedVector3Array = []; var n: PackedVector3Array = []; var u: PackedVector2Array = []; var col: PackedColorArray = []; var ix: PackedInt32Array = []; var d := 0.0
	for i in f.size():
		if i > 0: d += f[i].origin.distance_to(f[i - 1].origin)
		for s in 2:      # above, and the same below for whoever looks up
			for c in ACROSS + 1: var k := float(c) / ACROSS; v.append(f[i].origin + f[i].basis.x * HALF * (k * 2.0 - 1.0) - f[i].basis.y * .3 * s); n.append(f[i].basis.y * (1.0 - 2.0 * s)); u.append(Vector2(k, d)); col.append(Color.WHITE)
		if i == 0: continue
		var a := (i - 1) * (ACROSS + 1) * 2; var b := i * (ACROSS + 1) * 2
		for c in ACROSS: ix.append_array([a + c, b + c, a + c + 1, a + c + 1, b + c, b + c + 1])
		var e := ACROSS + 1; for c in ACROSS: ix.append_array([a + e + c, a + e + c + 1, b + e + c, a + e + c + 1, b + e + c + 1, b + e + c])
		for q: int in [0, ACROSS]: ix.append_array([a + q, a + e + q, b + q, b + q, a + e + q, b + e + q] if q == 0 else [a + q, b + q, a + e + q, b + q, b + e + q, a + e + q])
		var s := CollisionShape3D.new(); var x := BoxShape3D.new(); var l := f[i].origin.distance_to(f[i - 1].origin); x.size = Vector3(HALF * 2.0, .3, l * 1.14); s.shape = x; var mid := f[i - 1].interpolate_with(f[i], .5); s.transform = mid * Transform3D(Basis.IDENTITY, Vector3(0, -.15, 0)); add_child(s)
	var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_TEX_UV] = u; arr[Mesh.ARRAY_COLOR] = col; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); var mi := MeshInstance3D.new(); mi.mesh = m; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/mag.gdshader"); sm.set_shader_parameter("glow", glow); mi.material_override = sm; add_child(mi)

## frames along p(t), t from a to b: as far apart as STEP, leaning by lean(t) towards the left
static func along(p: Callable, lean: Callable, a: float, b: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []; var total := 0.0; var o: Vector3 = p.call(a); var fine := 400; var at: Array[float] = [0.0]
	for i in fine: var q: Vector3 = p.call(lerpf(a, b, (i + 1.0) / fine)); total += q.distance_to(o); at.append(total); o = q
	var rows := maxi(2, ceili(total / STEP)); var j := 0
	for r in rows + 1:
		var want := total * r / rows
		while j < fine - 1 and at[j + 1] < want: j += 1
		var t := lerpf(a, b, (j + clampf((want - at[j]) / maxf(at[j + 1] - at[j], 1e-6), 0.0, 1.0)) / fine); var e := (b - a) * .004
		var f: Vector3 = ((p.call(t + e) as Vector3) - (p.call(t - e) as Vector3)).normalized(); out.append(Transform3D(Basis.looking_at(f, Vector3.UP).rotated(f, -(lean.call(t) as float)), p.call(t)))
	return out
func centre() -> Vector3: return now * frames[frames.size() / 2].origin
