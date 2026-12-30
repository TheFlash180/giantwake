class_name Fx
extends Node3D
## Dust, sparks, steam, splashes, rain and snow. One-shot bursts come from small pools.

static var it: Fx
var soft: Texture2D
var puff: Texture2D
var pools := {}
var rain: GPUParticles3D
var snow: GPUParticles3D
var motes: GPUParticles3D
var rain_want := 0.0
var snow_want := 0.0
var motes_want := 0.0
var _rain := 0.0
var _snow := 0.0
var _motes := 0.0
var trail: GPUParticles3D
var density := 1.0

func _ready() -> void:
	it = self; soft = _tex(0); puff = _tex(1)
	_pool("dust", 10, func(): return _burst(18, 1.1, puff, Color(.62, .56, .46, .34), Vector2(.5, 1.6), Vector2(1.0, 3.2), 65.0, Vector3(0, .5, 0), 2.2, false))
	_pool("puff", 8, func(): return _burst(8, .6, puff, Color(.65, .6, .5, .26), Vector2(.25, .7), Vector2(.4, 1.4), 70.0, Vector3(0, .6, 0), 2.6, false))
	_pool("foot", 6, func(): return _burst(90, 4.5, puff, Color(.58, .52, .42, .42), Vector2(3.0, 9.0), Vector2(6.0, 17.0), 80.0, Vector3(0, .6, 0), 1.7, false))
	_pool("sparks", 10, func(): return _burst(34, .7, soft, Color(1.0, .62, .22, 1.0), Vector2(.05, .13), Vector2(5.0, 15.0), 60.0, Vector3(0, -16, 0), .4, true))
	_pool("boom", 4, func(): return _burst(110, 1.5, soft, Color(1.0, .58, .2, 1.0), Vector2(.08, .3), Vector2(7.0, 24.0), 180.0, Vector3(0, -14, 0), .7, true))
	_pool("shine", 8, func(): return _burst(26, 1.0, soft, Color(1.0, .8, .42, 1.0), Vector2(.06, .2), Vector2(1.5, 5.0), 180.0, Vector3(0, 2.0, 0), 2.0, true))
	_pool("splash", 8, func(): return _burst(40, .9, soft, Color(.75, .85, .9, .6), Vector2(.08, .3), Vector2(3.0, 8.0), 38.0, Vector3(0, -14, 0), .3, false))
	for i in 5: shocks.append(_hoop())
	rain = _fall(2600, .9, Vector3(26, 1, 26), 15.0, Color(.72, .80, .88, .30), Vector2(.018, .85), Vector3(1.5, -24, .8), 0.0)
	snow = _fall(2200, 7.0, Vector3(26, 1, 26), 12.0, Color(.95, .97, 1.0, .9), Vector2(.055, .055), Vector3(1.4, -2.4, .8), 1.2)
	motes = _fall(260, 9.0, Vector3(22, 5, 22), 3.0, Color(1.0, .92, .70, .8), Vector2(.045, .045), Vector3(.9, .12, .5), .9)
	trail = _burst(70, .8, puff, Color(.62, .56, .46, .22), Vector2(.25, .8), Vector2(.3, 1.2), 50.0, Vector3(0, .5, 0), 1.6, false); trail.one_shot = false; trail.emitting = false; trail.explosiveness = 0.0; add_child(trail)

## a thin hoop of air that opens and is gone: the moment of a kick
var shocks := []
func _hoop() -> MeshInstance3D:
	var n := 128; var im := Image.create(n, n, true, Image.FORMAT_RGBA8)
	for y in n: for x in n:
		var v := Vector2(x - n * .5 + .5, y - n * .5 + .5) / (n * .5); var d := v.length(); var ray := .55 + .45 * sin(v.angle() * 9.0) * sin(v.angle() * 5.0 + 1.0)
		im.set_pixel(x, y, Color(1, 1, 1, clampf(smoothstep(.80, .94, d) * smoothstep(1.0, .96, d) * (.25 + .75 * ray * ray) + smoothstep(.45, .92, d) * smoothstep(.97, .90, d) * .07 * ray, 0, 1)))
	im.generate_mipmaps(); var q := QuadMesh.new(); q.size = Vector2.ONE * 2.0; var m := StandardMaterial3D.new(); m.albedo_texture = ImageTexture.create_from_image(im); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.disable_receive_shadows = true
	q.material = m; var h := MeshInstance3D.new(); h.mesh = q; h.visible = false; h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; h.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(h); return h
static func shock(at: Vector3, dir: Vector3, size: float, c := Color(1.0, .74, .42), secs := .26) -> void:
	if it == null or dir.length() < .01: return
	var h: MeshInstance3D = it.shocks.pop_front(); it.shocks.append(h); if h.has_meta("tw") and h.get_meta("tw").is_valid(): h.get_meta("tw").kill()
	var m: StandardMaterial3D = h.mesh.material; dir = dir.normalized(); h.visible = true; h.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP if absf(dir.y) < .95 else Vector3.RIGHT), at); h.scale = Vector3.ONE * size * .25; m.albedo_color = Color(c, .62)
	var tw := h.create_tween().set_parallel(); h.set_meta("tw", tw); tw.tween_property(h, "scale", Vector3.ONE * size, secs).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT); tw.tween_property(m, "albedo_color:a", 0.0, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); tw.chain().tween_callback(h.hide)

