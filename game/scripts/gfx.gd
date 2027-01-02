class_name Gfx
extends Node
## Picture quality: five presets, an automatic one that measures this computer, and a watch that keeps the game smooth.

const NAMES := ["Low", "Medium", "High", "Ultra"]
# dots: how many millions of dots are worked out for each picture; on a larger screen FSR makes up the rest. stones: how fine they are, and how far the small ones are seen. body: how fine the giants are. props: how far a thing of one metre on them is seen
const P := [
	{dots = .93, shadow = 1024, dist = 130.0, splits = 2, soft = 0, ssao = false, vol = false, grass = .30, near = 30.0, far = 130.0, parts = .4, lod = 3.0, aniso = 1, stones = [.35, .6], body = .35, props = 80.0},
	{dots = 1.23, shadow = 2048, dist = 220.0, splits = 3, soft = 1, ssao = true, vol = false, grass = .55, near = 42.0, far = 170.0, parts = .7, lod = 2.0, aniso = 2, stones = [.6, .8], body = .7, props = 110.0},
	{dots = 3.7, shadow = 4096, dist = 360.0, splits = 4, soft = 2, ssao = true, vol = true, grass = .85, near = 62.0, far = 290.0, parts = 1.0, lod = 1.0, aniso = 3, stones = [1.0, 1.0], body = 1.5, props = 150.0},
	{dots = 8.3, shadow = 8192, dist = 560.0, splits = 4, soft = 3, ssao = true, vol = true, grass = 1.0, near = 105.0, far = 520.0, parts = 1.0, lod = .7, aniso = 4, stones = [1.6, 1.2], body = 2.6, props = 240.0},
]
var main: Node
var level := 2                 # the preset in use
var own_scale := true          # false during the speed test: every quality with the dots that belong to it, or two reports can't be compared
var auto_scale := 1.0          # lowered a notch when the graphics card cannot keep up
var slow := 0.0
var fast := 0.0
var wait := 6.0
var gpu := 0.0
var cpu := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var q: int = Game.set_.quality
	level = int(Game.opt("quality")) if Game.has("quality") else q if q >= 0 else guess()
	asked = q; if q < 0 and not Game.testing: _recall()
	get_viewport().size_changed.connect(_scale); apply()

## a first guess from what kind of graphics card this is; the watch corrects it while playing
static func guess() -> int: return level_for(RenderingServer.get_video_adapter_type(), RenderingServer.get_video_adapter_name())
static func level_for(type: int, card: String) -> int:
	var n := card.to_lower().replace("(tm)", "").replace("(r)", ""); var has := func(l: Array) -> bool: return l.any(func(k: String) -> bool: return k in n)
	if type == RenderingDevice.DEVICE_TYPE_CPU or type == RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU or "llvmpipe" in n: return 0
	if type == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU: return 1 if has.call(["arc", "780m", "880m", "890m", "8050s", "8060s"]) else 0      # a Steam Deck too begins on Low: at its size that is nearly every dot
	var num := RegEx.create_from_string("(rtx|gtx|gt|rx|arc [ab]|geforce|radeon)\\s*(\\d{3,4})").search(n); var kind := num.get_string(1) if num else ""; var v := int(num.get_string(2)) if num else 0
	match kind:
		"rtx": return 1 if v % 100 == 50 and v < 4000 else 3 if v % 100 == 90 or v % 100 == 80 and v > 4000 else 2
		"gtx", "gt", "geforce": return 1 if v >= 900 and v % 100 >= 50 else 0
		"rx": return 3 if v >= 7900 and v < 8000 or v >= 9070 else 2 if v >= 9000 else 1 if v < 1000 or v % 1000 < 600 else 2
		"arc a", "arc b": return 1 if v < 500 else 2
	return 1 if has.call(["mx", "quadro", "vega", "firepro", "radeon pro", "radeon"]) else 2

var asked := -2
func set_quality(q: int) -> void:
	if q == asked: apply(); return      # another option was changed: what the watch has found out stands
	asked = q; Game.set_.quality = q; level = q if q >= 0 else guess(); auto_scale = 1.0; top = 3; if q < 0: Game.set_.learned = ""
	apply()

