class_name World
extends Node3D
## The valley: ground, sky, light, water and everything that grows.

const DIR := "res://assets/world/"
var n := 2049
var step := 2.0
var water_y := 30.0            # the full lake
var lake_y := 30.0             # and where it stands now
var routes := {}
var start := Vector2.ZERO
var heights: PackedFloat32Array
var height_tex: ImageTexture
var height_img: Image          # only while the valley is being made
var control_tex: Texture2D
var control_img: Image
var env: Environment
var sun: DirectionalLight3D
var sky_mat: ShaderMaterial
var mats: Array[ShaderMaterial] = []
var clock := 0.0
var flora: Flora
var water: MeshInstance3D
var water_mat: ShaderMaterial

signal progress(k: float)

## built in steps, so the loading picture keeps moving
func build() -> void:
	Game.world = self; var k := 0.0; var bare := Game.has("bare")
	if not bare: flora = Flora.new(self); add_child(flora)
	for f: Callable in [_load_maps, _make_sky, _make_terrain, _make_ground_body, _make_water] + ([] if bare else [flora.grass_all, flora.trees_all, flora.trunks_all, flora.stones_all]):
		f.call(); k += .085; progress.emit(k); await get_tree().process_frame

func _load_maps() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DIR + "world.json"))
	n = int(d.size); step = d.step; water_y = d.water
	start = Vector2(d.start[0], d.start[1])
	for k in d.routes: routes[k] = d.routes[k].pts
	var img: Image = load(DIR + "height.png")
	# red and green are the two halves of one number. The Image does the sums on all four million at once: adjust_bcs gives low + number * (high - low)
	img.convert(Image.FORMAT_RG8); var raw := img.get_data(); raw.bswap16(); img = Image.create_from_data(n, n, false, Image.FORMAT_R16, raw); img.convert(Image.FORMAT_RF)
	low = d.low; high = d.high; var lo := low; var c := 1.0 - 2.0 * lo; img.adjust_bcs((float(d.high) - lo) / c, c, 1.0)
	heights = img.get_data().to_float32_array(); height_img = img
	height_tex = ImageTexture.create_from_image(img)
	control_tex = load(DIR + "control.png")
	control_img = control_tex.get_image()

func height(x: float, z: float) -> float:
	var u := clampf((x + (n - 1) * step * .5) / step, 0.0, n - 1.001)
	var v := clampf((z + (n - 1) * step * .5) / step, 0.0, n - 1.001)
	var i := int(u); var j := int(v)
	var fu := u - i; var fv := v - j
	var a := heights[j * n + i]; var b := heights[j * n + i + 1]
	var c := heights[(j + 1) * n + i]; var e := heights[(j + 1) * n + i + 1]
	return lerpf(lerpf(a, b, fu), lerpf(c, e, fu), fv)

func normal(x: float, z: float) -> Vector3:
	return Vector3(height(x - 2, z) - height(x + 2, z), 4.0, height(x, z - 2) - height(x, z + 2)).normalized()

## where the giants' feet come down: metres to each side of the middle of the road (tests/apart.gd reads them off the giants)
const FEET := {"marrow": [34.5], "thresher": [30.0], "heron": [19.8], "wether": [43.0], "widow": [0.0, 39.8]}
func trodden(x: float, z: float, room: float) -> bool:
	for id in FEET:
		var r: Array = routes[id]; var near := 1e9
		for i in r.size(): var a := Vector2(r[i][0], r[i][2]); var c: Array = r[(i + 1) % r.size()]; near = minf(near, Geometry2D.get_closest_point_to_segment(Vector2(x, z), a, Vector2(c[0], c[2])).distance_to(Vector2(x, z)))
		for f in FEET[id]: if absf(near - f) < room: return true
	return false
func control(x: float, z: float) -> Color:
	var h := (n - 1) * step * .5
	return control_img.get_pixel(clampi(int((x + h) / step), 0, n - 1), clampi(int((z + h) / step), 0, n - 1))

