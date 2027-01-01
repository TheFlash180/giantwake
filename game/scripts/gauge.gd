class_name Gauge
extends Node
## Writes down how smoothly the game runs on this computer: user://speed.txt. It never leaves the computer.
## Per place: how many pictures a second, the slow ones (1 in 100), and the long hitches with what was going on.

const FILE := "user://speed.txt"
const STEP := .5              # thousandths of a second for each pigeonhole
const HOLES := 400
const WORST := 25
var main: Node
var places := {}              # name -> {n, ms, holes, gpu, cpu}
var hitches: Array[Dictionary] = []
var skip := 3.0
var save_in := 60.0
var was := 0

func _init(m: Node) -> void: main = m; name = "Gauge"; process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec(); var ms := (now - was) / 1000.0; was = now
	# only while playing, and not right after a menu or another window
	if not main.playing() or main.gfx.away: skip = 1.0; return
	if skip > 0.0: skip -= ms / 1000.0; return
	note(where(), ms, main.gfx.gpu, main.gfx.cpu)
	save_in -= ms / 1000.0
	if save_in < 0.0: save_in = 60.0; write(); was = Time.get_ticks_usec()

func where() -> String:
	if main.finale.on: return "The Round"
	var r: MovingPart = Game.player.ride
	if r and r.giant: return "On %s" % str(r.giant.id).capitalize()
	return "Near %s" % str(main.weather.here).capitalize() if main.weather.here != "" else "The valley"

func note(place: String, ms: float, gpu: float, cpu: float) -> void:
	if not places.has(place): var h := PackedInt32Array(); h.resize(HOLES); places[place] = {"n": 0, "ms": 0.0, "holes": h, "gpu": 0.0, "cpu": 0.0}
	var q: Dictionary = places[place]; q.n += 1; q.ms += ms; q.gpu += gpu; q.cpu += cpu; q.holes[clampi(int(ms / STEP), 0, HOLES - 1)] += 1
	if ms > 50.0 and (hitches.size() < WORST or ms > hitches[-1].ms):
		var at: Vector3 = Game.player.global_position
		hitches.append({"ms": ms, "place": place, "at": "%d %d %d" % [at.x, at.y, at.z], "t": Time.get_ticks_msec() / 1000, "speed": Game.player.vel.length()})
		hitches.sort_custom(func(a, b): return a.ms > b.ms); hitches.resize(mini(hitches.size(), WORST))

## the time that only 1 picture in 100 goes over
static func slowest(holes: PackedInt32Array, n: int) -> float:
	var left := ceili(n * .01)
	for i in range(HOLES - 1, -1, -1):
		left -= holes[i]
		if left <= 0: return (i + 1) * STEP
	return STEP

func text() -> String:
	var g: Gfx = main.gfx; var s := get_viewport().get_visible_rect().size; if get_viewport() is Window: s = Vector2(get_window().size)
	var t := "Giantwake %s, how smoothly it ran. This file stays on this computer.\n\n" % ProjectSettings.get_setting("application/config/version")
	t += "Graphics card: %s (%s)\nProcessor: %s, %d threads\nSystem: %s\n" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(), OS.get_processor_name(), OS.get_processor_count(), OS.get_name()]
	t += "Window: %d x %d, screen %d Hz, V-Sync %s\nQuality: %s%s, 3D resolution %d%%\nVideo memory: %d MB\n\n" % [s.x, s.y, roundi(DisplayServer.screen_get_refresh_rate()), "on" if Game.set_.vsync else "off", Gfx.NAMES[g.level], " (chosen by the game)" if Game.set_.quality < 0 else "", roundi(get_viewport().scaling_3d_scale * 100.0), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0]
	t += "Place              seconds   pictures/s   slowest 1 in 100   graphics card   processor\n"
	for k: String in places:
		var q: Dictionary = places[k]; t += "%-18s %7d   %10d   %13.1f ms   %10.1f ms   %6.1f ms\n" % [k, q.ms / 1000.0, roundi(1000.0 * q.n / maxf(q.ms, .001)), slowest(q.holes, q.n), q.gpu / q.n, q.cpu / q.n]
	t += "\nLongest hitches\n" + ("none over 50 ms\n" if hitches.is_empty() else "")
	for h in hitches: t += "%6d ms   %-14s at %s, going %d m/s, %d s after the start\n" % [h.ms, h.place, h.at, h.speed, h.t]
	return t + main.guide.text()

func write() -> void:
	if places.is_empty() or Game.testing: return
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f: f.store_string(text()); f.close()

func show_folder() -> void:
	write()
	if not Game.testing: OS.shell_open(ProjectSettings.globalize_path("user://"))