func apply() -> void:
	var p: Dictionary = P[level]; var w := Game.world; var vp := get_viewport(); var env := w.env
	_scale()
	vp.positional_shadow_atlas_size = 0      # only the sun casts shadows
	RenderingServer.directional_shadow_atlas_set_size(p.shadow, true); RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][p.soft])
	w.sun.shadow_normal_bias = [6.0, 4.0, 2.4, 1.8][level]; w.sun.shadow_bias = [.16, .10, .07, .05][level]      # coarse shadow maps need more room, or the ground gets striped
	w.sun.directional_shadow_max_distance = p.dist; w.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if p.splits > 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if level < 2: w.sun.light_angular_distance = 0.0
	else: w.sun.light_angular_distance = .5
	env.ssao_enabled = p.ssao; RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][level], level < 3, .5, 2, 50, 300)
	env.volumetric_fog_enabled = p.vol; w.mats[0].set_shader_parameter("far_shade", [0, 3, 5, 7][level])
	w.ground_detail([96, 96, 144, 192][level])
	w.water_mat.set_shader_parameter("mirror", [0, 12, 20, 28][level])
	if w.flora: for l in w.flora.tree_mats + [w.flora.young_mats]: for m in l: m.set_shader_parameter("far_shade", [2, 4, 5, 7][level])
	vp.mesh_lod_threshold = p.lod; vp.anisotropic_filtering_level = p.aniso as Viewport.AnisotropicFiltering
	if w.flora: w.flora.stone_detail(p.stones[0], p.stones[1]); w.flora.grass_amount(p.grass); w.flora.tree_reach(p.near, p.far); w.mats[0].set_shader_parameter("wood_from", minf(p.dist, w.flora.cast)); for l in w.flora.tree_mats + [w.flora.young_mats]: for m in l: m.set_shader_parameter("wood_from", minf(p.dist, w.flora.cast))
	if Fx.it: Fx.it.density = p.parts
	_giants(p)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if Game.set_.vsync else DisplayServer.VSYNC_DISABLED); _limit()
	if not Game.testing and DisplayServer.get_name() != "headless":
		if shown_window == Game.set_.window: return      # leave a window alone that was made large, small or put away
		shown_window = Game.set_.window; var m: int = [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_WINDOWED, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN][Game.set_.window]
		if DisplayServer.window_get_mode() != m: DisplayServer.window_set_mode(m)
		if m == DisplayServer.WINDOW_MODE_WINDOWED:      # one that fits on this screen, title bar and all
			var r := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()); var k := minf(r.size.x * .85 / 1920.0, r.size.y * .85 / 1080.0); var z := Vector2i(Vector2(1920, 1080) * minf(k, 1.0))
			DisplayServer.window_set_size(z); DisplayServer.window_set_position(r.position + (r.size - z) / 2)

## a giant's body gets coarser with distance; what is fixed to it (lamps, hooks, bolts) goes when it is only a few dots tall, its lights later than the rest
func _giants(p: Dictionary) -> void:
	for g: Giant in main.giants.values():
		for q: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
			if q.get_parent() is MovingPart and q.get_parent().get_meta("mesh", null) == q: q.lod_bias = maxf(p.body, 1.5) if q.get_aabb().size.length() > 28.0 else p.body; continue      # the hulls carry thin ribs and hoops that a coarse form loses, the legs don't
			if q.visibility_range_end > 0.0 and not q.has_meta("far"): continue      # it knows itself
			var m := q.get_active_material(0) as ShaderMaterial; var lit := m != null and m.shader.resource_path.ends_with("glow.gdshader"); if lit: q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			q.set_meta("far", true); q.visibility_range_end = maxf(60.0, q.get_aabb().size.length() * p.props * (4.0 if lit else 1.0))

var shown_window := -1
var hz := 60.0
var hz_in := 0.0
var top := 3                   # the best level this computer has shown it can hold
var easy := 0.0
var away := false              # another window has the keyboard
var free := false              # the speed test is running: no limit of any kind

## the limit from the options; and while the game waits behind another window it leaves the computer alone
func _limit() -> void: Engine.max_fps = 0 if free else Game.set_.fps if not away else mini(30, Game.set_.fps) if Game.set_.fps > 0 else 30

