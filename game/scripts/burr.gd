class_name Burr
extends Node3D
## How Burr looks and moves its body. Reads the player, never steers it.

var p: Player
var core: Node3D
var eye: Node3D
var face: ShaderMaterial
var rims: Array = []
var legs: Array = []       # [thigh, shin, foot]
var mast: Node3D
var mat: ShaderMaterial
var shell: ShaderMaterial
var glow_eye: ShaderMaterial
var glow_back: ShaderMaterial
var glow_core: ShaderMaterial      # the three lights on its back: how many hearts it has
var glow_rim: ShaderMaterial
var fold := 0.0            # 0 on legs, 1 a wheel
var fold_v := 0.0
var walk := 0.0
var squash := 0.0
var squash_v := 0.0
var lean := Vector2.ZERO
var last := Vector3.ZERO
var blink := 2.0
var mood := 0.0            # -1 worried .. 1 glad
var mast_a := Vector2.ZERO
var mast_v := Vector2.ZERO
var look_at_p: Vector3 = Vector3.INF
var clock := 0.0
var foot_l: Array = [Vector3.ZERO, Vector3.ZERO]
var planted := [false, false]
signal footfall(at: Vector3)
var paint := [Color("d9d0b8"), Color("d8752a"), Color("2b2c2e"), Color("8a8a84"), Color("8a8a84"), Color("8a8a84"), Color("8a8a84"), Color("8a8a84")]

func _init(player: Player) -> void: p = player

func _ready() -> void:
	process_physics_priority = 20; top_level = true; physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mat = ShaderMaterial.new(); mat.shader = _thin("res://shaders/hull.gdshader"); thin.append(mat)
	mat.set_shader_parameter("tex_a", load("res://assets/tex/hull_a.webp")); mat.set_shader_parameter("tex_n", load("res://assets/tex/hull_n.webp"))
	mat.set_shader_parameter("scale", .8); mat.set_shader_parameter("moss", 0.0); mat.set_shader_parameter("clean", .72)
	shell = mat.duplicate(); shell.set_shader_parameter("clean", .97); thin.append(shell)      # the face is kept clean
	set_paint(paint)
	glow_eye = _glow(Color(1.0, .72, .34), .9); glow_back = _glow(Color(1.0, .5, .12), .8); glow_core = _glow(Color(1.0, .5, .12), .8); glow_rim = _glow(Color(1.0, .5, .12), .5)
	var sc: Node = load("res://assets/models/burr.glb").instantiate(); var ms := {}
	for m in sc.find_children("*", "MeshInstance3D", true, false): ms[String(m.name)] = m.mesh
	sc.queue_free()
	core = _mesh(ms.core, self, glow_core); eye = _mesh(ms.eye, core, glow_eye)
	for i in ms.eye.get_surface_count(): if eye.get_surface_override_material(i) == mat: eye.set_surface_override_material(i, shell)
	face = ShaderMaterial.new(); face.shader = _thin("res://shaders/face.gdshader"); thin.append(face); _mesh(ms.visor, eye, face)
	for i in 2:
		var h := Node3D.new(); core.add_child(h); rims.append([h, _mesh(ms.rim, h, glow_rim)])
		legs.append([_mesh(ms.thigh, self, glow_eye), _mesh(ms.shin, self, glow_eye), _mesh(ms.foot, self, glow_eye)])
	add_child(Jets.new(p, core))
	mast = _mesh(ms.mast, core, glow_back); mast.position = Vector3(.06, .28, .16)
	p.landed.connect(func(v): squash_v -= clampf(v * .55, 0, 9); if v > 27.0: due = "dizzy"; due_t = 1.5)
	p.knocked.connect(func(): due = "dizzy"; due_t = 4.0)
	p.splashed.connect(func(big: bool): if big: soaked = true)
	Game.changed.connect(func(w: String): if w in ["clamp", "medal"] and due == "": due = "proud"; due_t = 5.0)
	p.hopped.connect(func(_a): squash_v += 4.5)
	p.kicked.connect(func(): squash_v += 2.0; mood = 1.0; kick_leg = 1 - kick_leg; kick_u = 0.0)

func set_paint(c: Array) -> void:
	paint = c; var a := PackedColorArray(); for k in c: a.append(k)
	mat.set_shader_parameter("paints", a); shell.set_shader_parameter("paints", a)