func ground_mat(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	m.set_shader_parameter("height_map", height_tex)
	m.set_shader_parameter("control_map", control_tex)
	mats.append(m)
	return m

func _make_terrain() -> void:
	var m := ground_mat("res://shaders/terrain.gdshader")
	m.set_shader_parameter("tex_a", load("res://assets/tex/ground_a.webp"))
	m.set_shader_parameter("tex_n", load("res://assets/tex/ground_n.webp"))
	# rings of ever larger squares about the eye, each ring in twelve pieces, so what is behind the eye (or out of a shadow map) isn't drawn.
	# The shader puts the corners in their place; the pieces themselves only go along so that the engine knows where they are
	eye = Node3D.new(); eye.name = "Eye"; eye.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(eye); _make_spans(); ground_detail(96)

var fine := 0
var nets := {}                 # how fine -> its sixteen pieces, the same for every ring
## how many squares lie between the eye and the edge of each ring: 96, 144 or 192. Twice as many draw a mountain two kilometres away with triangles half the size
func ground_detail(k: int) -> void:
	if k == fine: return
	fine = k; for c in eye.get_children(): eye.remove_child(c); c.free()
	var cuts := [-k, 2 - k / 2, 0, k / 2 - 2, k]; if not nets.has(k): nets[k] = _net(cuts)
	rings = [[], [], [], []]; ring_at.fill(Vector2.INF); var m: ShaderMaterial = mats[0]; m.set_shader_parameter("net", float(k)); var reach := 1600.0      # the mountains behind the sun too, or trees at their feet glow with light that came through the rock
	for level in 7:
		var cell := pow(2.0, level)
		if level == 6 and k > 150: break      # six rings of this size already reach further than the mountains
		for pz in 4: for px in 4:
			if level > 0 and px in [1, 2] and pz in [1, 2]: continue
			var x0: int = cuts[px]; var z0: int = cuts[pz]; var w: int = cuts[px + 1] - x0 + 1; var h: int = cuts[pz + 1] - z0 + 1
			var mi := MeshInstance3D.new(); mi.mesh = nets[k][pz * 4 + px]; mi.material_override = m; mi.set_instance_shader_parameter("cell", cell)
			mi.custom_aabb = AABB(Vector3(x0 - 3, 0, z0 - 3) * cell + Vector3.UP * low, Vector3((w + 5) * cell, high - low, (h + 5) * cell))
			mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			if cell * (k / 2.0) > reach: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			eye.add_child(mi); if level < 4: rings[level].append([mi, mi.custom_aabb])

func _net(cuts: Array) -> Array:
	var out := []; var known := {}
	for pz in 4: for px in 4:
		var x0: int = cuts[px]; var z0: int = cuts[pz]; var w: int = cuts[px + 1] - x0 + 1; var h: int = cuts[pz + 1] - z0 + 1; var key := Vector2i(w, h); var vs := PackedVector3Array(); vs.resize(w * h); var i := 0
		for z in h: for x in w: vs[i] = Vector3(x + x0, 0, z + z0); i += 1
		if not known.has(key):      # every piece begins at an even corner, so one list will do for all of the same size
			var ids := PackedInt32Array(); ids.resize((w - 1) * (h - 1) * 6); var o := 0
			for z in h - 1: for x in w - 1:
				i = z * w + x; ids[o] = i; ids[o + 1] = i + 1
				if (x + z) % 2 == 0: ids[o + 2] = i + w + 1; ids[o + 3] = i; ids[o + 4] = i + w + 1; ids[o + 5] = i + w
				else: ids[o + 2] = i + w; ids[o + 3] = i + 1; ids[o + 4] = i + w + 1; ids[o + 5] = i + w
				o += 6
			known[key] = ids
		var arr := []; arr.resize(Mesh.ARRAY_MAX); arr[Mesh.ARRAY_VERTEX] = vs; arr[Mesh.ARRAY_INDEX] = known[key]
		var mesh := ArrayMesh.new(); mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); out.append(mesh)
	return out

## how low and how high the ground is in squares of 64 metres: boxes that fit the ground closely can be left out when the eye looks up or down
var lows: PackedFloat32Array = []
var highs: PackedFloat32Array = []
func _make_spans() -> void:
	lows.resize(4096); highs.resize(4096)
	for cz in 64: for cx in 64:
		var a := 1e9; var b := -1e9
		for j in 9:
			var i := (cz * 32 + j * 4) * n + cx * 32
			for k in 9: a = minf(a, heights[i]); b = maxf(b, heights[i]); i += 4
		lows[cz * 64 + cx] = a - 8.0; highs[cz * 64 + cx] = b + 8.0
