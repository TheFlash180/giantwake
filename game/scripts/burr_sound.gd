class_name BurrSound
extends Node
## What Burr sounds like, and the dust it makes.
var m: Node
var p: Player
var was_ready := true
var chirp := 8.0
func _init(main: Node) -> void: m = main; p = main.pl
func _ready() -> void:
	p.landed.connect(func(v: float): 
		if v > 3.0: _land(v); Fx.burst("dust" if v > 12.0 else "puff", p.global_position - p.up * .5, p.up, clampf(v / 16.0, .5, 1.6)))
	p.hopped.connect(func(air: bool): Sound.play("hop" if air else "jump", Vector3.INF, -2); Fx.burst("puff", p.global_position - p.up * .5, p.up, .7))
	p.kicked.connect(func(): Sound.play("kick", Vector3.INF, 6); Fx.shock(p.global_position + p.face * (.9 if not p.wheel else -.6), p.face, .95 if not p.wheel else 1.4); Fx.burst("sparks", p.global_position - p.face * .4, -p.face + p.up * .4, .5))
	p.shifted.connect(func(w: bool): Sound.play("fold" if w else "unfold", Vector3.INF, -2))
	p.pulled_free.connect(func(): Sound.play("recall", Vector3.INF, -6); Fx.burst("shine", p.global_position); m.fall_top = -1e9)
	p.recalled.connect(func(): Sound.play("recall"); Fx.burst("shine", p.global_position); m.fall_top = -1e9; m.held_t = 0.0)
	p.knocked.connect(func(): Sound.play("hurt", Vector3.INF, 2); m.cam.shake = maxf(m.cam.shake, .4); m.burr.mood = -1.0; Sound.play("bark", p.global_position, -4, .75))
	p.splashed.connect(func(big: bool): Fx.burst("splash", p.global_position, Vector3.UP, 1.6 if big else 1.0); Sound.play("splash", Vector3.INF, 2 if big else -3, .85 if big else 1.0))
	p.tethered.connect(func(on: bool): Sound.play("tether_hit" if on else "tether_off", Vector3.INF, 2); if on: Sound.play("tether_out", Vector3.INF, 2))
	m.burr.footfall.connect(func(at: Vector3): Sound.play("step_metal" if p.ride else "step_dirt", Vector3.INF, -11); if p.vel.length() > 7.0 and not p.ride: Fx.burst("puff", at, Vector3.UP, .35))
	RenderingServer.frame_pre_draw.connect(_rope); rope = MeshInstance3D.new(); rope.mesh = ImmediateMesh.new(); rope.top_level = true; rope.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(rope)
	rope_mat = StandardMaterial3D.new(); rope_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; rope_mat.albedo_color = Color(.5, .9, 1.4); rope_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
## the knock by how hard Burr comes down, and with it what the ground does
func _land(v: float) -> void:
	var n := "land_soft" if v < 7.0 else "land" if v < 14.0 else "land_hard" if v < 24.0 else "land_crash"
	Sound.play(n, Vector3.INF, clampf(remap(v, 3.0, 14.0, -8.0, 1.0), -8.0, 3.0)); Sound.play("on_metal" if p.ride else "on_dirt", Vector3.INF, clampf(remap(v, 3.0, 20.0, -14.0, 0.0), -14.0, 1.0), clampf(remap(v, 4.0, 26.0, 1.15, .85), .85, 1.15))
var rope: MeshInstance3D
var rope_mat: StandardMaterial3D
var mag_was := false
func _exit_tree() -> void: RenderingServer.frame_pre_draw.disconnect(_rope)
func _rope() -> void:
	var im: ImmediateMesh = rope.mesh; im.clear_surfaces()
	if p.rope == null or not is_instance_valid(p.rope): return
	var a: Vector3 = m.burr.core.global_position; var b := p.rope.get_global_transform_interpolated().origin - Vector3.UP * (.45 if p.haul else .7); var c := get_viewport().get_camera_3d().global_position; im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP, rope_mat); var n := 14
	for i in n + 1:
		var k := float(i) / n; var q := a.lerp(b, k); var s := (b - a).cross(q - c).normalized() * .028; q += s.normalized() * sin(k * 22.0 + m.clock * 40.0) * .05 * (1.0 - k) * (clampf(1.0 - p.air_t * 2.0, 0, 1) if not p.haul else clampf(.7 - p.strain * 1.6, 0.0, 1.0)); im.surface_add_vertex(q - s); im.surface_add_vertex(q + s)
	im.surface_end()
func _process(dt: float) -> void:
	var v := p.vel.length(); var roll := p.wheel and p.grounded and v > .8; var k := clampf(v / 26.0, 0, 1.3); var metal := p.ride != null
	Sound.loop("roll_mag", (.12 + k * .5) if p.mag else 0.0, .55 + k * .75); Sound.loop("roll_metal", .6 if p.grip else ((.1 + k * .45) if roll and metal and not p.mag else 0.0), .7 + p.grip.w * .25 if p.grip else .6 + k * .7); Sound.loop("roll_dirt", (.1 + k * .5) if roll and not metal and not p.skimming else 0.0, .6 + k * .6)
	Sound.loop("river", k * .8 if p.skimming else 0.0, 1.4); Sound.loop("glide", .45 + clampf(v / 20.0, 0, 1) * .35 if p.gliding else 0.0, .9 + clampf(v / 20.0, 0, 1) * .2); Sound.loop("tether_reel", (.5 if not p.haul else p.strain * .7) if p.rope else 0.0, 1.0 if not p.haul else .45 + p.strain * .5)
	var br := p.brake * clampf(v / 14.0, 0, 1) if roll else 0.0; Sound.loop("brake", maxf(br * .6, m.feel.edge * .5), .75 + k * .4)
	if br > .25 and fmod(m.clock, .06) < dt: Fx.burst("sparks" if metal else "puff", p.global_position - p.up * .5, p.up * .5 - p.vel.normalized(), .35 if metal else .7)
	if p.skimming and fmod(m.clock, .12) < dt: Fx.burst("splash", p.global_position - Vector3.UP * .5, Vector3.UP - p.vel.normalized(), .6)
	if p.mag != mag_was: mag_was = p.mag; Sound.play("mag_on" if p.mag else "mag_off", Vector3.INF, -1)
	var r := p.charge >= .98; if r and not was_ready: Sound.play("ready", Vector3.INF, -6)
	was_ready = r; chirp -= dt; if chirp < 0.0: chirp = randf_range(16, 45); if m.phase == "play" and v < 9.0 and not p.frozen: Sound.play("bark", p.global_position, -9)
	var near: Level = null; for l: Level in m.levels.values(): if l.near: near = l
	if near: var d := p.global_position.distance_to(near.first.hull.global_position); Sound.loop("engine", clampf(1.0 - d / 150.0, 0, 1) * (.30 if near.first.speed > .1 else .14), .8 + near.first.speed * .03); var h: float = p.global_position.distance_to(near.world_at(near.heart.g, near.heart.t).origin) if near.heart.size() else 99.0; Sound.loop("fire_heart", clampf(1.0 - h / 30.0, 0, 1) * .6); var jet := 99.0; for j in near.jets: jet = minf(jet, p.global_position.distance_to(j.p.global_position)); Sound.loop("steam", clampf(1.0 - jet / 24.0, 0, 1) * .5)
	else: Sound.loop("steam", 0.0); Sound.loop("engine", 0.0); Sound.loop("fire_heart", 0.0)