## Burr's own copy of a shader, which can thin away when the camera is squeezed up close
var thin: Array[ShaderMaterial] = []
var seen := 1.0
static var _thins := {}
func _thin(path: String) -> Shader:
	if not _thins.has(path):
		var s := Shader.new(); s.code = (load(path) as Shader).code.replace("void fragment() {", "uniform float seen = 1.0;\nvoid fragment() {\n\tif (seen < .995 && seen <= fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(.06711056, .00583715))))) discard;"); _thins[path] = s
	return _thins[path]
func show_by(k: float) -> void:
	if absf(k - seen) < .004: return
	seen = k; visible = k > .02
	for m in thin: m.set_shader_parameter("seen", k)

func _glow(c: Color, pw: float) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = _thin("res://shaders/glow.gdshader"); thin.append(m); m.set_shader_parameter("colour", c); m.set_shader_parameter("power", pw); return m

func _mesh(m: Mesh, to: Node3D, g: ShaderMaterial) -> MeshInstance3D:
	var mi := MeshInstance3D.new(); mi.mesh = m; to.add_child(mi)
	for i in m.get_surface_count(): mi.set_surface_override_material(i, g if m.surface_get_material(i).resource_name == "glow" else mat)
	return mi

## the wheel turns with the physics: remember the last two steps, and draw what lies between
var spin_a := 0.0
var spin_b := 0.0
func _physics_process(_dt: float) -> void: spin_a = spin_b; spin_b = p.spin

func _process(dt: float) -> void:
	dt = minf(dt, .05); clock += dt
	var t := p.get_global_transform_interpolated(); var up := t.basis.y
	# folding is a spring: it clacks shut and wobbles open
	var goal := 1.0 if p.wheel else 0.0
	fold_v += ((goal - fold) * 420.0 - fold_v * 27.0) * dt; fold = clampf(fold + fold_v * dt, -.12, 1.12)
	squash_v += (-squash * 260.0 - squash_v * 17.0) * dt; squash = clampf(squash + squash_v * dt, -.34, .3)
	var lv := t.basis.inverse() * p.vel; var acc := (lv - last) / maxf(dt, .001); last = lv
	var sp := p.vel.length(); var run := clampf(sp / p.RUN, 0, 1.4); var f := clampf(fold, 0, 1)
	var want := Vector2(clampf(-acc.x * .006, -.3, .3), clampf(-lv.z * .018 - acc.z * .002, -.35, .42)) if p.grounded else Vector2(0, clampf(-lv.y * .012, -.3, .3) if not p.gliding else clampf(-lv.z * .021, -.2, .42))      # it leans into the sail
	lean = lean.lerp(want, 1.0 - exp(-9.0 * dt))
	_idle(dt, t); if absf(about) > .001: t = Transform3D(t.basis * Basis(Vector3.UP, about), t.origin)
	global_transform = t
	if f > 0.0 and absf(squash) > .003: var g := squash * .7 * f; global_transform = Transform3D(t.basis * Basis.from_scale(Vector3(1.0 - g * .3, 1.0 + g, 1.0 - g * .3)), t.origin + up * p.R * g)      # the tyre gives, and stays on the ground
	var h := lerpf(.30 + squash * .9, 0.0, f); var bob := 0.0
	if p.grounded and not p.wheel: bob = absf(sin(walk * PI)) * .07 * minf(run, 1.0) + sin(clock * 1.7) * .012 * (1.0 - minf(run, 1.0))
	core.position = Vector3(0, h + bob + crouch, 0)
	var roll := p.steer_lean * -.5 * f
	core.basis = Basis(Vector3.BACK, roll + lean.x * (1.0 - f)) * Basis(Vector3.RIGHT, -lean.y * (1.0 - f)) * Basis.from_scale(Vector3(1.0 - squash * .25, 1.0 + squash * .5 * (1.0 - f), 1.0 - squash * .25))
	var turned := lerpf(spin_a, spin_b, Engine.get_physics_interpolation_fraction())
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; var r: Node3D = rims[i][0]
		var size := lerpf(.60, 1.0, fold)
		r.transform = Transform3D(Basis(Vector3.BACK, s * lerpf(-.30, 0.0, fold)) * Basis(Vector3.UP, s * lerpf(.16, 0, fold)), Vector3(s * lerpf(.405, .275, fold), lerpf(.03, 0, f), lerpf(.05, 0, f)))
		rims[i][1].transform = Transform3D(Basis(Vector3.RIGHT, -turned - walk * .4 * (1.0 - f)).scaled(Vector3(s * lerpf(.85, 1.0, f), size, size)), Vector3.ZERO)
	# a kick: the hip goes in, the body leans away from it and turns with the leg
	kick_u = minf(kick_u + dt / .46, 1.0); var ks := _swing(kick_u) * (1.0 - f); var sd := 1.0 if kick_leg else -1.0
	if kick_u < 1.0: core.basis = Basis(Vector3.UP, sd * .55 * ks) * Basis(Vector3.RIGHT, .42 * ks) * Basis(Vector3.BACK, sd * .16 * ks) * core.basis; core.position += Vector3(0, .05, -.10) * ks
	_act(dt, f, sp)
	_eye(dt, f); _legs(dt, f, lv, run); _mast(dt, acc)
	glow_back.set_shader_parameter("power", (.12 + 1.5 * clampf(p.charge / p.charge_max, 0, 1)) * (1.0 if p.charge >= .98 else .45))
	var hh := p.hearts; var full := (.5 + 1.1 * clampf(p.charge / p.charge_max, 0, 1)) * (1.0 if p.charge >= .98 else .6)
	glow_core.set_shader_parameter("power", full if hh.safe <= 0.0 else full * (.65 + .35 * sin(hh.safe * 14.0))); glow_core.set_shader_parameter("bars", float(ceili(3.0 * hh.n / hh.most)))
	glow_rim.set_shader_parameter("power", .2 + f * clampf(sp / 25.0, 0, 1.6) + p.kick_t * 5.0 + (1.0 if p.mag else 0.0))
	RenderingServer.global_shader_parameter_set("g_player", Vector4(t.origin.x, t.origin.y - .5 * up.y, t.origin.z, .75))

