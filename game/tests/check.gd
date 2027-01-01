extends Node
## loads every script and shader, so a mistake in any of them shows
func _ready() -> void:
	for d in ["scripts", "tests", "shaders"]:
		for f in DirAccess.get_files_at("res://" + d):
			if f.ends_with(".gd"): load("res://%s/%s" % [d, f])
			if f.ends_with(".gdshader"): (load("res://%s/%s" % [d, f]) as Shader).get_shader_uniform_list()      # asked for, or it is not compiled
	get_tree().quit()
