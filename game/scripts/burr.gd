class_name Burr
extends Node3D
## How Burr looks and moves its body. Reads the player, never steers it.

var p: Player
var core: Node3D
var eye: Node3D
var lids: Array = []
var rims: Array = []
var legs: Array = []       # [thigh, shin, foot]
var mast: Node3D
var mat: ShaderMaterial
var glow_eye: ShaderMaterial
var glow_back: ShaderMaterial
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
	set_paint(paint)
	glow_eye = _glow(Color(1.0, .72, .34), .9); glow_back = _glow(Color(1.0, .5, .12), .8); glow_rim = _glow(Color(1.0, .5, .12), .5)
	var sc: Node = load("res://assets/models/burr.glb").instantiate(); var ms := {}
	for m in sc.find_children("*", "MeshInstance3D", true, false): ms[String(m.name)] = m.mesh
	sc.queue_free()
	core = _mesh(ms.core, self, glow_back); eye = _mesh(ms.eye, core, glow_eye)
	for i in 2: lids.append(_mesh(ms.lid, eye, glow_eye))
	for i in 2:
		var h := Node3D.new(); core.add_child(h); rims.append([h, _mesh(ms.rim, h, glow_rim)])
		legs.append([_mesh(ms.thigh, self, glow_eye), _mesh(ms.shin, self, glow_eye), _mesh(ms.foot, self, glow_eye)])
	add_child(Jets.new(p, core))
	mast = _mesh(ms.mast, core, glow_back); mast.position = Vector3(.06, .28, .16)
	p.landed.connect(func(v): squash_v -= clampf(v * .55, 0, 9))
	p.hopped.connect(func(_a): squash_v += 4.5)
	p.kicked.connect(func(): squash_v += 2.0; mood = 1.0)

func set_paint(c: Array) -> void:
	paint = c; var a := PackedColorArray(); for k in c: a.append(k)
	mat.set_shader_parameter("paints", a)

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
	global_transform = t
	var h := lerpf(.30 + squash * .9, 0.0, f); var bob := 0.0
	if p.grounded and not p.wheel: bob = absf(sin(walk * PI)) * .07 * minf(run, 1.0) + sin(clock * 1.7) * .012 * (1.0 - minf(run, 1.0))
	core.position = Vector3(0, h + bob, 0)
	var roll := p.steer_lean * -.5 * f
	core.basis = Basis(Vector3.BACK, roll + lean.x * (1.0 - f)) * Basis(Vector3.RIGHT, -lean.y * (1.0 - f)) * Basis.from_scale(Vector3(1.0 - squash * .25, 1.0 + squash * .5 * (1.0 - f), 1.0 - squash * .25))
	var turned := lerpf(spin_a, spin_b, Engine.get_physics_interpolation_fraction())
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; var r: Node3D = rims[i][0]
		var size := lerpf(.60, 1.0, fold)
		r.transform = Transform3D(Basis(Vector3.BACK, s * lerpf(-.30, 0.0, fold)) * Basis(Vector3.UP, s * lerpf(.16, 0, fold)), Vector3(s * lerpf(.33, .275, fold), lerpf(.03, 0, f), lerpf(.05, 0, f)))
		rims[i][1].transform = Transform3D(Basis(Vector3.RIGHT, -turned - walk * .4 * (1.0 - f)).scaled(Vector3(s * lerpf(.85, 1.0, f), size, size)), Vector3.ZERO)
	_eye(dt, f); _legs(dt, f, lv, run); _mast(dt, acc)
	glow_back.set_shader_parameter("power", (.12 + 1.5 * clampf(p.charge / p.charge_max, 0, 1)) * (1.0 if p.charge >= .98 else .45))
	glow_rim.set_shader_parameter("power", .2 + f * clampf(sp / 25.0, 0, 1.6) + p.kick_t * 5.0 + (1.0 if p.mag else 0.0))
	RenderingServer.global_shader_parameter_set("g_player", Vector4(t.origin.x, t.origin.y - .5 * up.y, t.origin.z, .75))