func span(x0: float, x1: float, z0: float, z1: float) -> Vector2:
	if x0 < -2048.0 or z0 < -2048.0 or x1 > 2047.0 or z1 > 2047.0: return Vector2(low, high)      # beyond the edge it is a mirror picture
	var o := Vector2(1e9, -1e9)
	for cz in range(int((z0 + 2048.0) / 64.0), int((z1 + 2048.0) / 64.0) + 1): for cx in range(int((x0 + 2048.0) / 64.0), int((x1 + 2048.0) / 64.0) + 1): var i := cz * 64 + cx; o = Vector2(minf(o.x, lows[i]), maxf(o.y, highs[i]))
	return o

## the four finest rings, now and then as the eye moves on
var rings := []                # for each ring: [piece, its box]
var ring_at := [Vector2.INF, Vector2.INF, Vector2.INF, Vector2.INF]
func _fit(at: Vector3) -> void:
	for l in 4:
		var far := 4.0 * pow(2.0, l)
		if absf(at.x - ring_at[l].x) < far and absf(at.z - ring_at[l].y) < far: continue
		ring_at[l] = Vector2(at.x, at.z)
		for q in rings[l]: var b: AABB = q[1]; var s := span(at.x + b.position.x - far, at.x + b.end.x + far, at.z + b.position.z - far, at.z + b.end.z + far); b.position.y = s.x; b.size.y = s.y - s.x; q[0].custom_aabb = b
var eye: Node3D
var low := 0.0
var high := 0.0

func _make_ground_body() -> void:
	# sixteen by sixteen pieces: small ones are quick to search. The body joins the world last, or it is worked out anew for every piece
	var body := StaticBody3D.new(); body.name = "Ground"; body.collision_layer = 1
	var c := 128; height_img = height_img.duplicate(); height_img.adjust_bcs(1.0 / step, 1.0, 1.0)
	for cz in 16:
		for cx in 16:
			var s := HeightMapShape3D.new()
			s.map_width = c + 1; s.map_depth = c + 1
			s.map_data = height_img.get_region(Rect2i(cx * c, cz * c, c + 1, c + 1)).get_data().to_float32_array()
			var cs := CollisionShape3D.new(); cs.shape = s
			cs.scale = Vector3.ONE * step
			cs.position = Vector3((cx * c + c * .5) * step - (n - 1) * step * .5, 0, (cz * c + c * .5) * step - (n - 1) * step * .5)
			body.add_child(cs)
	add_child(body); height_img = null

func _make_sky() -> void:
	env = Environment.new()
	var sky := Sky.new()
	sky_mat = ShaderMaterial.new(); sky_mat.shader = load("res://shaders/sky.gdshader")
	var nt := NoiseTexture2D.new(); nt.width = 512; nt.height = 512; nt.seamless = true; nt.generate_mipmaps = true
	var fn := FastNoiseLite.new(); fn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH; fn.frequency = .012; fn.fractal_octaves = 6; fn.fractal_gain = .55
	nt.noise = fn; nt.normalize = true
	sky_mat.set_shader_parameter("noise_tex", nt)
	sky.sky_material = sky_mat
	sky.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.0
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.ssao_enabled = true; env.ssao_radius = 2.2; env.ssao_intensity = 1.5
	env.glow_enabled = true; env.glow_intensity = .55; env.glow_bloom = .04; env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_aerial_perspective = .3; env.fog_sky_affect = 0.0
	env.volumetric_fog_enabled = true; env.volumetric_fog_length = 220.0; env.volumetric_fog_density = .003
	env.volumetric_fog_anisotropy = .35; env.volumetric_fog_ambient_inject = .4; env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true; env.adjustment_contrast = 1.1
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 420.0
	sun.directional_shadow_split_1 = .05; sun.directional_shadow_split_2 = .15; sun.directional_shadow_split_3 = .42
	sun.directional_shadow_blend_splits = true
	sun.shadow_bias = .05; sun.shadow_normal_bias = 1.4; sun.light_angular_distance = .5
	sun.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(sun)

