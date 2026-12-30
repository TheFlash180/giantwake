class_name Trouble
extends Node
## When the game stopped without being closed (a crash, a freeze, the power), the next start writes user://trouble.txt: where it was, on what
## computer, and the end of its log. The title then offers it, to send by hand. It never leaves the computer by itself, and no name is in it.
## How it knows: user://running.txt is there while the game runs and is taken away when it closes.

const HERE := "running.txt"
const FILE := "trouble.txt"
const LINES := 160
static var dir := "user://"         # a test looks somewhere else
static var found := false           # the last time ended badly: say so once
static var early := 0               # how many starts in a row did not even get to the first screen
var main: Node
var left := 0.0
var clock := 0.0
func _init(m: Node) -> void: main = m; name = "Trouble"; process_mode = Node.PROCESS_MODE_ALWAYS

## the very first thing, before anything can go wrong
static func start() -> void:
	found = false; early = 0
	if FileAccess.file_exists(dir + HERE):
		var was := FileAccess.get_file_as_string(dir + HERE); found = true
		early = _early(was) + 1 if was.contains("getting ready") else 0
		_put(FILE, "Giantwake did not close in the usual way: a crash, a freeze, or the computer went off.\nThis file stays on this computer. Send it to whoever gave you the game, if you like.\n\n%s\nThe end of its log:\n%s\n" % [was, clean(_log())])
	mark("getting ready")

static func mark(what: String) -> void:
	var t := "What it was doing: %s\nVersion: %s\nSystem: %s, %s\nProcessor: %s, %d threads, %d MB in use\nGraphics card: %s (%s)\nStarts that failed: %d\n" % [what, ProjectSettings.get_setting("application/config/version"), OS.get_name(), OS.get_version(), OS.get_processor_name(), OS.get_processor_count(), OS.get_memory_info().get("physical", 0) / 1048576 - OS.get_memory_info().get("available", 0) / 1048576, RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(), early]
	_put(HERE, t)

static func done() -> void: DirAccess.remove_absolute(ProjectSettings.globalize_path(dir + HERE))
static func _put(n: String, t: String) -> void:
	var f := FileAccess.open(dir + n, FileAccess.WRITE)
	if f: f.store_string(t); f.close()
static func _early(was: String) -> int:
	var i := was.find("Starts that failed: "); return was.substr(i + 20).to_int() if i >= 0 else 0

## the log of the last time: the engine keeps a few, the newest of them is this start's own
static func _log() -> String:
	var d := dir + "logs/"; var best := ""; var at := 0
	for n in DirAccess.get_files_at(d):
		if n == "godot.log" or not n.ends_with(".log"): continue
		var t := FileAccess.get_modified_time(d + n)
		if t > at or (t == at and n > best): at = t; best = n
	if best == "": return "none was kept"
	var all := FileAccess.get_file_as_string(d + best).split("\n")
	return "\n".join(all if all.size() <= LINES else all.slice(0, 12) + PackedStringArray(["..."]) + all.slice(-LINES))

## no names: the folder of whoever is using the computer has theirs in it
static func clean(t: String) -> String:
	for k in ["USERPROFILE", "HOME"]:
		var h := OS.get_environment(k)
		if h.length() > 3: t = t.replace(h, "~").replace(h.replace("\\", "/"), "~")
	for k in ["USERNAME", "USER", "COMPUTERNAME"]:
		var u := OS.get_environment(k)
		if u.length() > 2: t = t.replacen(u, "~")
	return t

func _process(dt: float) -> void:
	clock += dt; left -= dt
	if left > 0.0 or Game.testing: return
	left = 10.0; mark(doing())

func doing() -> String:
	var at := "%s, page '%s'" % [main.phase, main.menu.page if main.menu.is_open() else "none"]
	if main.phase == "play" and main.gauge: var p: Vector3 = Game.player.global_position; at += ", %s at %d %d %d, %d km/h" % [main.gauge.where(), p.x, p.y, p.z, Game.player.vel.length() * 3.6]
	return "%s, picture quality %s, %d s after the start" % [at, Gfx.NAMES[main.gfx.level], Time.get_ticks_msec() / 1000]

func show_folder() -> void:
	if not Game.testing: OS.shell_open(ProjectSettings.globalize_path("user://"))