func _eye(dt: float, f: float) -> void:
	var d := Vector3.FORWARD
	var at := look_at_p
	if at == Vector3.INF and p.aim: at = p.aim.global_position
	if at != Vector3.INF: d = core.global_basis.inverse() * (at - core.global_position)
	elif p.cam: d = core.global_basis.inverse() * (-p.cam.view.z + p.face * 1.6)
	d = d.normalized(); var ya := clampf(atan2(-d.x, -d.z), -.75, .75) * (1.0 - f * .7); var pi := clampf(asin(clampf(d.y, -1, 1)), -.5, .6) * (1.0 - f * .6)
	eye.basis = eye.basis.orthonormalized().slerp(Basis(Vector3.UP, ya) * Basis(Vector3.RIGHT, pi), 1.0 - exp(-10.0 * dt))
	blink -= dt; if blink < -.13: blink = randf_range(1.6, 5.5)
	mood = move_toward(mood, 0.0, dt * .5)
	var shut := 1.0 if blink < 0.0 else clampf(.12 + f * .30 + clampf(p.vel.length() / 60.0, 0, .3) - mood * .1, 0, 1)
	_lid = lerpf(_lid, shut, 1.0 - exp(-30.0 * dt))
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		lids[i].transform = Transform3D(Basis(Vector3.RIGHT, s * lerpf(1.55, .04, _lid)) * Basis(Vector3.BACK, 0.0 if i == 0 else PI), Vector3.ZERO)
		var pv := Vector3(0, .03, -.23); lids[i].position = pv - lids[i].basis * pv
var _lid := 0.0

func _legs(dt: float, f: float, lv: Vector3, run: float) -> void:
	var flat := Vector2(lv.x, lv.z); var v := flat.length()
	if p.grounded and not p.wheel: walk += dt * (v / lerpf(1.0, 2.15, clampf(run, 0, 1))) if v > .3 else 0.0
	for i in 2:
		var s := -1.0 if i == 0 else 1.0; var l: Array = legs[i]; var hip := core.position + core.basis * Vector3(s * .185, -.05, .02)
		var g := Vector3(s * .17, -.53, .03)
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
		foot_l[i] = (foot_l[i] as Vector3).lerp(g, 1.0 - exp(-(34.0 if p.grounded else 12.0) * dt))
		var at: Vector3 = (foot_l[i] as Vector3).lerp(hip + Vector3(-s * .04, -.02, .02), f)
		var scale_ := lerpf(1.0, .25, clampf(f * 1.2, 0, 1)); var a := .40 * scale_; var b := .42 * scale_
		var ank := at + Vector3(0, .06 * scale_, 0); var d := ank - hip; var ln := clampf(d.length(), .05, (a + b) * .995); d = d.normalized() if d.length() > .001 else Vector3.DOWN
		var side := Vector3.RIGHT; var bend := side.cross(d).normalized()     # knees point back, like a bird
		if bend.z < 0.0: bend = -bend
		var ca := clampf((a * a + ln * ln - b * b) / (2.0 * a * ln), -1, 1); var kn := hip + (d * ca + bend * sqrt(1.0 - ca * ca)) * a
		l[0].transform = Transform3D(Basis.looking_at(kn - hip, Vector3.BACK if absf((kn - hip).normalized().y) > .9 else Vector3.UP).scaled(Vector3.ONE * scale_), hip)
		l[1].transform = Transform3D(Basis.looking_at(ank - kn, Vector3.FORWARD if absf((ank - kn).normalized().y) > .9 else Vector3.UP).scaled(Vector3.ONE * scale_), kn)
		l[2].transform = Transform3D(Basis(Vector3.RIGHT, clampf((at.y + .53) * -1.4, -.8, 0.0)).scaled(Vector3.ONE * scale_), ank - Vector3(0, .035 * scale_, 0))
		for q in l: q.visible = f < .93
var _ph := [0.0, 0.0]

func _mast(dt: float, acc: Vector3) -> void:
	var push := Vector2(clampf(acc.x * .0022, -.5, .5), clampf(acc.z * .0022 + p.vel.length() * .02, -.6, .9))
	mast_v += ((push - mast_a) * 160.0 - mast_v * 7.0) * dt; mast_a += mast_v * dt; mast_a = mast_a.limit_length(1.1)
	mast.basis = Basis(Vector3.RIGHT, mast_a.y) * Basis(Vector3.BACK, mast_a.x)
