class_name Level
extends Node
## Everything there is to do on one giant: clamps, gate, heart, perches, sparks, hooks, mites, steam, and the waking.

const ACTIVE := 330.0
const START := {   # how it is before it wakes: [standing?, share of its full speed]
	"marrow": [0.0, 0.0], "thresher": [1.0, .45], "heron": [1.0, .5], "wether": [0.0, 0.0], "widow": [0.0, 0.0]}
const VOICE_SIZE := 60.0
const LAMPS := .55              # how bright its own lamps burn, awake
var id := ""
var main: Node
var bodies: Array[Giant] = []
var first: Giant
var clamps := []
var gate := {}
var heart := {}
var perches := []
var sparks := []
var hooks := []
var mites := []
var jets := []
var near := false
var waking := false
var wt := 0.0
var clock := 0.0
var call_in := 12.0
var beat := 0.0
var hit_done := false
var glow_c := Color(1.0, .56, .16)
var weather: Weather

func _init(id_: String, m: Node, b: Array[Giant]) -> void:
	id = id_; main = m; bodies = b; first = b[0]; name = "Level_" + id

func _ready() -> void:
	process_physics_priority = 5; weather = main.weather
	if id == "widow": glow_c = Color(.45, .75, 1.0)
	for bi in bodies.size():
		var g := bodies[bi]; g.stepped.connect(_footfall)
		var ks := g.marks.keys(); ks.sort()
		for k: String in ks:
			var key := "%s/%d/%s" % [id, bi, k]; var t := _local(g, k)
			if k.begins_with("clamp_"): clamps.append(Clamp.new(self, g, k, key, t, g.mark_on(k)))
			elif k.begins_with("perch_"): _perch(g, key, t)
			elif k.begins_with("spark_"): _spark(g, key, t, g.mark_on(k))
			elif k.begins_with("anchor_"): _hook(t, g.mark_on(k))
			elif k.begins_with("mite_"): mites.append(Mite.new(self, g, t))
			elif k.begins_with("jet_"): _jet(g, t)
			elif k == "gate": _gate(g, t)
			elif k == "heart": _heart(g, t)
	if Game.is_awake(id): first.rise = 1.0; first.speed = first.top_speed; _open(false); for g in bodies: g.kindle(1.0, LAMPS)
	else: first.rise = START[id][0]; first.speed = first.top_speed * START[id][1]
	if not Game.is_awake(id): for g in bodies: g.turning = 1.0 if id == "widow" else .55      # nobody should wait long for the crown to come round
	if left() == 0: _open(false)
	_lamps()

func _local(g: Giant, k: String) -> Transform3D:
	var m: Dictionary = g.marks[k]; var f := Vector3(m.f[0], m.f[1], m.f[2]); var u := Vector3(m.u[0], m.u[1], m.u[2])
	if absf(f.normalized().dot(u.normalized())) > .99: f = Vector3.FORWARD if absf(u.normalized().z) < .9 else Vector3.RIGHT
	return Transform3D(Basis.looking_at(f, u), Vector3(m.p[0], m.p[1], m.p[2]))

func left() -> int:
	var n := 0
	for c in clamps: if c.hits < 3: n += 1
	return n

# --- building ---------------------------------------------------------------------
func _perch(g: Giant, key: String, t: Transform3D) -> void:
	var m := Props.glow(glow_c, .05); var n := Props.make("perch"); n.transform = t.translated(-t.basis.y * float(g.marks[key.get_slice("/", 2)].get("drop", 0.0))); g.hull.add_child(n); n.add_child(Props.make("perch_lamp", m))      # the plate lies on the floor that is seen
	var pl := OmniLight3D.new(); pl.light_color = Color(1.0, .74, .46); pl.omni_range = 9.0; pl.omni_attenuation = 1.3; pl.light_energy = 1.6; pl.position = Vector3(0, 2.7, 0); pl.distance_fade_enabled = true; pl.distance_fade_begin = 60; pl.distance_fade_length = 25; n.add_child(pl)
	perches.append({g = g, key = key, t = t, m = m})