## A mood is a handful of numbers; the world slides from one to the next.
const AIR := .46
const MOODS := {
	"still": {elev = 24.0, azim = 205.0, energy = 1.5, color = Color(1.0, .90, .76), zenith = Color(.25, .36, .49), horizon = Color(.66, .64, .59), glow = Color(.75, .62, .45), lit = Color(.80, .78, .74), dark = Color(.42, .43, .44), cover = .58, fog = .0009, fogc = Color(.50, .50, .475), vol = .0035, stars = 0.0, aurora = 0.0, amb = 1.0, exp = 1.15, sat = .95, bright = 1.0},
	"rain": {elev = 30.0, azim = 215.0, energy = .85, color = Color(.82, .90, 1.0), zenith = Color(.30, .37, .45), horizon = Color(.45, .51, .56), glow = Color(.4, .45, .5), lit = Color(.55, .60, .66), dark = Color(.20, .23, .28), cover = .92, fog = .0013, fogc = Color(.22, .27, .32), vol = .005, stars = 0.0, aurora = 0.0, amb = 1.35, exp = 1.45, sat = .92, bright = 1.0},
	"fair": {elev = 34.0, azim = 222.0, energy = 1.9, color = Color(1.0, .94, .84), zenith = Color(.115, .26, .55), horizon = Color(.56, .69, .80), glow = Color(1.0, .8, .55), lit = Color(1.0, .97, .92), dark = Color(.44, .50, .60), cover = .54, fog = .00055, fogc = Color(.55, .67, .78), vol = .0007, stars = 0.0, aurora = 0.0, amb = 1.0, exp = 1.05, sat = 1.05, bright = 1.0},
	"gold": {elev = 10.0, azim = 238.0, energy = 2.1, color = Color(1.0, .70, .40), zenith = Color(.17, .26, .46), horizon = Color(.95, .66, .42), glow = Color(1.0, .55, .22), lit = Color(1.0, .78, .55), dark = Color(.42, .36, .44), cover = .52, fog = .0005, fogc = Color(.74, .52, .40), vol = .0022, stars = .1, aurora = 0.0, amb = 1.0, exp = 1.1, sat = 1.06, bright = 1.0},
	"night": {elev = 38.0, azim = 160.0, energy = .50, color = Color(.62, .78, 1.0), zenith = Color(.012, .022, .055), horizon = Color(.05, .085, .14), glow = Color(.12, .17, .27), lit = Color(.19, .27, .36), dark = Color(.04, .055, .09), cover = .36, fog = .0007, fogc = Color(.05, .085, .13), vol = .0012, stars = 1.0, aurora = 1.0, amb = 1.95, exp = 1.9, sat = 1.0, bright = 1.0},
}
var mood := {}
var shade := 0.0                # how much roof or forest is over the camera: the eye opens up slowly
var shade_n := 0
var shade_to := 0.0
var wood := 0.0                 # the part of it that is treetops: some sun comes through those
var wood_to := 0.0

