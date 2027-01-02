class_name Bench
extends Node
## The speed test: about two minutes, the same for everybody. Four views in all four qualities, then two views with one
## thing left out at a time, which shows what each costs on this card. Written beside speed.txt; it never leaves the computer by itself.

const FILE := "user://speed_test.txt"
const LOOK := 4.0               # seconds for each view, and for each thing left out
const PART := 2.4
const SETTLE := .8              # the card tells what it did a few pictures later
var main: Node
var done := 0.0                # 0 to 1
var out := ""                  # the report
var short := []                # for the screen: [quality, pictures a second, slowest 1 in 100]
var stop := false
var hurry := 1.0                # the tests do not need to wait
var mine := 0
var away := false              # another window was in front for a while: what it did was measured too

func _init(m: Node) -> void: main = m; name = "Bench"; process_mode = Node.PROCESS_MODE_ALWAYS

func _spot(id: String, c: Vector3) -> Vector3: return main.giants[id].pos if main.giants.has(id) else c

## a view by name, at k from 0 to 1
func _view(v: String, k: float) -> void:
	var c: Camera3D = main.cam.cam; var w: World = Game.world; var o := _spot("marrow", main.ground(0, 500)); var p: Vector3; var to: Vector3; c.fov = 68.0
	match v:
		"giant": var a := .4 + k * 1.2; p = o + Vector3(sin(a) * 62.0, 0, cos(a) * 62.0); p.y = w.height(p.x, p.z) + 3.0; to = o + Vector3(0, 16, 0)
		"back": p = o + Vector3(6.0 - k * 3.0, 34.0, 44.0 - k * 60.0); to = p + Vector3(-4, -10, -40)
		"forest": var q := trees + Vector3(-30.0 + k * 40.0, 0, 0); p = q; p.y = w.height(p.x, p.z) + 2.2; to = p + Vector3(30, 1, 12)
		_: p = Vector3(-240.0 + k * 60.0, 0, 820.0); p.y = maxf(w.height(p.x, p.z), w.lake_y) + 26.0; to = p + Vector3(60, -22, -420)
	c.look_at_from_position(p, to)
var trees := Vector3.ZERO
func _find_trees() -> void:
	var best := -1.0
	for i in 400: var x := -1000.0 + (i % 20) * 100.0; var z := -1000.0 + (i / 20) * 100.0; var n: float = Game.world.flora.canopy(x, z) + Game.world.flora.canopy(x + 30, z + 12) + Game.world.flora.canopy(x + 60, z + 24) if Game.world.flora else 0.0; if n > best and Game.world.normal(x, z).y > .8: best = n; trees = Vector3(x, 0, z)