func _spark(_g: Giant, key: String, t: Transform3D, on: MovingPart) -> void:
	if key in Game.S.sparks: return
	sparks.append(main.make_spark(on, t, key))

func _hook(t: Transform3D, on: MovingPart) -> void:
	var m := Props.glow(Color(.4, .85, 1.0), .12); var n := Props.make("hook"); n.transform = t; on.add_child(n); n.add_child(Props.make("hook_glow", m)); n.set_meta("glow", m)
	n.add_to_group("anchor"); hooks.append(n)

func _jet(g: Giant, t: Transform3D) -> void:
	var s := Fx.it.steam(1.2); s.transform = t; g.hull.add_child(s); jets.append({g = g, t = t, p = s, off = jets.size() * 1.3})

func _gate(g: Giant, t: Transform3D) -> void:
	var lamp := []; for i in 4: lamp.append(Props.glow(glow_c, .06))
	var n := Props.make("gate_frame", lamp[0]); n.transform = t; g.hull.add_child(n); var l := Props.make("gate_l"); var r := Props.make("gate_r"); n.add_child(l); n.add_child(r); for q in [l, r]: q.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # a tween slides them, with the picture
	var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(5.0, 4.7, .6); c.shape = b; c.transform = t * Transform3D(Basis.IDENTITY, Vector3(0, 2.35, 0)); g.hull.add_child(c)
	gate = {g = g, t = t, l = l, r = r, solid = c, lamp = lamp, open = false}

func _heart(g: Giant, t: Transform3D) -> void:
	var m := Props.glow(glow_c, .12); var n := Props.make("heart_cage"); n.transform = t; g.hull.add_child(n); var c := Props.make("heart_core", m); n.add_child(c)
	var li := OmniLight3D.new(); li.light_color = glow_c; li.omni_range = 16.0; li.light_energy = 2.2; li.shadow_enabled = false; li.distance_fade_enabled = true; li.distance_fade_begin = 120; li.distance_fade_length = 40; n.add_child(li)
	heart = {g = g, t = t, node = n, core = c, m = m, light = li}

func _open(slow := true) -> void:
	if gate.is_empty() or gate.open: return
	gate.open = true; gate.solid.set_deferred("disabled", true)
	if slow:
		var tw := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT); tw.tween_property(gate.l, "position:x", -2.35, 2.4).set_delay(.6); tw.tween_property(gate.r, "position:x", 2.35, 2.4).set_delay(.6)
		Sound.play("gong", gate.g.hull.global_transform * gate.t.origin, 0, .7, 40)
	else: gate.l.position.x = -2.35; gate.r.position.x = 2.35

func _lamps() -> void:
	if gate.is_empty(): return
	var done := clamps.size() - left(); gate.lamp[0].set_shader_parameter("power", .06 + .8 * done / maxf(clamps.size(), 1))

# --- every step -------------------------------------------------------------------
func world_at(g: Giant, t: Transform3D, on: MovingPart = null) -> Transform3D: return (on if on else g.hull).now * t   # on: a turning piece