## What has just happened shows on it: dizzy after a knock, shaking the lake off, proud of a broken clamp; and in the snow it shivers. Only a look: the
## legs go on obeying at once, and whatever it is doing ends when it folds into the wheel.
const ACTS := {"dizzy": 1.7, "shake": .95, "proud": 1.5}
var due := ""              # to come, as soon as it stands on its legs
var due_t := 0.0
var act := ""
var act_t := 0.0
var soaked := false
var cold := 0.0
var sit := 0.0
var shut := 0.0            # how far the eyes are closed by it
var nod := 0.0             # the head up or down
var _drip := 0
func _act(dt: float, f: float, sp: float) -> void:
	var stands := p.grounded and not p.wheel and f < .1; var calm := 1.0 - smoothstep(1.0, 4.5, sp); var in_water: bool = p.ride == null and Game.world.depth(p.global_position) > .1
	if soaked and stands and not in_water: soaked = false; due = "shake"; due_t = 2.0
	due_t -= dt; if due_t <= 0.0: due = ""
	if due != "" and stands and act == "" and (due != "proud" or calm > .6) and not p.frozen: act = due; act_t = 0.0; due = ""; _drip = 0
	shut = 0.0; nod = 0.0
	if act != "":
		act_t += dt; var u: float = act_t / ACTS[act]; var e := (1.0 - f) * smoothstep(0.0, .12, u) * (1.0 - smoothstep(.55, 1.0, u))
		match act:
			"dizzy": var w := act_t * 7.5; core.basis = Basis(Vector3.BACK, sin(w) * .24 * e) * Basis(Vector3.RIGHT, cos(w) * .17 * e) * core.basis; core.position += Vector3(sin(w) * .05, -.05, 0) * e; shut = .45 * e; mood = minf(mood, -.5 * e)
			"shake":
				var w2 := act_t * 40.0; core.basis = Basis(Vector3.UP, sin(w2) * .30 * e) * Basis(Vector3.BACK, sin(w2 + .9) * .20 * e) * core.basis; shut = .95 * e
				if act_t > .12 + _drip * .22 and _drip < 3: _drip += 1; Fx.burst("splash", core.global_position, Vector3.UP, .30)
			"proud":
				e *= calm; core.basis = Basis(Vector3.RIGHT, .20 * e) * core.basis; core.position.y += .06 * e; nod = .30 * e; joy = maxf(joy, e)
				if act_t > .25 and _drip < 1 or act_t > .55 and _drip < 2: _drip += 1; squash_v += 3.0 * calm
		if u >= 1.0 or f > .5 or not p.grounded and act == "proud": act = ""
	# snow on the wind: small, close shivers, and its breath shows
	var snows: bool = Fx.it != null and Fx.it.snow_want > .2; cold = lerpf(cold, (1.0 if snows and stands else 0.0) * calm, 1.0 - exp(-1.6 * dt))
	if cold > .02:
		var burst_ := maxf(sin(clock * 1.3), 0.0) * cold; core.basis = Basis(Vector3.BACK, sin(clock * 61.0) * .030 * burst_) * core.basis; core.position += Vector3(sin(clock * 53.0) * .008 * burst_, -.045 * cold, 0); shut = maxf(shut, .28 * cold); nod -= .12 * cold
		_breath -= dt; if _breath < 0.0 and cold > .7: _breath = randf_range(2.2, 3.4); Fx.burst("puff", eye.global_position - core.global_basis.z.normalized() * .45, -core.global_basis.z.normalized() + Vector3.UP * .4, .22, Color(1, 1, 1))
	core.position.y -= .29 * sit * (1.0 - f); core.basis = core.basis * Basis(Vector3.RIGHT, .10 * sit)