func _notification(what: int) -> void:
	if Game.testing or DisplayServer.get_name() == "headless": return
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT: away = true; _limit()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN: away = false; _limit(); wait = maxf(wait, 3.0); slow = 0.0; hz_in = 0.0      # perhaps on another screen now

## what part of the screen's dots a level works out: always about as many, whatever the screen, so that a large one isn't four times the work
static func share(l: int, screen: Vector2) -> float: return clampf(sqrt(P[l].dots * 1e6 / maxf(screen.x * screen.y, 1.0)), .4, 1.0)

func _scale() -> void:
	var vp := get_viewport(); var s: float = clampf((share(level, vp.get_visible_rect().size if not vp is Window else Vector2((vp as Window).size)) if Game.set_.scale <= 0.0 or not own_scale else Game.set_.scale) * auto_scale, .34, 1.0)
	if Game.testing: vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = 1.0; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA; return
	if get_window().mode == Window.MODE_MINIMIZED: return
	if s > .97: s = 1.0
	if s == vp.scaling_3d_scale and (vp.use_taa or s < 1.0): return
	if s == 1.0: vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = 1.0; vp.use_taa = true
	else: vp.use_taa = false; vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2; vp.scaling_3d_scale = s; vp.fsr_sharpness = .3

## what the watch found out is kept for the next time, for this card and this size of screen
func _here() -> String: return "%s %d" % [RenderingServer.get_video_adapter_name(), get_window().size.x * get_window().size.y / 100000]
func _recall() -> void:
	var q: PackedStringArray = String(Game.set_.learned).split("|")
	if q.size() == 4 and q[0] == _here(): level = clampi(int(q[1]), 0, 3); auto_scale = clampf(float(q[2]), .6, 1.0); top = clampi(int(q[3]), level, 3)
func _learn() -> void: wait = 3.0; slow = 0.0; fast = 0.0; easy = 0.0; Game.set_.learned = "%s|%d|%.2f|%d" % [_here(), level, auto_scale, top]; Game.save_options()

func _process(dt: float) -> void:
	var r := get_viewport().get_viewport_rid(); gpu = lerpf(gpu, RenderingServer.viewport_get_measured_render_time_gpu(r), .1); cpu = lerpf(cpu, RenderingServer.viewport_get_measured_render_time_cpu(r) + RenderingServer.get_frame_setup_time_cpu(), .1)
	if Game.set_.quality >= 0 or Game.testing or get_tree().paused or away: return
	wait -= dt
	if wait > 0.0: return
	# one frame of the screen (or of the limit in the options), less a little headroom. A fast screen need not be filled: 75 pictures a second will do
	hz_in -= dt
	if hz_in < 0.0: hz_in = 3.0; hz = DisplayServer.screen_get_refresh_rate(); hz = clampf(hz if hz > 20.0 else 60.0, 40.0, 75.0); if Game.set_.fps > 0: hz = clampf(Game.set_.fps, 30.0, hz)   # asking the system is slow
	judge(1000.0 / hz, dt)

func judge(room: float, dt: float) -> void:
	var busy := cpu > room * .85 and cpu > gpu      # too much to hand to the card: fewer dots won't help, less to draw will
	slow = slow + dt if gpu > room * .92 or busy else maxf(0.0, slow - dt * 2.0); fast = fast + dt if gpu < room * .48 and not busy else 0.0; easy = easy + dt if gpu < room * .30 and cpu < room * .5 else 0.0
	if slow > 1.5:
		if auto_scale > .82 and not busy: auto_scale -= .1; _scale()
		elif level > 0: level -= 1; top = level; auto_scale = 1.0; apply()
		elif auto_scale > .7 and not busy: auto_scale -= .08; _scale()
		else: slow = 0.0; wait = 20.0; return      # nothing left to give
		_learn()
	elif fast > 25.0 and auto_scale < 1.0: auto_scale = minf(1.0, auto_scale + .1); _scale(); _learn(); wait = 12.0
	elif easy > 40.0 and auto_scale >= 1.0 and level < mini(top, 2): level += 1; apply(); _learn(); wait = 12.0      # better than it looked. If it proves too much it goes back, and stays there
