extends "res://tests/base.gd"
## A last time that ended badly is noticed, written down without names, and offered once on the first screen.
func run() -> void:
	Trouble.dir = "user://try_trouble/"; var d := ProjectSettings.globalize_path(Trouble.dir); DirAccess.make_dir_recursive_absolute(d + "logs")
	for n in ["running.txt", "trouble.txt"]: DirAccess.remove_absolute(d + n)
	Trouble.start(); check(not Trouble.found and FileAccess.file_exists(d + "running.txt") and not FileAccess.file_exists(d + "trouble.txt"), "the first start: nothing to say")
	Trouble.done(); Trouble.start(); check(not Trouble.found, "closed as it should: nothing to say")
	Trouble.start(); check(Trouble.found and Trouble.early == 1, "stopped while getting ready: once"); Trouble.start(); check(Trouble.early == 2, "and twice")
	var home := OS.get_environment("HOME"); var lines := PackedStringArray(); for i in 900: lines.append("line %d" % i)
	_put(d + "logs/godot.log", "this start"); _put(d + "logs/godot2026-12-30T10.00.00.log", "\n".join(lines) + "\nERROR: in %s/secret.txt" % home)
	var tr := Trouble.new(m); Game.testing = false; tr._process(.1); Game.testing = true; var now := FileAccess.get_file_as_string(d + "running.txt"); check(now.contains("play, page") and now.contains("km/h"), "it writes down where Burr is: %s" % now.get_slice("\n", 0)); tr.free()
	Trouble.start(); var t := FileAccess.get_file_as_string(d + "trouble.txt"); check(Trouble.found and Trouble.early == 0 and t.contains("play, page"), "a crash while playing is not a bad start")
	check(t.contains("line 899") and t.contains("line 0") and not t.contains("line 300\n") and not t.contains("this start"), "the end of the right log (%d letters)" % t.length()); check(t.contains("~/secret.txt") and not t.contains(home), "without the name of whoever plays")
	m.phase = "title"; m.menu.open("title", true); await secs(.3); var b := _find("The game stopped by itself last time"); check(b != null, "the first screen offers it")
	if b: b.pressed.emit(); await secs(.3); check(m.menu.page == "trouble", "its page"); _find("Not now").pressed.emit(); await secs(.3); check(m.menu.page == "title" and _find("The game stopped by itself last time") == null, "said once")
	Trouble.done(); for n in ["trouble.txt", "logs/godot.log", "logs/godot2026-12-30T10.00.00.log", "logs", ""]: DirAccess.remove_absolute(d + n)
	Trouble.dir = "user://"; Trouble.found = false; Trouble.early = 0
func _put(p2: String, t: String) -> void: var f := FileAccess.open(p2, FileAccess.WRITE); f.store_string(t); f.close()
func _find(t: String) -> Button:
	for x in m.menu.body.find_children("*", "Button", true, false): if x.text == t: return x
	return null