var _breath := 1.0

## left alone for a while, Burr turns round on its feet, looks up at you, is glad to see you, and goes back to waiting
var about := 0.0
var alone := 0.0
func _idle(dt: float, t: Transform3D) -> void:
	var still := p.grounded and not p.wheel and not p.frozen and not p.mag and p.vel.length() < .3 and p.brake < .1 and look_at_p == Vector3.INF and p.aim == null
	alone = alone + dt if still else 0.0; var c := fmod(maxf(alone - 6.0, 0.0), 44.0); var to := 0.0; joy = 0.0; awe = Vector3.INF
	if alone > 6.0 and c < 5.5 and p.cam:
		var d := t.basis.inverse() * (p.cam.cam.global_position - t.origin); to = atan2(-d.x, -d.z); if c > 1.2 and c < 4.6: joy = .8
		if c > 1.3 and _hop < 1 or c > 1.75 and _hop < 2: _hop += 1; squash_v += 3.2
	else: _hop = 0
	if alone > 6.0 and c > 9.0 and c < 40.0:      # then it looks up at the nearest giant, and sits down to watch it
		var near := 230.0
		for g: Giant in Game.main.giants.values(): var q := g.hull.now.origin; if (p.ride == null or p.ride.giant != g) and q.distance_to(t.origin) < near: near = q.distance_to(t.origin); awe = q
		if awe != Vector3.INF: var e := t.basis.inverse() * (awe - t.origin); to = atan2(-e.x, -e.z)
	sit = lerpf(sit, 1.0 if alone > 6.0 and c > 15.0 and c < 38.0 and cold < .3 else 0.0, 1.0 - exp(-(3.5 if still else 14.0) * dt))
	var was := about; var gap := angle_difference(about, to); about += clampf(gap * (1.0 - exp(-7.0 * dt)), -(5.0 if still else 16.0) * dt, (5.0 if still else 16.0) * dt)
	turning = absf(about - was) / maxf(dt, .001); if turning > .4: walk += dt * 2.0
var _hop := 0
var awe := Vector3.INF     # the giant it is looking at
var turning := 0.0

