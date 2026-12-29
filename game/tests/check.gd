extends Node
## loads every script and shader, so a mistake in any of them shows
func _ready() -> void:
	for d in ["scripts", "tests", "shaders"]:
		for f in DirAccess.get_files_at("res://" + d): if f.ends_with(".gd") or f.ends_with(".gdshader"): load("res://%s/%s" % [d, f])
	get_tree().quit()