func _physics_process(dt: float) -> void:
	clock += dt; var p: Player = Game.player
	if p == null: return
	if waking: _waking(dt, p)
	near = Vector2(first.pos.x - p.global_position.x, first.pos.z - p.global_position.z).length() < ACTIVE
	if not near: return
	var o := p.global_position
	if not waking and p.kick_t > 0.0 and not hit_done: _try_kick(p)
	if p.kick_t <= 0.0: hit_done = false
	for c: Clamp in clamps: c.step(dt, p)
	for q in perches:
		if o.distance_squared_to(world_at(q.g, q.t).origin + q.g.hull.now.basis * q.t.basis.y * .6) < 5.0: _touch(q, p)
	for i in range(sparks.size() - 1, -1, -1):
		if main.try_spark(sparks[i], o): sparks.remove_at(i)
	for m: Mite in mites: m.step(dt, p)
	for j in jets:
		var on := fposmod(clock + j.off, 4.4) < 2.3; j.p.emitting = on; var t: Transform3D = world_at(j.g, j.t); var d := o - t.origin; var along := d.dot(t.basis.y)
		if on and along > -.5 and along < 7.5 and (d - t.basis.y * along).length() < 1.4 + along * .1 and not p.frozen:
			if p.mag: p.mag = false; p.lost_mag = 0.0; p.up = Vector3.UP
			p.grounded = false; p.vel += t.basis.y * (62.0 - along * 5.0) * dt
	for h in hooks:
		var hp := 1.6 if p.aim == h or p.rope == h else (.3 if p.can_tether else .05)
		if h.get_meta("pw", -1.0) != hp: h.set_meta("pw", hp); h.get_meta("glow").set_shader_parameter("power", hp)
	# the heart beats, faster when Burr is near
	if heart.size():
		var t: Transform3D = world_at(heart.g, heart.t); var d := o.distance_to(t.origin); var free: bool = gate.is_empty() or gate.open
		beat += dt * (1.7 if waking else lerpf(1.1, .55, clampf(d / 60.0, 0, 1))); var k := pow(maxf(0.0, sin(beat * TAU)), 6.0) + .6 * pow(maxf(0.0, sin(beat * TAU - 1.0)), 6.0)
		var pw := (1.1 + k * .5) if Game.is_awake(id) else (.10 + k * .35 + (.2 if free else 0.0)); if waking: pw += clampf(wt / 4.0, 0, 1) * 2.0
		heart.m.set_shader_parameter("power", pw); heart.light.light_energy = pw * 2.4; heart.core.rotation.y += dt * .5; heart.node.rotation.y += dt * .06 if waking else 0.0
		if not Game.is_awake(id) and free and d < 3.6 and not waking:
			main.prompt("use", Words.t("Wake %s") % id.capitalize())
			if p.ctl.hit("use"): wake()
	if Game.is_awake(id) and not waking:
		call_in -= dt
		if call_in < 0.0: call_in = randf_range(28, 70); Sound.play("voice/" + id, first.hull.global_position, 0, 1.0, VOICE_SIZE)

func _touch(q: Dictionary, p: Player) -> void:
	if p.frozen: return
	if p.grounded: p.hearts.fill()
	if p.perch_key == q.key or not p.grounded: return
	p.perch_key = q.key; p.set_perch(world_at(q.g, q.t), q.g.hull)
	for r in perches: r.m.set_shader_parameter("power", .05 if r != q else 1.3)
	Sound.play("perch"); Game.S.at = [id, q.key]; Game.dirty = true; p.ctl.rumble(.15, 0, .1); main.touched_perch()

func _try_kick(p: Player) -> void:
	for c: Clamp in clamps: if c.kicked(p): hit_done = true; return
	for m: Mite in mites:
		if m.alive and p.global_position.distance_to(m.at()) < 2.4: hit_done = true; m.die(p); return

func _snap(c: Clamp, o: Vector3) -> void:
	if c.node == null: return
	Game.add("clamps", c.key); c.done(); c.solid.queue_free(); var n: Node3D = c.node; c.node = null; var t := n.global_transform; n.reparent(main); n.global_transform = t; n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var v: Vector3 = c.on.now.basis * c.t.basis.y * 9.0 + Vector3(randf_range(-4, 4), 5, randf_range(-4, 4)); var ax := Vector3(randf(), randf(), randf()).normalized()
	var tw := main.create_tween(); tw.tween_method(func(s: float): n.global_transform = Transform3D(Basis(ax, s * 4.0) * t.basis, t.origin + v * s + Vector3.DOWN * 11.0 * s * s), 0.0, 4.0, 4.0); tw.tween_callback(n.queue_free)
	Sound.play("clamp_break", o, 4, 1.0, 26); Fx.burst("boom", o); Fx.burst("dust", o, Vector3.UP, 2.0); main.cam.shake = .6; main.hold(.09); (Game.player as Player).charge = 1.0
	shiver(1.0); Sound.play("voice/" + id, first.hull.global_position, -5, 1.12, VOICE_SIZE)
	var l := left(); _lamps(); main.hud.note("A clamp gives way", (Words.t("%d left") % l) if l else "The way to the heart is open"); main.burr.mood = 1.0
	if l == 0: _open()
	Game.save_game()