func _tex(kind: int) -> Texture2D:
	var n := 96; var im := Image.create(n, n, true, Image.FORMAT_RGBA8); var fn := FastNoiseLite.new(); fn.frequency = .045; fn.fractal_octaves = 4; fn.seed = 5
	for y in n: for x in n:
		var d := Vector2(x - n * .5 + .5, y - n * .5 + .5).length() / (n * .5); var a := clampf(1.0 - d, 0, 1)
		a = pow(a, 2.2) if kind == 0 else clampf(smoothstep(0.0, .75, a) * (.35 + fn.get_noise_2d(x, y) * 1.5 + .3), 0, 1)
		im.set_pixel(x, y, Color(1, 1, 1, a))
	im.generate_mipmaps(); return ImageTexture.create_from_image(im)

func _mat(t: Texture2D, bright: bool, stretch: bool) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_texture = t; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; m.distance_fade_min_distance = .4; m.distance_fade_max_distance = 2.2      # nothing swells up right before the eye
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if not stretch else BaseMaterial3D.BILLBOARD_FIXED_Y; m.billboard_keep_scale = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if bright: m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = Color(3.0, 3.0, 3.0)
	else: m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED; m.proximity_fade_enabled = not stretch; m.proximity_fade_distance = .8
	m.disable_receive_shadows = true
	return m

func _burst(n: int, life: float, t: Texture2D, c: Color, size: Vector2, sp: Vector2, spread: float, g: Vector3, damp: float, bright: bool) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.one_shot = true; p.explosiveness = .92; p.emitting = false; p.randomness = .5; p.fixed_fps = 0; p.local_coords = false; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = spread; m.initial_velocity_min = sp.x; m.initial_velocity_max = sp.y; m.gravity = g; m.damping_min = damp * .6; m.damping_max = damp * 1.4
	m.scale_min = size.x; m.scale_max = size.y; m.angle_min = 0; m.angle_max = 360; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = size.y * .3; m.color = c
	var cv := Curve.new(); cv.add_point(Vector2(0, .35 if not bright else 1.0)); cv.add_point(Vector2(1, 1.0 if not bright else .1)); var ct := CurveTexture.new(); ct.curve = cv; m.scale_curve = ct
	var gr := Gradient.new(); gr.set_color(0, Color(1, 1, 1, 1)); gr.set_color(1, Color(1, 1, 1, 0)); gr.add_point(.12, Color(1, 1, 1, 1)); var gt := GradientTexture1D.new(); gt.gradient = gr; m.color_ramp = gt
	p.process_material = m; var q := QuadMesh.new(); q.material = _mat(t, bright, false); p.draw_pass_1 = q; p.visibility_aabb = AABB(Vector3.ONE * -40, Vector3.ONE * 80); return p

func _fall(n: int, life: float, box: Vector3, above: float, c: Color, size: Vector2, v: Vector3, turb: float) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.emitting = false; p.local_coords = false; p.fixed_fps = 0; p.preprocess = 0.0; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; p.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = box; m.direction = v.normalized(); m.spread = 2.0 if turb == 0.0 else 12.0; m.initial_velocity_min = v.length() * .85; m.initial_velocity_max = v.length() * 1.1; m.gravity = Vector3.ZERO; m.color = c
	m.scale_min = .7; m.scale_max = 1.3
	if turb > 0.0: m.turbulence_enabled = true; m.turbulence_noise_strength = turb; m.turbulence_noise_scale = 3.0; m.turbulence_influence_min = .04; m.turbulence_influence_max = .12
	var q := QuadMesh.new(); q.size = size; q.material = _mat(soft, false, size.y > size.x * 3.0); q.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; q.material.proximity_fade_enabled = false; p.process_material = m; p.draw_pass_1 = q
	p.set_meta("above", above); p.visibility_aabb = AABB(Vector3(-40, -40, -40), Vector3(80, 80, 80)); add_child(p); return p

func _pool(n: String, cnt: int, f: Callable) -> void:
	var l := []
	for i in cnt: var p: GPUParticles3D = f.call(); add_child(p); l.append(p)
	pools[n] = [l, 0]

static func burst(n: String, at: Vector3, dir := Vector3.UP, size := 1.0, tint := Color.WHITE) -> void:
	if it == null: return
	var q: Array = it.pools[n]; var p: GPUParticles3D = q[0][q[1]]; q[1] = (q[1] + 1) % q[0].size()
	p.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())) if dir.normalized().dot(Vector3.UP) > -.999 else Basis(Vector3.RIGHT, PI), at); p.scale = Vector3.ONE * size
	p.restart(); p.emitting = true

func _process(dt: float) -> void:
	var c := get_viewport().get_camera_3d()
	if c == null: return
	var o := c.get_global_transform_interpolated().origin; var f := -c.global_basis.z
	_rain = move_toward(_rain, rain_want * density, dt * .3); _snow = move_toward(_snow, snow_want * density, dt * .3); _motes = move_toward(_motes, motes_want * density, dt * .3)
	for k in [[rain, _rain], [snow, _snow], [motes, _motes]]:
		var p: GPUParticles3D = k[0]; p.emitting = k[1] > .02; p.amount_ratio = clampf(k[1], .01, 1.0); p.global_position = o + Vector3(f.x * 9, p.get_meta("above"), f.z * 9)
	var pl: Player = Game.player
	if pl:
		var fast := pl.wheel and pl.grounded and not pl.ride and pl.vel.length() > 7.0
		trail.emitting = fast; trail.amount_ratio = clampf(pl.vel.length() / 30.0, .1, 1.0) * density; trail.global_position = pl.global_position - Vector3.UP * .45

## a jet of steam that can be switched on and off
func steam(size := 1.0) -> GPUParticles3D:
	var p := _burst(44, .75, puff, Color(.92, .93, .95, .32), Vector2(.4, 1.5) * size, Vector2(9.0, 13.0) * size, 7.0, Vector3(0, 1, 0), 3.0, false); p.one_shot = false; p.explosiveness = 0.0; p.local_coords = true; return p
