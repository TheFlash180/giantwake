class_name WorksWorld
extends World
## The second world: halls under the open sky. There is no ground below them, and water only where a pool is.

var pools: Array[Pool] = []
const ABYSS := -40.0

func build() -> void:
	Game.world = self; start = Vector2.ZERO; lake_y = ABYSS
	_make_sky(); var m := ShaderMaterial.new(); m.shader = load("res://shaders/glow.gdshader"); mats.append(m); water_mat = ShaderMaterial.new(); water_mat.shader = load("res://shaders/water.gdshader")
	for k in ["g_grow", "g_wet", "g_snow"]: RenderingServer.global_shader_parameter_set(k, 0.0)
	RenderingServer.global_shader_parameter_set("g_wind", .3); set_mood(MOODS.fair); sky_mat.set_shader_parameter("ground", Color(.50, .60, .68));      # there is only air below
	progress.emit(.8); await get_tree().process_frame

func height(_x: float, _z: float) -> float: return -1000.0
func normal(_x: float, _z: float) -> Vector3: return Vector3.UP
func trodden(_x: float, _z: float, _r: float) -> bool: return false
func control(_x: float, _z: float) -> Color: return Color.BLACK
func ground_detail(_k: int) -> void: pass
func lost(p: Vector3) -> bool: return p.y < ABYSS
func pool_at(p: Vector3) -> Pool:
	for q in pools: if q.holds(p): return q
	return null
func surface(p: Vector3) -> float: var q := pool_at(p); return q.y if q else ABYSS
func depth(p: Vector3) -> float: var q := pool_at(p); return q.y - q.box.position.y if q else -1.0
func _process(dt: float) -> void:
	clock += dt; var c := get_viewport().get_camera_3d(); if c: RenderingServer.global_shader_parameter_set("g_cam", c.global_position)
	sky_mat.set_shader_parameter("t", clock); sky_mat.set_shader_parameter("drift", Vector2(.86, .5) * clock * .012)