func run() -> bool:
	var g: Gfx = main.gfx; mine = g.level; var was_scale := g.auto_scale; var was_wait := g.wait; g.wait = 1e9; g.auto_scale = 1.0; g.own_scale = false; g.free = true; away = false; _find_trees()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0
	main.weather.take({"mood": World.MOODS.fair, "rain": 0.0, "snow": 0.0}); main.weather.force_k = 1.0; main.weather.fast = true
	var rows := ""; var all := 16.0 * LOOK + PART * (PARTS.size() + 2) * 2.0; var at := 0.0
	for q in 4:
		g.level = q; g.apply(); _free(); await _calm("giant"); var qs := PackedFloat32Array(); var cards := []; var line := ""
		for v in ["giant", "back", "forest", "wide"]:
			var r := await _measure(LOOK, func(k): _view(v, k), at / all); at += LOOK; done = at / all
			if stop: break
			qs.append_array(r.ms); cards.append(r.gpu); line += "   %6d %6.1f %6.1f" % [roundi(1000.0 / r.avg), r.low, r.gpu]
		if stop: break
		var s := stats(qs); short.append([Gfx.NAMES[q], roundi(1000.0 / s.avg), s.low]); rows += "%-7s %3d%%%s\n" % [Gfx.NAMES[q], roundi(get_viewport().scaling_3d_scale * 100.0), line]
	var costs := ""; var lines := []
	if not stop:
		for part in PARTS: lines.append("%-26s" % part)
		var whole := "%-26s" % "The whole picture"; var after := "%-26s" % "The same, at the end"
		for v in ["giant", "forest"]:      # by a giant, and where a picture costs most
			var look := func(_k: float) -> void: _view(v, .3)
			g.level = mine; g.apply(); _free(); await _calm(v); var base := await _measure(PART, look, at / all); at += PART; done = at / all; var got := []
			for part in PARTS:
				if stop: break
				var undo := _without(part); await get_tree().process_frame; var r := await _measure(PART, look, at / all); at += PART; done = at / all; undo.call()
				got.append([r.gpu - base.gpu, r.cpu - base.cpu] if part == SUM else [base.gpu - r.gpu, base.cpu - r.cpu])
			if stop: break
			var again := await _measure(PART, look, at / all); at += PART; done = at / all
			var dg: float = (again.gpu - base.gpu) * .5; var dc: float = (again.cpu - base.cpu) * .5      # a card gets warm, or wakes up: the middle of before and after
			for i in got.size(): var si := -1.0 if PARTS[i] == SUM else 1.0; lines[i] += "   %7.2f %9.2f  " % [got[i][0] + dg * si, got[i][1] + dc * si]
			whole += "   %7.2f %9.2f  " % [base.gpu, base.cpu]; after += "   %7.2f %9.2f  " % [again.gpu, again.cpu]
		costs = "\n".join([whole, after] + lines) + "\n"
	g.level = mine; g.auto_scale = was_scale; g.own_scale = true; g.free = false; g.wait = maxf(was_wait, 5.0); g.apply(); main.weather.mist(not Game.started()); main.cam.held = main._title_cam; done = 1.0
	if stop: return false
	var z := get_viewport().get_visible_rect().size; if get_viewport() is Window: z = Vector2(get_window().size)
	out = "Giantwake %s, speed test\n%s (%s), %s, %d threads, %s\nWindow %d x %d, V-Sync off for the test, every quality with its own 3D resolution\n\n" % [ProjectSettings.get_setting("application/config/version"), RenderingServer.get_video_adapter_name(), RenderingServer.get_current_rendering_driver_name(), OS.get_processor_name(), OS.get_processor_count(), OS.get_name(), z.x, z.y]
	out += "For each view: pictures a second, slowest 1 in 100 (ms), graphics card (ms)\n%-12s   %-20s   %-20s   %-20s   %-20s\n" % ["", "By a giant", "On its back", "In the forest", "Over the valley"] + rows
	out += "\nWhat each thing costs, on %s (ms)\n%-26s   %-20s %s\n%-26s   %7s %9s     %7s %9s\n" % [Gfx.NAMES[mine], "", "By a giant", "In the forest", "", "card", "processor", "card", "processor"] + costs
	if away: out += "\nAnother window was in front for part of this test, so some numbers can be too low. Please leave the game in front until it is done.\n"
	if not Game.testing: var f := FileAccess.open(FILE, FileAccess.WRITE); if f: f.store_string(out); f.close()
	return true

## after a change of quality the first pictures are slow, whatever the card: they don't count
func _calm(v: String) -> void:
	main.cam.held = func(_c: Camera3D, _d: float) -> void: _view(v, 0.0)
	var t0 := Time.get_ticks_msec(); var n := 0
	while not stop and (n < 8 or Time.get_ticks_msec() - t0 < 1500 * hurry):
		n += 1; await get_tree().process_frame

## changing the quality puts the limits back: not during the test
func _free() -> void: DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); Engine.max_fps = 0

static func stats(ms: PackedFloat32Array) -> Dictionary:
	if ms.is_empty(): return {"avg": 1.0, "low": 1.0}
	var s := ms.duplicate(); s.sort(); var t := 0.0; for x in ms: t += x
	return {"avg": maxf(t / ms.size(), .001), "low": s[mini(ms.size() - 1, int(ms.size() * .99))]}

