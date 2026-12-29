extends Node
## The one thing everything can reach: what is awake, the saved state, launch options.

signal woke(id: String)

const GIANTS := ["marrow", "thresher", "heron", "wether", "widow"]

var opts := {}
var world: World
var player: Node3D
var awake := {}

func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		opts[kv[0]] = kv[1] if kv.size() > 1 else "1"

func opt(k: String, d := "") -> String:
	return opts.get(k, d)

func has(k: String) -> bool:
	return opts.has(k)
