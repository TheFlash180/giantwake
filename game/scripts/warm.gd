class_name Warm
extends Node3D
## Behind the loading picture, everything the game can show is drawn once, as small as a grain of sand, right before the eye.
## A graphics card has to prepare each kind of surface the first time it is drawn, and that is a hitch: better here than at the first broken clamp.

static var kept := []          # shaders nobody holds on to otherwise

static var took := 0           # thousandths of a second, for the proof
static func up(main: Node, boot: Boot) -> void:
	var t := Time.get_ticks_msec()
	var w := Warm.new(); w.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; main.cam.cam.add_child(w); w.position = Vector3(0, 0, -3); w._all(main)
	# a few at a time, so the bar goes on: on a slow machine each of these pictures can take seconds
	for i in 4:
		for j in range(i, w.grains.size(), 4): w.grains[j].visible = true
		boot.to(.88 + .03 * i); await main.get_tree().process_frame
	Fx.it._rain = 0.0; Fx.it._snow = 0.0; Fx.it._motes = 0.0; w.queue_free(); boot.to(1.0); took = Time.get_ticks_msec() - t

func _all(main: Node) -> void:
	if Props.meshes.is_empty(): Props._load()
	var g := Props.glow(Color.BLACK, 0.0)
	for k in Props.meshes:
		if k in Life.KINDS: continue      # these have their own surfaces, and stand in the valley already
		var m: Mesh = Props.meshes[k]
		var mi := MeshInstance3D.new(); mi.mesh = m; _grain(mi, m.get_aabb().size.length())
		for i in m.get_surface_count(): mi.set_surface_override_material(i, g if m.surface_get_material(i) and m.surface_get_material(i).resource_name == "glow" else Props.hull_mat())
	# the road of the Round, its bars, beads and hoop of light
	var road := ShaderMaterial.new(); road.shader = load("res://shaders/aurora_road.gdshader"); kept = [road.shader]; var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = PackedVector3Array([Vector3.ZERO, Vector3.RIGHT, Vector3.UP]); a[Mesh.ARRAY_NORMAL] = PackedVector3Array([Vector3.BACK, Vector3.BACK, Vector3.BACK]); a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2.ZERO, Vector2.RIGHT, Vector2.DOWN]); a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2])
	var strip := ArrayMesh.new(); strip.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	for q in [[strip, road], [BoxMesh.new(), g], [TorusMesh.new(), g]]: var mi := MeshInstance3D.new(); mi.mesh = q[0]; mi.material_override = q[1]; _grain(mi, 2.0)
	var mm := MultiMeshInstance3D.new(); mm.multimesh = MultiMesh.new(); mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D; mm.multimesh.mesh = SphereMesh.new(); mm.multimesh.instance_count = 1; mm.multimesh.set_instance_transform(0, Transform3D.IDENTITY); mm.material_override = g; _grain(mm, 1.0)
	# one of every burst, and a little of every weather
	for n in Fx.it.pools: Fx.burst(n, global_position, Vector3.UP, .001)
	Fx.it._rain = .3; Fx.it._snow = .3; Fx.it._motes = .3
	var s: GPUParticles3D = Fx.it.steam(.01); add_child(s); s.emitting = true
	# lamps: with one in the picture some surfaces are prepared another way
	for l in 2: var o := OmniLight3D.new(); o.light_energy = .001; o.omni_range = .5; add_child(o)

var grains: Array[Node3D] = []
func _grain(n: Node3D, size: float) -> void: n.visible = false; grains.append(n); add_child(n); n.scale = Vector3.ONE * .004 / maxf(size, .01); n.position = Vector3(randf() - .5, randf() - .5, 0) * .5
