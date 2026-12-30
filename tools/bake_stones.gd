extends SceneTree
## Works out the simple solid shapes of the big stones, so the game needn't at every start. Again after changing a stone's model:
## godot --headless --path game -s "$PWD/tools/bake_stones.gd"
func _init() -> void:
	var root: Node = load("res://assets/models/namaqualand_boulder_02.glb").instantiate(); var sh: ConvexPolygonShape3D = root.find_children("*", "MeshInstance3D", true, false)[0].mesh.create_convex_shape(true, true); root.free()
	_keep("namaqualand_boulder_02", sh.points)
	for k in ["rock_moss_set_01", "dead_tree_trunk_02"]:
		root = load("res://assets/models/%s.glb" % k).instantiate(); var i := 0
		for m in root.find_children("*", "MeshInstance3D", true, false): var c: ConvexPolygonShape3D = m.mesh.create_convex_shape(true, true); _keep("%s_%d" % [k, i], c.points); i += 1
		root.free()
	root = load("res://assets/models/crags.glb").instantiate()
	for m in root.find_children("solid_*", "MeshInstance3D", true, false): _keep("crag_" + str(m.name).trim_prefix("solid_"), m.mesh.get_faces())
	root.free(); quit()
func _keep(n: String, pts: PackedVector3Array) -> void: FileAccess.open("res://assets/world/%s.solid" % n, FileAccess.WRITE).store_buffer(pts.to_byte_array()); print(n, " ", pts.size(), " corners")
