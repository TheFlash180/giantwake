class_name Clamp
extends RefCounted
## One rusted clamp. Each giant has its own way to be freed: kick it, pull its pins with the tether,
## drive its roller round as a wheel, or kick it while its bell tolls. Kicking always works in the end, half a lamp at a time.

const KINDS := {"marrow": "kick", "thresher": "pull", "heron": "drive", "wether": "toll"}
const WIDOW := {"clamp_a": "toll", "clamp_b": "drive", "clamp_c": "pull"}      # the last exam
const LAMP := .55
const WIND := .75              # lamps a second as the roller winds
const SLIP := .22              # and as it slips back
const BEAT := 3.9              # from one toll to the next
const WARN := 1.5
const OPEN := 2.2
const SHUT := 3.75
var lv: Level
var g: Giant
var on: MovingPart
var key := ""
var t: Transform3D
var kind := "kick"
var node: MeshInstance3D
var solid: CollisionShape3D
var bolts := []                # [lamp, its glow, which]
var spent := []               # their glow outlives them by a frame
var hits := 0                  # lamps out: three and it is off
var missed := 0                #  kicks that did not tell
var half := 0.0
var pins := []                 # pull
var w := 0.0                   # drive: how far wound, in lamps
var base := 0.0                #        what a kick has gained does not slip
var cool := 0.0
var roller: Node3D
var screw: Node3D
var gm: ShaderMaterial
var clock := 0.0               # toll
var gape := 0.0
var jaws := []
var bell: Node3D
var light: OmniLight3D

func _init(l: Level, g_: Giant, k: String, key_: String, t_: Transform3D, on_: MovingPart) -> void:
	lv = l; g = g_; key = key_; t = t_; on = on_; kind = WIDOW.get(k, "kick") if l.id == "widow" else KINDS.get(l.id, "kick")
	if key in Game.S.clamps or Game.is_awake(l.id): hits = 3; return
	var n := "clamp" if kind == "kick" else "clamp_" + kind
	node = Props.make(n); node.transform = t; on.add_child(node); solid = Props.solid(n); solid.transform = t; on.add_child(solid)
	var at: Array = {"kick": [.52, 1.78, .70], "pull": [1.02, 1.7, .70], "drive": [.62, 2.2, .44], "toll": [.62, 2.52, .49]}[kind]
	for i in 3:
		for s in [-1.0, 1.0]:
			var m := Props.glow(Color(1.0, .30, .08), LAMP); var b := Props.make("bolt", m); b.position = Vector3((i - 1) * at[0], at[1] + (.08 if kind == "kick" and i == 1 else 0.0), s * at[2]); if s < 0: b.rotation.y = PI
			node.add_child(b); bolts.append([b, m, i])
	match kind:
		"pull":
			for i in 3:
				var m := Props.glow(Color(.4, .85, 1.0), .15); var p := Props.make("pin"); p.position = Vector3((i - 1) * 1.02, 1.97, 0); p.rotation.z = -(i - 1) * .345; node.add_child(p); p.add_child(Props.make("pin_glow", m))
				var r := Node3D.new(); r.position.y = 1.25; r.set_meta("pull", true); p.add_child(r); r.add_to_group("anchor"); pins.append({node = p, ring = r, m = m, i = i, strain = 0.0, rest = p.transform, pw = -1.0})
		"drive":
			gm = Props.glow(Color(1.0, .56, .16), .35); roller = Node3D.new(); roller.position.y = .95; node.add_child(roller); roller.add_child(Props.make("roller")); roller.add_child(Props.make("roller_glow", gm)); screw = Props.make("screw"); screw.position.y = 2.6; node.add_child(screw)
		"toll":
			clock = fposmod(hash(key) * .013, BEAT); gm = Props.glow(Color(1.0, .66, .22), .05)
			for s in [0.0, PI]: var j := Props.make("toll_jaw"); j.rotation.y = s; node.add_child(j); jaws.append(j)
			bell = Node3D.new(); bell.position.y = 2.32; node.add_child(bell); bell.add_child(Props.make("toll_bell")); bell.add_child(Props.make("toll_glow", gm))
			light = OmniLight3D.new(); light.light_color = Color(1.0, .68, .30); light.omni_range = 8.0; light.light_energy = 0.0; light.position = Vector3(0, 1.2, 0); light.distance_fade_enabled = true; light.distance_fade_begin = 90; light.distance_fade_length = 40; node.add_child(light)

func at() -> Transform3D: return on.now * t
## the lesson that belongs to it
func lesson() -> String: return "force" if kind == "pull" and not Game.player.can_tether else kind
func open() -> bool: return kind == "toll" and clock > OPEN - .22 and clock < SHUT + .12

func step(dt: float, p: Player) -> void:
	if hits >= 3: return
	match kind:
		"pull": _pull(dt, p)
		"drive": _drive(dt, p)
		"toll": _toll(dt, p)

