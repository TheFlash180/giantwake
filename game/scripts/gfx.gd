class_name Gfx
extends Node
## Picture quality: five presets, an automatic one that measures this computer, and a watch that keeps the game smooth.

const NAMES := ["Low", "Medium", "High", "Ultra"]
#          scale fsr  shadows dist  splits soft ssao vol  glow grass trees msaa fxaa parts lod
const P := [
	{scale = .67, shadow = 1024, dist = 130.0, splits = 2, soft = 0, ssao = false, vol = false, grass = .30, near = 38.0, far = 130.0, parts = .4, lod = 3.0, aniso = 1, lights = 60.0},
	{scale = .77, shadow = 2048, dist = 220.0, splits = 3, soft = 1, ssao = true, vol = false, grass = .55, near = 55.0, far = 170.0, parts = .7, lod = 2.0, aniso = 2, lights = 90.0},
	{scale = 1.0, shadow = 4096, dist = 340.0, splits = 4, soft = 2, ssao = true, vol = true, grass = .85, near = 75.0, far = 210.0, parts = 1.0, lod = 1.0, aniso = 3, lights = 120.0},
	{scale = 1.0, shadow = 8192, dist = 460.0, splits = 4, soft = 3, ssao = true, vol = true, grass = 1.0, near = 110.0, far = 300.0, parts = 1.0, lod = .7, aniso = 4, lights = 160.0},
]
var main: Node
var level := 2                 # the preset in use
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
	apply()

## a first guess from what kind of graphics card this is; the watch corrects it while playing
static func guess() -> int:
	var t := RenderingServer.get_video_adapter_type(); var n := RenderingServer.get_video_adapter_name().to_lower()
	if t == RenderingDevice.DEVICE_TYPE_INTEGRATED_GPU: return 1 if ("arc" in n or "890m" in n or "780m" in n or "880m" in n) else 0
	if t == RenderingDevice.DEVICE_TYPE_CPU or t == RenderingDevice.DEVICE_TYPE_VIRTUAL_GPU: return 0
	for k in ["gtx 9", "gtx 10", "gtx 16", "rx 4", "rx 5", "mx", "quadro", "1050", "arc a3"]: if k in n: return 1
	for k in ["4080", "4090", "5080", "5090", "7900", "9070"]: if k in n: return 3
	return 2

func set_quality(q: int) -> void:
	Game.set_.quality = q; level = q if q >= 0 else guess(); auto_scale = 1.0; apply()

func apply() -> void:
	var p: Dictionary = P[level]; var w := Game.world; var vp := get_viewport(); var env := w.env
	_scale()
	vp.positional_shadow_atlas_size = 2048 if level < 2 else 4096
	RenderingServer.directional_shadow_atlas_set_size(p.shadow, true); RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][p.soft])
	w.sun.shadow_normal_bias = [6.0, 4.0, 2.4, 1.8][level]; w.sun.shadow_bias = [.16, .10, .07, .05][level]      # coarse shadow maps need more room, or the ground gets striped
	w.sun.directional_shadow_max_distance = p.dist; w.sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if p.splits > 2 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	if level < 2: w.sun.light_angular_distance = 0.0
	else: w.sun.light_angular_distance = .5
	env.ssao_enabled = p.ssao; RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][level], level < 3, .5, 2, 50, 300)
	env.volumetric_fog_enabled = p.vol
	vp.mesh_lod_threshold = p.lod; vp.anisotropic_filtering_level = p.aniso as Viewport.AnisotropicFiltering
	if w.flora: w.flora.grass_amount(p.grass); w.flora.tree_reach(p.near, p.far)
	if Fx.it: Fx.it.density = p.parts
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if Game.set_.vsync else DisplayServer.VSYNC_DISABLED); Engine.max_fps = Game.set_.fps
	if not Game.testing and DisplayServer.get_name() != "headless":
		if shown_window == Game.set_.window: return      # leave a window alone that was made large, small or put away
		shown_window = Game.set_.window; var m: int = [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_WINDOWED, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN][Game.set_.window]
		if DisplayServer.window_get_mode() != m: DisplayServer.window_set_mode(m)
		if m == DisplayServer.WINDOW_MODE_WINDOWED:      # one that fits on this screen, title bar and all
			var r := DisplayServer.screen_get_usable_rect(DisplayServer.window_get_current_screen()); var k := minf(r.size.x * .85 / 1920.0, r.size.y * .85 / 1080.0); var z := Vector2i(Vector2(1920, 1080) * minf(k, 1.0))
			DisplayServer.window_set_size(z); DisplayServer.window_set_position(r.position + (r.size - z) / 2)

var shown_window := -1
var hz := 60.0
var hz_in := 0.0

func _scale() -> void:
	var p: Dictionary = P[level]; var vp := get_viewport(); var s: float = (p.scale if Game.set_.scale <= 0.0 else Game.set_.scale) * auto_scale; s = clampf(s, .5, 1.0)
	if Game.testing: vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = 1.0; vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA; return
	if s > .99: vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR; vp.scaling_3d_scale = 1.0; vp.use_taa = true
	else: vp.use_taa = false; vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2; vp.scaling_3d_scale = s; vp.fsr_sharpness = .3

func _process(dt: float) -> void:
	var r := get_viewport().get_viewport_rid(); gpu = lerpf(gpu, RenderingServer.viewport_get_measured_render_time_gpu(r), .1); cpu = lerpf(cpu, RenderingServer.viewport_get_measured_render_time_cpu(r) + RenderingServer.get_frame_setup_time_cpu(), .1)
	if Game.set_.quality >= 0 or Game.testing or get_tree().paused: return
	wait -= dt
	if wait > 0.0: return
	# one frame of the screen, less a little headroom
	hz_in -= dt; if hz_in < 0.0: hz_in = 3.0; hz = DisplayServer.screen_get_refresh_rate(); hz = clampf(hz if hz > 20.0 else 60.0, 50.0, 75.0)   # asking the system is slow
	var room := 1000.0 / hz
	slow = slow + dt if gpu > room * .92 else maxf(0.0, slow - dt * 2.0); fast = fast + dt if gpu < room * .48 else 0.0
	if slow > 1.5:
		slow = 0.0; fast = 0.0; wait = 3.0
		if auto_scale > .82: auto_scale -= .1; _scale()
		elif level > 0: level -= 1; auto_scale = 1.0; apply()
		elif auto_scale > .7: auto_scale -= .08; _scale()
	elif fast > 25.0:
		fast = 0.0; wait = 12.0
		if auto_scale < 1.0: auto_scale = minf(1.0, auto_scale + .1); _scale()
