extends SceneTree
## Works out the simple solid shapes of the big stones, so the game needn't at every start (it took half a second). Again after changing a stone's model:
## godot --headless --path game -s "$PWD/tools/bake_stones.gd" -- /tmp/boulder.glb       (the last from tools/bake_boulder.py)
func _init() -> void:
	for k in ["namaqualand_boulder_02", "boulder_01", "mountainside", "namaqualand_cliff_01"]:
		var root: Node = load("res://assets/models/%s.glb" % k).instantiate(); var sh: ConvexPolygonShape3D = root.find_children("*", "MeshInstance3D", true, false)[0].mesh.create_convex_shape(true, true); root.free()
		FileAccess.open("res://assets/world/%s.solid" % k, FileAccess.WRITE).store_buffer(sh.points.to_byte_array()); print(k, " ", sh.points.size(), " corners")
	if OS.get_cmdline_user_args().size(): _far(OS.get_cmdline_user_args()[0])
	quit()

## the boulder with its lighter forms: their corners go behind its own, and the engine picks a form by how large it is on the screen
func _far(from: String) -> void:
	var root: Node = load("res://assets/models/boulder_01.glb").instantiate(); var a: Array = root.find_children("*", "MeshInstance3D", true, false)[0].mesh.surface_get_arrays(0); root.free(); var lods := {}
	var doc := GLTFDocument.new(); var st := GLTFState.new(); doc.append_from_file(from, st); var far := doc.generate_scene(st)
	for k in [["far0", .02], ["far1", .07], ["far2", .2]]:
		var b: Array = far.find_child(k[0], true, false).mesh.surface_get_arrays(0); var n: int = a[Mesh.ARRAY_VERTEX].size(); var ids := PackedInt32Array(); for i in b[Mesh.ARRAY_INDEX]: ids.append(i + n)
		for q in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV]: a[q].append_array(b[q])
		lods[k[1]] = ids; print(k[0], " ", ids.size() / 3)
	for q in a.size(): if not q in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_INDEX]: a[q] = null
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); print(error_string(ResourceSaver.save(m, "res://assets/world/boulder_01.res", ResourceSaver.FLAG_COMPRESS))); far.free()