func _eye(dt: float, f: float) -> void:
	var d := Vector3.FORWARD
	var at := look_at_p
	if at == Vector3.INF and p.aim: at = p.aim.global_position
	if at != Vector3.INF: d = core.global_basis.inverse() * (at - core.global_position)
	elif awe != Vector3.INF: d = core.global_basis.inverse() * (awe - core.global_position)
	elif joy > 0.0 and alone > 6.0 or absf(about) > .3 and alone > 6.0: d = core.global_basis.inverse() * (p.cam.cam.global_position - core.global_position)
	elif p.cam: d = core.global_basis.inverse() * (-p.cam.view.z + p.face * 1.6)
	d = d.normalized(); var a := atan2(-d.x, -d.z); var b := asin(clampf(d.y, -1, 1))
	# the head turns some of the way, the eyes the rest; now and then they dart about
	dart -= dt
	if dart < 0.0: dart = randf_range(.5, 2.6); glance = Vector2(randf_range(-.5, .5), randf_range(-.25, .3)) if p.vel.length() < 1.0 and at == Vector3.INF and randf() < .7 else Vector2.ZERO
	var ya := clampf(a, -.42, .42) * (1.0 - f * .7); var pi := clampf(b + nod, -.40, .50) * (1.0 - f * .6)
	eye.basis = eye.basis.orthonormalized().slerp(Basis(Vector3.UP, ya) * Basis(Vector3.RIGHT, pi) * Basis(Vector3.BACK, tilt), 1.0 - exp(-10.0 * dt)); eye.scale = Vector3(lerpf(1.36, 1.0, f), lerpf(1.06, 1.0, f), lerpf(1.10, 1.0, f))      # on its legs it has room for a big round head
	gaze = gaze.lerp(Vector2(clampf(-(a - ya) * 1.6, -1, 1), clampf((b - pi) * 1.8, -1, 1)) + glance, 1.0 - exp(-18.0 * dt)).limit_length(1.0)
	blink -= dt; if blink < -.12: blink = randf_range(.25, .4) if randf() < .18 else randf_range(1.8, 5.0)
	mood = move_toward(mood, 0.0, dt * .4); var sp := p.vel.length(); var fear := clampf((-p.vel.y - 16.0) / 14.0, 0, 1) if not p.grounded and not p.gliding and not p.mag else 0.0
	var wide := 1.0 + .16 * fear + .10 * clampf(p.charge / p.charge_max - .3, 0, 1)
	var o := 0.0 if blink < 0.0 else clampf(1.0 - f * .34 - clampf(sp / 90.0, 0, .2) * f + fear * .2 - maxf(-mood, 0.0) * .3 - shut, .06, 1.2)
	open = lerpf(open, o, 1.0 - exp(-32.0 * dt)); smile = lerpf(smile, clampf(maxf(mood, joy) * 1.6, 0, 1), 1.0 - exp(-14.0 * dt)); slant = lerpf(slant, f * clampf(.35 + sp / 40.0, 0, 1) * (1.0 - smile) - maxf(-mood, fear) * .9, 1.0 - exp(-10.0 * dt)); tilt = lerpf(tilt, (sin(clock * .55) * .10 if sp < .5 and f < .1 else 0.0) + joy * .16, 1.0 - exp(-4.0 * dt))
	face.set_shader_parameter("gaze", gaze); face.set_shader_parameter("open", Vector2(open, open)); face.set_shader_parameter("glad", smile); face.set_shader_parameter("slant", slant); face.set_shader_parameter("big", wide)
var gaze := Vector2.ZERO
var glance := Vector2.ZERO
var dart := 1.0
var open := 1.0
var smile := 0.0
var slant := 0.0
var tilt := 0.0
var joy := 0.0             # held up from outside or while it waves at you

var kick_leg := 0
var kick_u := 1.0
## how far the kicking leg is out: a short pull back, a snap, a moment held, and home
static func _swing(u: float) -> float:
	if u < .10: return -.45 * sin(u / .10 * PI * .5)
	if u < .26: var k := (u - .10) / .16; return lerpf(-.45, 1.0, 1.0 - (1.0 - k) * (1.0 - k))
	if u < .55: return 1.0
	var h := (u - .55) / .45; return 1.0 - h * h * (3.0 - 2.0 * h)