func shiver(k: float) -> void: first.shake_t = 0.0; first.shake_k = k

func _footfall(at: Vector3, _leg: int) -> void:
	var p: Player = Game.player
	if p == null: return
	var d := at.distance_to(p.global_position)
	if d > 700.0: return
	if d < 420.0: Fx.burst("foot", at + Vector3.UP * .5, Vector3.UP, 1.0 if d > 40 else .7)
	Sound.play("footfall", at, 3, 1.0 if id != "thresher" else 1.25, 46.0); main.cam.rumble_from(at, .30 if id != "thresher" else .16)
	RenderingServer.global_shader_parameter_set("g_foot", Vector4(at.x, at.y, at.z, 9.0))

# --- the waking --------------------------------------------------------------------
var skip := 0.0
func wake() -> void:
	if waking or main.busy(): return
	main.runs.stop(false); waking = true; wt = 0.0; skip = 0.0; var p: Player = Game.player; p.frozen = true; p.vel = Vector3.ZERO; p.to_legs()
	if p.ride == null: p.ride = heart.g.hull      # caught in the air: it goes up with the giant all the same
	main.hud.cinema(true); Sound.tune("wake_" + id, .5); Sound.play("wake"); main.burr.look_at_p = world_at(heart.g, heart.t).origin; main.cam.held = _film
	p.face = (world_at(heart.g, heart.t).origin - p.global_position).slide(Vector3.UP).normalized(); p._basis()
	var r0 := first.rise; var v0 := first.speed
	weather.take({"mood": {"marrow": World.MOODS.rain.merged({fog = .0008, vol = .0016, horizon = Color(.34, .40, .45)}, true), "thresher": World.MOODS.fair, "heron": World.MOODS.fair, "wether": World.MOODS.gold, "widow": World.MOODS.night}[id], "rain": 1.0 if id == "marrow" else 0.0, "snow": .8 if id == "widow" else 0.0})
	set_meta("r0", r0); set_meta("v0", v0); done_wake = false; own_at = Vector3.ZERO
	turns.clear(); shut = 0.0; firs.clear(); var far := first.stand * 2.5 + 75.0
	if Game.world.flora: for t: Vector3 in Game.world.flora.tree_spots: if absf(t.x - first.pos.x) < far and absf(t.y - first.pos.z) < far: firs.append(t)
var done_wake := false
const OWN := 14.4
const OWN_END := 19.4
var own_at := Vector3.ZERO
var own: Node                  # rain on the lens, or seeds on the wind
## the shot that belongs to this giant alone: where the camera stands, and what is in the air
func _air(s: GPUParticles3D, box: Vector3) -> void:
	s.one_shot = false; s.explosiveness = 0.0; s.preprocess = 3.0; s.visibility_aabb = AABB(Vector3.ONE * -120, Vector3.ONE * 240); var m: ParticleProcessMaterial = s.process_material; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = box