# --- kicking -------------------------------------------------------------------------
## a kick near it: true if it took the blow
func kicked(p: Player) -> bool:
	var q := at(); var o := q.origin + q.basis.y * 1.1; var d := p.global_position - o
	if hits >= 3 or d.length() > 3.1: return false
	var hard := p.rushing(); var n := (3 if p.strong and hard else 2) if hard or p.strong else 1; var tells := kind == "kick" or open(); var away := (d - q.basis.y * d.dot(q.basis.y)).normalized()
	if p.grip != self: p.vel = away * 7.5 + (p.up if p.mag else Vector3.UP) * (0.0 if p.mag else 5.0)
	p.kick_t = 0.0; p.charge = maxf(p.charge, .45); cool = .5; var k := 1.0 if tells else .55
	Sound.play("clang", o, 4.0 + 2.5 * k, 1.0 if tells else .72, 14); Fx.burst("sparks", p.global_position - away * .6, away + Vector3.UP * .5, 1.2 * k); _feel(.32 * k, .055 if tells else .03); p.ctl.rumble(.7 * k, k, .2)
	if tells:
		for i in n: _out()
	elif kind == "drive": w = minf(maxf(w, base) + .5, 3.0); base = w; _wound()
	else:
		half += .5
		if half >= 1.0: half = 0.0; _out()
		else: _dim(.35)
	if not tells: missed += 1; lv.main.hinted.erase(lesson()); lv.main.hint(lesson(), 8.0)      # there is a better way
	if hits >= 3 and kind != "drive": lv._snap(self, o)
	return true

func _feel(shake: float, stop: float) -> void: lv.main.cam.shake = maxf(lv.main.cam.shake, shake); lv.main.hold(stop)

## one more lamp goes out
func _out(which := -1) -> void:
	if hits >= 3: return
	if which < 0: which = 0; while which < 2 and not bolts.any(func(b): return b[2] == which): which += 1
	for b in bolts.filter(func(b): return b[2] == which): b[0].queue_free(); spent.append(b[1]); bolts.erase(b)
	for q in pins: if q.i == which and q.ring: _fly(q, Game.player)
	hits += 1

func _dim(k: float) -> void: if bolts.size(): var i: int = bolts[0][2]; for b in bolts: if b[2] == i: b[1].set_shader_parameter("power", LAMP * k)

# --- pull: a taut rope works a pin loose -----------------------------------------------
func _pull(dt: float, p: Player) -> void:
	for q in pins:
		if q.ring == null: continue
		var mine: bool = p.rope == q.ring
		if mine:
			q.strain += p.tug * (1.4 if p.strong else 1.0); p.tug = 0.0; p.strain = q.strain
			if p.strain > .05: p.ctl.rumble(.15 + .4 * q.strain, .5 * q.strain * q.strain, .06)
			if q.strain >= 1.0:
				var o := at(); _out(q.i); Sound.play("clang", o.origin, 1, 1.25, 12); _feel(.3, .05); p.ctl.rumble(.8, 1.0, .25)
				if hits >= 3: lv._snap(self, o.origin + o.basis.y * 1.4)
				return
		else: q.strain = maxf(0.0, q.strain - dt * .9)
		if p.aim == q.ring and not mine: lv.main.prompt("tether", "Hook the ring")
		var s: float = q.strain
		if s > 0.0 or q.node.transform != q.rest:      # it leans to the rope and shivers
			var l := Vector3.ZERO; if mine: l = (node.global_transform.basis.inverse() * (p.global_position - q.ring.global_position)).normalized()
			q.node.transform = Transform3D(Basis(Vector3(l.z, 0, -l.x).normalized() if Vector2(l.x, l.z).length() > .1 else Vector3.RIGHT, s * .16 + sin(lv.clock * 47.0) * .03 * s) * q.rest.basis, q.rest.origin + q.rest.basis.y * s * .3)
		var pw := snappedf((1.7 if mine or p.aim == q.ring else (.55 + .25 * sin(lv.clock * 3.0 + q.i)) if p.can_tether else .08), .05)
		if pw != q.pw or s > 0.0: q.pw = pw; q.m.set_shader_parameter("power", pw); q.m.set_shader_parameter("colour", Color(.4, .85, 1.0).lerp(Color(1.0, .55, .25), s))

## out it comes, past Burr's ears
func _fly(q: Dictionary, p: Player) -> void:
	var r: Node3D = q.ring; r.remove_from_group("anchor"); q.ring = null; var n: Node3D = q.node; var a := n.global_transform; var to := (p.global_position - a.origin); to = to.normalized() if to.length() < 40.0 else Vector3.UP
	if p.rope == r: p.let_go(); if not p.mag: p.vel = -to.slide(Vector3.UP).normalized() * 1.5 + Vector3.UP * 3.0      # it gives, and Burr sits down where it stood
	n.reparent(lv.main); n.global_transform = a; n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var v := on.speed_at(a.origin, 1.0 / 60.0) + to * 6.0 + at().basis.y * 7.0; var tw := lv.main.create_tween(); tw.tween_method(func(s: float): n.global_transform = Transform3D(Basis(at().basis.x.normalized(), s * 9.0) * a.basis, a.origin + v * s + Vector3.DOWN * 11.0 * s * s), 0.0, 2.6, 2.6); tw.tween_callback(n.queue_free)
	Sound.play("clamp_break", a.origin, -5, 1.45, 12); Fx.burst("sparks", a.origin, to + Vector3.UP, 1.3); Fx.burst("puff", a.origin, Vector3.UP, 1.4)