func _measure(secs: float, view: Callable, _from: float) -> Dictionary:
	var ms := PackedFloat32Array(); var gpu := 0.0; var cpu := 0.0; var n := 0; var t0 := Time.get_ticks_usec(); var was := t0; var rid := get_viewport().get_viewport_rid(); secs *= hurry; var k := [0.0]
	main.cam.held = func(_c: Camera3D, _d: float) -> void: view.call(k[0])
	while not stop:
		if main.gfx.away: away = true
		await get_tree().process_frame; var now := Time.get_ticks_usec(); var t := (now - t0) / 1e6; k[0] = clampf(t / secs, 0, 1)
		if t > SETTLE * hurry: ms.append((now - was) / 1000.0); gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid); cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu(); n += 1
		was = now
		if t >= secs and n > 2: break
	var s := stats(ms); return {"ms": ms, "avg": s.avg, "low": s.low, "gpu": gpu / maxi(n, 1), "cpu": cpu / maxi(n, 1)}

const PARTS := ["Grass", "Trees", "Stones and rocks", "Giants", "Ground", "Water", "Shadows of the sun", "Shade of far trees", "Fog in the air", "Dark corners (SSAO)", "Glow", "Dots (half as many)", SUM]
## the same small sum in every version of the game: if this is dearer than last time, the card was slower or busy, not the game
const SUM := "A fixed sum (the card)"
## leaves one thing out, and gives back the way to undo it
func _without(part: String) -> Callable:
	var w: World = Game.world; var g: Gfx = main.gfx; var vp := get_viewport(); var hide_ := []
	match part:
		"Grass": hide_ = w.flora.grass.duplicate() if w.flora else []
		"Trees": if w.flora: hide_.append_array(w.flora.young); for t in w.flora.tree_nodes: hide_.append(t[0])
		"Stones and rocks": if w.flora: for t in w.flora.stone_nodes: hide_.append(t[0])
		"Giants": hide_ = main.giants.values()
		"Ground": hide_.append(w.eye)
		"Water": hide_ = [w.water]
		"Shadows of the sun": w.sun.shadow_enabled = false; return func(): w.sun.shadow_enabled = true
		"Shade of far trees":
			if w.flora:
				for l in [[w.mats[0]], w.flora.young_mats] + w.flora.tree_mats:
					for m in l: m.set_shader_parameter("wood_from", 1e6)
			return func(): g.apply(); _free()
		"Fog in the air": var v: bool = w.env.volumetric_fog_enabled; w.env.volumetric_fog_enabled = false; return func(): w.env.volumetric_fog_enabled = v
		"Dark corners (SSAO)": var v: bool = w.env.ssao_enabled; w.env.ssao_enabled = false; return func(): w.env.ssao_enabled = v
		"Glow": var v: bool = w.env.glow_enabled; w.env.glow_enabled = false; return func(): w.env.glow_enabled = v
		SUM:
			var cl := CanvasLayer.new(); var r := ColorRect.new(); r.size = Vector2(600, 600); var sm := ShaderMaterial.new(); var sh := Shader.new()
			sh.code = "shader_type canvas_item; uniform int n = 3000; void fragment() { float a = UV.x; for (int i = 0; i < n; i++) a = sin(a * 1.7 + UV.y); COLOR = vec4(vec3(a), .01); }"
			sm.shader = sh; sm.set_shader_parameter("n", 3 if Game.testing else 3000); r.material = sm; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; cl.add_child(r); add_child(cl); return cl.queue_free
		_: var v := vp.scaling_3d_scale; vp.scaling_3d_scale = v * .707; return func(): g.apply(); _free()
	hide_ = hide_.filter(func(n): return n is Node3D and n.visible); for n in hide_: n.visible = false
	return func(): for n in hide_: if is_instance_valid(n): n.visible = true
