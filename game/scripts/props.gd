class_name Props
## Small models from props.glb, yard.glb and life.glb, sharing one material per set of paints.

static var meshes := {}
static var solids := {}
static var mats := {}

static func _load() -> void: for f in ["models/props", "yard/yard", "life/life"]: _pack("res://assets/" + f)
static func _pack(dir: String) -> void:
	var sc: Node = load(dir + ".glb").instantiate()
	for m in sc.find_children("*", "MeshInstance3D", true, false): meshes[String(m.name)] = m.mesh
	sc.free()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(dir + ".json")); var blob := FileAccess.get_file_as_bytes(dir + ".solid").to_float32_array()
	for k in d.parts:
		for q in ["col", "rail"]:
			if not d.parts[k].has(q): continue
			var r: Array = d.parts[k][q]; var f := blob.slice(int(r[0]), int(r[0]) + int(r[1])); var v := PackedVector3Array(); v.resize(f.size() / 3)
			for i in v.size(): var j := i - (i % 3) + (3 - i % 3) % 3; v[i] = Vector3(f[j * 3], f[j * 3 + 1], f[j * 3 + 2])
			var sh := ConcavePolygonShape3D.new(); sh.set_faces(v); solids[k if q == "col" else k + "_rail"] = sh      # a railing is felt by Burr alone

static func hull_mat(paints: Array = [], scale := 2.4, clean := .15) -> ShaderMaterial:
	var key := str(paints) + str(scale) + str(clean)
	if mats.has(key): return mats[key]
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/hull.gdshader")
	m.set_shader_parameter("tex_a", load("res://assets/tex/hull_a.webp")); m.set_shader_parameter("tex_n", load("res://assets/tex/hull_n.webp")); m.set_shader_parameter("scale", scale); m.set_shader_parameter("clean", clean); m.set_shader_parameter("valley", 1.0)
	var a := PackedColorArray(); var p := paints if paints.size() == 8 else [Color("55605f"), Color("8e3f22"), Color("6b5a3f"), Color("3d4a46"), Color("77756c"), Color("c8a04a"), Color("2f3a3a"), Color("d8d2c0")]
	for c in p: a.append(c)
	m.set_shader_parameter("paints", a); mats[key] = m; return m

static func glow(c: Color, power: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/glow.gdshader"); m.set_shader_parameter("colour", c); m.set_shader_parameter("power", power); return m

static func make(n: String, g: ShaderMaterial = null, mat: ShaderMaterial = null) -> MeshInstance3D:
	if meshes.is_empty(): _load()
	var mi := MeshInstance3D.new(); mi.mesh = meshes[n]
	for i in mi.mesh.get_surface_count(): mi.set_surface_override_material(i, g if g and mi.mesh.surface_get_material(i).resource_name == "glow" else (mat if mat else hull_mat()))
	return mi

static func solid(n: String) -> CollisionShape3D:
	if meshes.is_empty(): _load()
	var c := CollisionShape3D.new(); c.shape = solids[n]; return c