func set_mood(m: Dictionary) -> void:
	mood = m
	var e := deg_to_rad(m.elev); var a := deg_to_rad(m.azim)
	var to_sun := Vector3(sin(a) * cos(e), sin(e), cos(a) * cos(e))
	sun.look_at_from_position(Vector3.ZERO, -to_sun, Vector3.UP)
	sun.light_energy = m.energy; sun.light_color = m.color
	for k in [["zenith", "zenith"], ["horizon", "horizon"], ["sun_glow", "glow"], ["cloud_lit", "lit"], ["cloud_dark", "dark"], ["cover", "cover"], ["stars", "stars"], ["aurora", "aurora"], ["bright", "bright"]]:
		sky_mat.set_shader_parameter(k[0], m[k[1]])
	env.fog_density = m.fog * .05; env.fog_light_color = m.fogc      # the rest is air() in the shaders
	var thick := smoothstep(.003, .010, m.fog); var hzn := Color(m.horizon); var blue := hzn.lerp(m.zenith, .62).lerp(Color(.36, .50, .70) * hzn.get_luminance() * 1.5, .5); for k in [["g_air_low", hzn.lerp(blue, .45 * (1.0 - thick)) * lerpf(.80, .92, thick)], ["g_air_blue", blue.lerp(hzn, thick) * lerpf(.62, .88, thick)], ["g_air_sun", Color(m.glow)]]: RenderingServer.global_shader_parameter_set(k[0], _lin(k[1]) * float(m.bright))
	RenderingServer.global_shader_parameter_set("g_air_k", m.fog * AIR); RenderingServer.global_shader_parameter_set("g_sun", to_sun); env.fog_sun_scatter = .0
	env.volumetric_fog_density = m.vol * lerpf(.05, .2, smoothstep(.0012, .004, m.vol))      # it lies over everything behind it, so a little is a lot: on a clear day the far mountains were grey paper, and only on High and Ultra
	env.volumetric_fog_albedo = Color(.9, .92, .95)
	# shade is lit by the open sky and a little by the ground, straight from the mood, so it never lags behind or differs between computers
	var hz: Color = m.horizon; var zn: Color = m.zenith; var am := hz.lerp(zn, .4); var gy := am.get_luminance(); am = am.lerp(Color(gy, gy, gy), .45).lerp(Color(m.color) * gy, .25)
	# the northern lights are violet high overhead: the sky's own share turned every shadow at night wine red. So by night the shade is the mood's alone, a little stronger
	var dark := smoothstep(.2, 1.0, float(m.stars)); am = am.lerp(Color(.095, .14, .185), dark)
	env.ambient_light_color = am; env.ambient_light_sky_contribution = .3 * (1.0 - dark); env.ambient_light_energy = m.amb * 1.75; env.tonemap_exposure = m.exp * (1.0 + shade * .75 + wood * .22); env.adjustment_saturation = m.sat

static func _lin(c: Color) -> Vector3: var l := c.srgb_to_linear(); return Vector3(l.r, l.g, l.b)

static func mix_mood(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var r := {}
	for k in a: r[k] = lerp(a[k], b[k], t)
	return r

func _process(dt: float) -> void:
	clock += dt
	if water == null: return
	var cam := get_viewport().get_camera_3d()
	if cam:
		var at := cam.get_global_transform_interpolated().origin; RenderingServer.global_shader_parameter_set("g_cam", at)
		if eye: eye.position = Vector3(at.x, 0, at.z); _fit(at)
		if flora: flora.follow(at)
		if shade_n % 6 == 0:
			var o := cam.global_position; var t := smoothstep(.15, .8, flora.canopy(o.x, o.z)) if flora and o.y < height(o.x, o.z) + 14.0 else 0.0
			wood_to = t
			if t < .7 and is_inside_tree():
				var q := PhysicsRayQueryParameters3D.create(o, o + Vector3(0, 26, 0), 3); if get_world_3d().direct_space_state.intersect_ray(q): t = .7
			shade_to = t
		shade_n += 1; shade = move_toward(shade, shade_to, dt * .55)
		if wood != wood_to: wood = move_toward(wood, wood_to, dt * .55); sun.shadow_opacity = 1.0 - .20 * wood
		if not mood.is_empty(): env.tonemap_exposure = mood.exp * (1.0 + shade * .75 + wood * .22)
	sky_mat.set_shader_parameter("t", clock)
	sky_mat.set_shader_parameter("drift", Vector2(.86, .5) * clock * .012)

func set_lake(y: float) -> void:
	if absf(y - lake_y) < .0005 and water.position.y == y: return
	lake_y = y; water.position.y = y

## how high the water stands here, and whether a place is past saving: another world answers these in its own way
func surface(_p: Vector3) -> float: return lake_y
func lost(_p: Vector3) -> bool: return false
## how deep the water is here; below zero when dry
func depth(p: Vector3) -> float:
	if p.x < -1000.0 or p.x > 500.0 or p.z < -900.0 or p.z > 2000.0: return -1.0
	return lake_y - height(p.x, p.z)

func _make_water() -> void:
	var p := PlaneMesh.new(); p.size = Vector2(1500, 2900); p.subdivide_width = 24; p.subdivide_depth = 48
	water = MeshInstance3D.new(); water.mesh = p; water.position = Vector3(-250, water_y, 550)
	water_mat = ShaderMaterial.new(); water_mat.shader = load("res://shaders/water.gdshader")
	water.material_override = water_mat; water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