# --- drive: the wheel turns the roller, the roller turns the screw -----------------------
const SEAT := 1.27             # how far from the middle a wheel sits against the roller
## where a wheel sits against it, on the side s, in the space of the part it stands on
func seat(s: float) -> Transform3D: return t * Transform3D(Basis.looking_at(Vector3(0, 0, -s), Vector3.UP), Vector3(0, Player.R, s * SEAT))
var side := 1.0
func turning() -> float: return WIND
func _drive(dt: float, p: Player) -> void:
	cool = maxf(0.0, cool - dt); var mine := p.grip == self; var turn := 0.0
	var l := at().affine_inverse() * p.global_position; var to := -signf(l.z) * at().basis.z; var by := absf(l.x) < 1.5 and absf(l.z) < 2.3 and l.y > -.6 and l.y < 1.7
	if mine:
		var push := p.wish_now().dot(to)
		if not p.wheel or push < -.45 or p.frozen: p.let_go(); mine = false; cool = .45; if p.wheel: p.vel = -to * 4.0
	elif by and p.wheel and cool <= 0.0 and p.rope == null and p.grip == null and not p.frozen and (p.wish_now().dot(to) > .3 or p.vel.dot(to) > 3.0):
		side = signf(l.z); p.take(self); mine = true; Sound.play("mag_on", p.global_position, -2, .8); p.ctl.rumble(.5, .6, .12)
	elif by and not p.wheel: lv.main.prompt("roll", "Fold up and wind the roller")
	if mine:
		var was := w; turn = WIND * (1.35 if p.strong else 1.0); w = minf(3.0, w + turn * dt); p.ctl.rumble(.18 + .1 * w, .12, .06)
		if fposmod(lv.clock, .16) < dt: Fx.burst("sparks", p.global_position + to * .5, at().basis.y - to * .7, .3)
		if int(w) > int(was): Sound.play("clang", p.global_position, -3, .9 + .15 * int(w), 12); _feel(.16, .03); p.ctl.rumble(.6, .7, .15)
	elif w > base: w = maxf(base, w - SLIP * dt); turn = -SLIP
	if turn < 0.0 and fposmod(lv.clock, .22) < dt and l.length() < 25.0: Sound.play("ratchet", at().origin, 1, 1.0, 9)      # the ratchet lets go, tooth by tooth
	if turn != 0.0: roller.rotation.x += -side * turn * dt * 7.0; _wound()
	var pw := snappedf(1.5 if mine else .35 + .2 * sin(lv.clock * 3.0), .05); if get_meta("pw", -1.0) != pw: set_meta("pw", pw); gm.set_shader_parameter("power", pw)

func _wound() -> void:
	screw.position.y = 2.6 + w * .30; screw.rotation.y = w * 5.0; hits = int(w)
	for b in bolts: b[1].set_shader_parameter("power", LAMP * clampf(1.0 + b[2] - w, 0.0, 1.0))
	if hits >= 3: var o := at(); lv._snap(self, o.origin + o.basis.y * 1.1)

# --- toll: the jaws open when the bell rings ----------------------------------------------
func _toll(dt: float, p: Player) -> void:
	var was := clock; clock = fmod(clock + dt, BEAT); var q := at(); var o := q.origin + q.basis.y * 1.2; var d := p.global_position.distance_to(o); var near := d < 45.0
	if was < WARN and clock >= WARN and near: Sound.play("ready", o, 2, .7, 9)
	if was < OPEN and clock >= OPEN and near: Sound.play("gong", o, -3, 1.75, 9); if d < 12.0: p.ctl.rumble(.12, .3, .12)
	if was < SHUT and clock >= SHUT and near: Sound.play("clang", o, -9, .6, 8)
	gape = move_toward(gape, 1.0 if clock > OPEN and clock < SHUT else 0.0, dt * (7.0 if clock > OPEN else 9.0)); var warn := smoothstep(WARN, OPEN, clock) if clock < OPEN else 0.0; var lit := maxf(warn * .45, gape)
	for i in 2: jaws[i].position.x = (.60 * gape + .03 * warn * absf(sin(clock * 40.0))) * (-1.0 if i == 0 else 1.0)
	bell.rotation.z = sin(clock * 11.0) * (.10 * warn + .22 * gape); light.light_energy = lit * 5.0; gm.set_shader_parameter("power", .05 + lit * 2.6)
	for b in bolts: b[1].set_shader_parameter("power", (LAMP if b[2] != bolts[0][2] or half == 0.0 else LAMP * .35) * (1.0 + gape))
	if gape > .5 and d < 4.5: lv.main.prompt("kick", "Now")

## it has come off: nothing may hold on to it
func done() -> void:
	hits = 3; for q in pins: if q.ring: q.ring.remove_from_group("anchor"); if Game.player.rope == q.ring: Game.player.let_go()
	if Game.player and Game.player.grip == self: Game.player.let_go()
	if light: light.visible = false