func _own(was: float, dt: float) -> void:
	if wt < OWN or wt >= OWN_END:
		if own: own.queue_free(); own = null
		return
	if own_at == Vector3.ZERO:
		var stand := Vector3(9, 0, -108) if id == "marrow" else Vector3(15, 0, -58); var hull := first.hull.now
		var at := func(a: float) -> Vector3: var q: Vector3 = hull * stand.rotated(Vector3.UP, a * .6); return main.ground(q.x, q.z, 2.0)
		own_at = at.call(_turn(2, at, hull * Vector3(0, 6, -52 if id == "marrow" else -8)) if id in ["marrow", "thresher"] else 0.0)
	if own == null and id == "marrow": own = Lens.new(); main.add_child(own)
	if own == null and id == "heron":      # the first wind takes what was loose
		var s := Fx.it._burst(900, 3.6, Fx.it.soft, Color(.93, .95, .97, .95), Vector2(.5, 1.2), Vector2(13, 21), 9.0, Vector3(0, -.5, 0), 0.0, false); _air(s, Vector3(30, 26, 30)); var q: QuadMesh = s.draw_pass_1; q.size = Vector2(1.9, .52)
		var fm: StandardMaterial3D = q.material.duplicate(); fm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; fm.proximity_fade_enabled = false; q.material = fm
		var pm: ParticleProcessMaterial = s.process_material; pm.angular_velocity_min = -160.0; pm.angular_velocity_max = 160.0; pm.direction = Vector3(.86, .05, .5); main.add_child(s); s.emitting = true; own = s
	if own == null and id == "widow":      # lights come loose and rise with the lamps
		var s := Fx.it._burst(320, 5.0, Fx.it.soft, Color(.45, 1.0, .92, .9), Vector2(.25, .7), Vector2(5, 11), 8.0, Vector3(0, .6, 0), 0.0, true); _air(s, Vector3(34, 6, 34)); main.add_child(s); s.emitting = true; own = s
	if own and id == "heron": own.global_position = first.hull.now * Vector3(16, lerpf(8.0, 64.0, smoothstep(OWN, OWN_END, wt)), lerpf(-36.0, -62.0, smoothstep(OWN, OWN_END, wt))) - Vector3(.86, .05, .5) * 26.0      # from upwind, so that it blows right through the picture
	if own and id == "widow": own.global_position = first.hull.now * Vector3(-6, -22, -10)
	if id == "wether": for i in 3: var at := OWN + .35 + i * 1.6; if was < at and wt >= at: var bl := first.hull.now * Vector3(0, -16.6, 4); Fx.shock(bl, Vector3.UP, 33.0, Color(.78, .48, .18), 1.6); Sound.play("gong", bl, 2.0, .62, 120.0)
	if own is Lens: own.rain(smoothstep(OWN, OWN + 1.6, wt), dt)
	if own == null and id == "thresher":
		var out := (first.hull.now * Vector3(0, 6, -8) - own_at).normalized(); var from := own_at + out * 15.0; var to := (out.cross(Vector3.UP) - out * .7 + Vector3.UP * .15).normalized()      # near the camera and past it, or nobody sees them
		var s := Fx.it._burst(700, 5.0, Fx.it.soft, Color(1.0, .90, .62, .95), Vector2(.12, .34), Vector2(3, 6), 16.0, Vector3(0, -.2, 0), .4, false); s.one_shot = false; s.explosiveness = 0.0; s.preprocess = 4.0; var sm: StandardMaterial3D = s.draw_pass_1.material.duplicate(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.proximity_fade_enabled = false; s.draw_pass_1.material = sm; var pm: ParticleProcessMaterial = s.process_material; pm.direction = to; pm.emission_sphere_radius = 12.0; pm.turbulence_enabled = true; pm.turbulence_noise_strength = 1.6; pm.turbulence_noise_scale = 4.0; pm.turbulence_influence_min = .05; pm.turbulence_influence_max = .16
		s.visibility_aabb = AABB(Vector3.ONE * -90, Vector3.ONE * 180); main.add_child(s); s.global_position = from; s.emitting = true; own = s

func _waking(dt: float, p: Player) -> void:
	var was := wt; wt += dt
	if p.ctl.held("jump") or p.ctl.held("use") and wt > 2.0: skip += dt
	else: skip = maxf(0.0, skip - dt * 2.0)
	if skip > 1.1 and wt < 22.0: wt = maxf(wt, 22.0)
	var v0: float = get_meta("v0"); var r0: float = get_meta("r0")
	if wt < 11.5: first.speed = move_toward(first.speed, 0.0, dt * 2.0)
	var k := smoothstep(5.6, 13.0, wt); first.rise = lerpf(r0, 1.0, k); first.stepping_free = .30 if wt > 5.0 and wt < 14.0 else 0.0
	if was < 4.6 and wt >= 4.6: shiver(1.6); Sound.play("voice/" + id, first.hull.global_position, 0, .9, VOICE_SIZE * 2)
	if wt > 4.6 and wt < 12.0: main.cam.shake = maxf(main.cam.shake, .12)
	for i in 6: if was < 6.0 + i * .9 and wt >= 6.0 + i * .9: var l: Giant.Leg = first.legs[i % first.legs.size()]; Fx.burst("foot", l.at, Vector3.UP, 1.3); Sound.play("footfall", l.at, 3, 1.0, 60)
	weather.force_k = smoothstep(10.5, 13.0, wt)
	if was < 12.0 and wt >= 12.0 and not done_wake:
		done_wake = true; Game.add("awake", id); Game.woke.emit(id); for g in bodies: g.turning = 1.0
		main.cam.shake = .7; p.ctl.rumble(1, 1, 1.0); weather.flash = 1.0 if id == "marrow" else 0.0; Sound.play("voice/" + id, first.hull.global_position, 4, 1.0, VOICE_SIZE * 3); Fx.burst("boom", world_at(heart.g, heart.t).origin, Vector3.UP, 3.0); Game.save_game()
		if id == "marrow": Sound.play("thunder")
		weather.roll(first.pos, {"marrow": Color(.20, .42, .75), "thresher": Color(.42, .75, .12), "heron": Color(.30, .42, .52), "wether": Color(.78, .36, .07), "widow": Color(.10, .55, .48)}[id])
	for g in bodies: g.kindle(clampf((wt - 14.6) / 4.0, 0.0, 1.0) if id == "widow" else clampf((wt - 11.0) / 3.0, 0.0, 1.0), LAMPS)
	_own(was, dt)
	if wt > 13.0: first.speed = move_toward(first.speed, first.top_speed, dt * .8)
	if wt > 24.0:
		if own: own.queue_free(); own = null
		waking = false; first.rise = 1.0; first.stepping_free = 0.0; p.frozen = false; main.cam.held = Callable(); main.cam.snap(); main.burr.look_at_p = Vector3.INF; main.hud.cinema(false); main.burr.mood = 1.0
		weather.let_go()
		if skip > 1.0:       # Burr goes with whatever it stands on, however far that jumps
			var at := p.ride.now.affine_inverse() * p.global_transform if p.ride else p.global_transform
			for g in bodies: g.place(g.s)
			if p.ride: p.global_transform = p.ride.now * at; p.up = Vector3.UP; p.reset_physics_interpolation()
		main.after_wake(id)

var firs: PackedVector3Array      # the trees round a waking giant: x, z, how large
var turns := {}
var shut := 0.0                 # the most wood any of these shots had to take (the tests look)
## how much wood stands between a camera and what it looks at
func firs_before(c: Vector3, l: Vector3) -> float:
	var v := Vector2(l.x - c.x, l.z - c.z); var far := maxf(v.length(), .1); v /= far; var sum := 0.0
	for t in firs:
		var q := Vector2(t.x - c.x, t.y - c.z); var on := q.dot(v)
		if on < -6.0 or on > far * .85: continue
		var tall := 20.0 * t.z; var up := (lerpf(c.y, l.y, clampf(on / far, 0.0, 1.0)) - Game.world.height(t.x, t.y)) / tall      # where the line of sight passes: 0 at its foot, 1 at its top
		if up > 1.0: continue
		var wide := 5.0 * t.z * (1.0 - maxf(up, 0.0)) + 1.5 + maxf(on, 0.0) * .12
		if absf(q.cross(v)) < wide: sum += 8.0 if q.length() < 9.0 else 30.0 / (30.0 + on)
	return sum
## a shot is turned round the giant until the wood leaves the view open; chosen once, as it begins
func _turn(shot: int, at: Callable, l: Vector3) -> float:
	if not turns.has(shot):
		var best := INF
		for a: float in [0.0, .2, -.2, .4, -.4, .6, -.6, .85, -.85, 1.1, -1.1, 1.4, -1.4]:
			var k := firs_before(at.call(a), l) + absf(a) * .5
			if k < best: best = k; turns[shot] = a
		shut = maxf(shut, best)
	return turns[shot]
func _film(cam: Camera3D, _dt: float) -> void:
	var b := Basis(Vector3.UP, first.yaw); var ht := world_at(heart.g, heart.t).origin; var o := first.pos; var h := lerpf(first.rest, first.stand, first.rise); var size := first.stand; var c := Vector3.ZERO; var l := Vector3.ZERO; var fv := 50.0
	if wt < 5.0:
		# over Burr's shoulder, slowly round: the way in is always clear there
		var p: Player = Game.player; var way := (ht - p.global_position).slide(Vector3.UP).normalized(); var side := way.cross(Vector3.UP); var k := smoothstep(0.0, 5.0, wt)
		c = p.global_position - way * lerpf(3.4, 2.5, k) + side * lerpf(-1.3, 1.2, k) + Vector3.UP * lerpf(1.1, .45, k); l = p.global_position.lerp(ht, .62) + Vector3.UP * .35; fv = 46.0
	elif wt < 8.6:
		var lg: Giant.Leg = first.legs[0]; var out := (lg.at - o).slide(Vector3.UP).normalized(); l = o + Vector3.UP * (h + 4.0) + out * 4.0; fv = 66.0
		var at := func(a: float) -> Vector3: var q := lg.at + (out * 17.0 + b * Vector3(0, 0, -16)).rotated(Vector3.UP, a); q.y = Game.world.height(q.x, q.z) + 2.2; return q
		c = at.call(_turn(0, at, l))
	elif wt < OWN:
		var a2 := (wt - 8.6) * .035; var r := size * 2.5 + 45.0; l = o + Vector3.UP * h * .85; fv = 52.0
		var at := func(a: float) -> Vector3: var q := o + (b * Vector3(sin(.75 + a + a2), 0, -cos(.75 + a + a2))) * r; q.y = maxf(Game.world.height(q.x, q.z) + 6.0, o.y + size * .35) + (wt - 8.6) * 2.2; return q
		c = at.call(_turn(1, at, o + Vector3.UP * h * .4))
	elif wt < OWN_END:      # a shot of its own
		var k := smoothstep(OWN, OWN_END, wt); var t := first.hull.now; fv = 54.0
		match id:
			"marrow": c = own_at; l = t * Vector3(0, 6, -52); fv = 62.0      # she comes on through the rain, over the lens
			"thresher": c = own_at; l = t * Vector3(0, 6, -8); fv = 58.0                # the seeds go by
			"heron": var y := lerpf(2.0, 60.0, k); c = t * Vector3(lerpf(34, 24, k), y + 3.0, lerpf(-44, -78, k)); l = t * Vector3(0, y, lerpf(-22, -42, k))      # up the neck, as it unfolds
			"wether": c = t * Vector3(lerpf(17, 11, k), -27.0, lerpf(-20, -10, k)); l = t * Vector3(0, -4, 4); fv = 66.0      # under the bells
			_: c = t * Vector3(lerpf(-46, -38, k), lerpf(-16, 12, k), -52); l = t * Vector3(0, lerpf(2, 30, k), 6)       # lamp after lamp, from the feet to the crown
	else:
		# [how far off, how high (of its height, and more), looks how high, how far ahead]
		var q: Array = {"widow": [105.0, .3, 6.0, 1.15, -60.0], "heron": [150.0, 1.0, 40.0, 1.45, -20.0], "thresher": [125.0, 1.0, 34.0, .7, 10.0]}.get(id, [105.0, 1.0, 34.0, .8, -60.0])
		var a3 := (wt - OWN_END) * .03; c = o + b * Vector3(-sin(2.5 + a3) * q[0], size * q[1] + q[2] + (wt - OWN_END) * 2.0, -cos(2.5 + a3) * q[0]); l = o + b * Vector3(0, size * q[3], q[4]); fv = 58.0
	c.y = maxf(c.y, Game.world.height(c.x, c.z) + (26.0 if wt >= OWN_END else 1.6))      # over the trees at the end, or a branch hangs before the lens
	var s: float = main.cam.shake * main.cam.shake * main.cam.shake_scale; main.cam.shake = maxf(0.0, main.cam.shake - _dt * .5)
	c += Vector3(sin(clock * 43.0), sin(clock * 51.0), cos(clock * 47.0)) * s * .5
	cam.fov = fv; cam.look_at_from_position(c, l)