func _legs(dt: float, f: float, lv: Vector3, run: float) -> void:
	var flat := Vector2(lv.x, lv.z); var v := flat.length()
	var feel := p.grounded and f < .5 and p.is_inside_tree(); var ss := p.get_world_3d().direct_space_state if feel else null; var low := 0.0
	if p.grounded and not p.wheel: walk += dt * (v / (lerpf(1.0, 2.15, clampf(run, 0, 1)) + maxf(run - 1.0, 0.0) * 1.1)) if v > .3 else 0.0
	var out := _swing(kick_u) if kick_u < 1.0 and f < .5 else 0.0
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; var l: Array = legs[i]; var kicks := i == kick_leg and out != 0.0; var hip := core.position + core.basis * Vector3(s * .185, -.05, .02)
		var g := Vector3(s * .17, -.53, .03)
		if p.grounded and v <= .3 and turning > .4: g.y += maxf(sin((walk + (.5 if i else 0.0)) * TAU), 0.0) * .09
		if p.grounded and v > .3:
			var ph := fposmod(walk + (.5 if i else 0.0), 1.0); var dir := Vector3(flat.x, 0, flat.y) / v; var half := minf(v * .062, .46)
			if ph < .5: g += dir * lerpf(half, -half, ph * 2.0); planted[i] = true
			else:
				var k := (ph - .5) * 2.0; g += dir * lerpf(-half, half, k * k * (3.0 - 2.0 * k)); g.y += sin(k * PI) * lerpf(.13, .34, minf(run, 1.0))
				if planted[i]: planted[i] = false
			if ph < .5 and _ph[i] >= .5: footfall.emit(to_global(g))
			_ph[i] = ph
		elif not p.grounded:
			var u := clampf(lv.y * .03, -.3, .3); g = Vector3(s * .16, -.30 - absf(u) * .4 - (.16 if p.gliding else 0.0), (.20 if i else -.12) + u * .4)
		# each foot feels for what is under it: a step, a stone, the side of a slope
		if feel:
			ray.from = to_global(Vector3(g.x, .05, g.z)); ray.to = to_global(Vector3(g.x, -.95, g.z)); ray.exclude = [p.get_rid()]; ray.collision_mask = p.collision_mask; var h := ss.intersect_ray(ray)
			var up_ := 0.0; var n := Vector3.UP
			if not h.is_empty(): up_ = clampf(to_local(h.position).y + .53 + SOLE, -.30, .34); n = (global_basis.inverse() * (h.normal as Vector3)).normalized(); if n.y < .5: n = Vector3.UP
			lay[i] = lerpf(lay[i], up_, 1.0 - exp(-22.0 * dt)); under[i] = (under[i] as Vector3).lerp(n, 1.0 - exp(-16.0 * dt)).normalized()
		else: lay[i] = lerpf(lay[i], 0.0, 1.0 - exp(-10.0 * dt)); under[i] = (under[i] as Vector3).lerp(Vector3.UP, 1.0 - exp(-10.0 * dt)).normalized()
		g.y += lay[i]; var hx := Vector2(g.x - hip.x, g.z - hip.z).length(); low = minf(low, g.y + .06 + sqrt(maxf(.64 - hx * hx, .1)) - (hip.y - crouch)) if feel else low
		if kicks:
			var aim := hip + (Vector3(-s * .10, .10, -.80) if out > 0.0 else Vector3(s * .06, -.36, .52)); g = g.lerp(aim, absf(out) if out > 0.0 else absf(out) * 2.0)
		foot_l[i] = (foot_l[i] as Vector3).lerp(g, 1.0 - exp(-(95.0 if kicks else 34.0 if p.grounded else 12.0) * dt))
		var at: Vector3 = (foot_l[i] as Vector3).lerp(hip + Vector3(-s * .04, -.02, .02), f)
		var scale_ := lerpf(1.0, .25, clampf(f * 1.2, 0, 1)); var a := .40 * scale_; var b := .42 * scale_
		var ank := at + Vector3(0, .06 * scale_, 0); var d := ank - hip; var ln := clampf(d.length(), .05, (a + b) * .995); d = d.normalized() if d.length() > .001 else Vector3.DOWN; ank = hip + d * ln      # never off its leg
		var side := Vector3.RIGHT; var bend := side.cross(d).normalized()     # knees point back, like a bird
		if bend.z < 0.0: bend = -bend
		var ca := clampf((a * a + ln * ln - b * b) / (2.0 * a * ln), -1, 1); var kn := hip + (d * ca + bend * sqrt(1.0 - ca * ca)) * a
		l[0].transform = Transform3D(Basis.looking_at(kn - hip, Vector3.BACK if absf((kn - hip).normalized().y) > .9 else Vector3.UP).scaled(Vector3.ONE * scale_), hip)
		l[1].transform = Transform3D(Basis.looking_at(ank - kn, Vector3.FORWARD if absf((ank - kn).normalized().y) > .9 else Vector3.UP).scaled(Vector3.ONE * scale_), kn)
		l[2].transform = Transform3D(Basis(Quaternion(Vector3.UP, under[i])) * Basis(Vector3.RIGHT, 1.25 * maxf(out, 0.0) if kicks else clampf((at.y - lay[i] + .53) * -1.4, -.8, 0.0)).scaled(Vector3.ONE * scale_), ank - Vector3(0, .035 * scale_, 0))
		for q in l: q.visible = f < .93
	crouch = lerpf(crouch, clampf(low, -.34, 0.0), 1.0 - exp(-18.0 * dt))      # the lower foot must still reach
var _ph := [0.0, 0.0]
const SOLE := .02
var lay := [0.0, 0.0]            # how much higher or lower the ground is under each foot
var under := [Vector3.UP, Vector3.UP]
var crouch := 0.0
var ray := PhysicsRayQueryParameters3D.create(Vector3.ZERO, Vector3.DOWN, 1)

func _mast(dt: float, acc: Vector3) -> void:
	var push := Vector2(clampf(acc.x * .0022, -.5, .5), clampf(acc.z * .0022 + p.vel.length() * .02, -.6, .9))
	mast_v += ((push - mast_a) * 160.0 - mast_v * 7.0) * dt; mast_a += mast_v * dt; mast_a = mast_a.limit_length(1.1)
	mast.basis = Basis(Vector3.RIGHT, mast_a.y) * Basis(Vector3.BACK, mast_a.x)
