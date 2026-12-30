class_name Yard
extends Node3D
## What the oilers left standing: lines of lamp posts with a hook for the tether, springboards that
## want a harder kick (or two), and vents whose warm air lifts a sail. Each later gift opens one way and leads to a lost spark or two.

const LINES := [   # where the hooks hang: a smooth line through these places, one hook every so many metres
	[29.0, [[-34, 592], [-62, 505], [-34, 400], [-62, 300], [-92, 215], [-108, 160]]],                  # over the lake to the island
	[29.0, [[-12, -430], [42, -520], [28, -640], [52, -740], [88, -830], [104, -905]]],                   # up the dry river
	[30.0, [[-210, 675], [-262, 720], [-338, 760], [-396, 850], [-440, 960], [-480, 1060]]],               # down the river that runs out
]
const HOOK := 13.0
const BOARDS := [  # x, z, lands at x, z, seconds in the air, how fast it falls back, pins
	[543, -12, 716, -14, 3.6, 20.0, 1],
	[-4, -676, -66, -930, 5.2, 16.0, 2],
]
const VENTS := [[588, 786, 62.0], [642, 700, 62.0], [702, 634, 66.0]]    # x, z, how high the air carries
const FIRST_SPARK := 30           # the valley's last ten sparks live here
var main: Node
var posts := []                   # {at, hook, m, line}
var boards := []
var vents := []
var fallen := Vector3.ZERO
var fly := {}                     # a throw in the air
var lit := 0.0
var clock := 0.0

func _init(m: Node) -> void: main = m; name = "Yard"

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; process_physics_priority = 6
	for i in LINES.size(): _line(i)
	for q in BOARDS: _board(q)
	for q in VENTS: _vent(q)
	var w := main.WAY as Vector3; var s := main.ground(Game.world.start.x, Game.world.start.y) as Vector3; fallen = main.ground(s.x + w.x * 14.0, s.z + w.z * 14.0)      # one has come down across the way out of the hollow
	var ax := w.cross(Vector3.UP).normalized(); var e0: Vector3 = fallen - ax * 7.5; var e1: Vector3 = fallen + ax * 7.5; e0.y = Game.world.height(e0.x, e0.z) + .1; e1.y = Game.world.height(e1.x, e1.z) + .5; var li := _lie(e0, e1); e0.y = li.x + .3; e1.y = li.y + .5
	var up := (e1 - e0).normalized(); var ft := Transform3D(Basis(w, up, w.cross(up)).orthonormalized(), e0); _add("post", ft, 500.0); _solid("post", ft)
	lit = 99.0 if Game.is_awake("marrow") else 0.0; _lamps(); _tail(); lifts = Lifts.new(main, self); add_child(lifts); all_hooks = rungs + posts.map(func(q): return q.hook)

func _add(n: String, t: Transform3D, far: float, g: ShaderMaterial = null, mat: ShaderMaterial = null) -> MeshInstance3D:
	var m := Props.make(n, g, mat); add_child(m); m.global_transform = t; m.visibility_range_end = far; m.visibility_range_end_margin = 20.0; return m
func _solid(n: String, t: Transform3D) -> void:
	var b := StaticBody3D.new(); b.collision_layer = 1; add_child(b); b.global_transform = t; b.add_child(Props.solid(n))

func _line(li: int) -> void:
	var c := Curve3D.new(); var q: Array = LINES[li][1]
	for i in q.size(): var a: Array = q[maxi(0, i - 1)]; var b: Array = q[mini(q.size() - 1, i + 1)]; var h := Vector3(b[0] - a[0], 0, b[1] - a[1]) * .17; c.add_point(Vector3(q[i][0], 0, q[i][1]), -h, h)
	var n := int(round(c.get_baked_length() / LINES[li][0]))
	for i in n + 1:
		var d := c.get_baked_length() * i / n; var p := c.sample_baked(d); var f := (c.sample_baked(minf(d + 4, c.get_baked_length())) - c.sample_baked(maxf(d - 4, 0))).normalized(); var x := f.cross(Vector3.UP) * (1.0 if i % 2 else -1.0)
		var o := p - x * 3.4; var gy := Game.world.height(o.x, o.z); o.y = maxf(gy - .2, Game.world.water_y + .2); var t := Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP)), o)
		var m := Props.glow(Color(1.0, .76, .42), .04); _add("post", t, 1300.0); _add("post_lamp", t, 0.0, m); _solid("post", t)
		if gy < o.y - .5: _add("post_leg", t, 900.0); _solid("post_leg", t)
		var g := Props.glow(Color(.4, .85, 1.0), .12); var k := _add("hook", t * Transform3D(Basis.IDENTITY, Vector3(3.4, HOOK + .55, 0)), 500.0); k.add_child(Props.make("hook_glow", g)); k.set_meta("glow", g); k.add_to_group("anchor")
		posts.append({at = o, hook = k, m = m, line = li, i = i})

## Awake, Marrow trails a line with three hooks from its stern: whoever runs up behind goes up it in a few swings
const TAIL := [-22.0, -3.0, 17.0]
const TAIL_Z := 46.0
var tail: Node3D
var rungs := []
var all_hooks := []
var lifts: Lifts
func _tail() -> void:
	var g: Giant = main.giants.get("marrow"); if g == null: return
	tail = Node3D.new(); g.hull.add_child(tail); var mat := Props.hull_mat()
	for q in [[Vector3(-3.4, 12.4, 36), Vector3(0, 19.4, TAIL_Z + .4), .24], [Vector3(3.4, 12.4, 36), Vector3(0, 19.4, TAIL_Z + .4), .24], [Vector3(0, 19.4, TAIL_Z), Vector3(0, TAIL[0] - 3.0, TAIL_Z), .07]]:
		var c := CylinderMesh.new(); c.radial_segments = 8; c.rings = 0; c.top_radius = q[2]; c.bottom_radius = q[2]; c.height = q[0].distance_to(q[1]); c.material = mat; var n := MeshInstance3D.new(); n.mesh = c; tail.add_child(n); var up: Vector3 = (q[1] - q[0]).normalized(); n.transform = Transform3D(Basis(Quaternion(Vector3.UP, up)) if absf(up.y) < .999 else Basis.IDENTITY, (q[0] + q[1]) * .5)
	for y in TAIL: var gl := Props.glow(Color(.4, .85, 1.0), .12); var h := Props.make("hook", null, mat); h.position = Vector3(0, y, TAIL_Z); h.scale = Vector3.ONE * 2.6; tail.add_child(h); h.add_child(Props.make("hook_glow", gl)); h.set_meta("glow", gl); rungs.append(h)
	var bead := SphereMesh.new(); bead.radius = .26; bead.height = .52; bead.radial_segments = 10; bead.rings = 5; bead.material = Props.glow(Color(.4, .85, 1.0), 2.2); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = bead; mm.instance_count = 15
	for i in 15: mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(0, lerpf(TAIL[0] - 3.0, 18.6, i / 14.0), TAIL_Z)))      # small blue lamps, so the line is seen against the hull and in rain
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; tail.add_child(mi)
	_tail_out()
func _tail_out() -> void:
	if tail == null: return
	tail.visible = Game.is_awake("marrow"); for h in rungs: if tail.visible: h.add_to_group("anchor")

func _board(q: Array) -> void:
	var a: Vector3 = main.ground(q[0], q[1]); var b: Vector3 = main.ground(q[2], q[3], 1.2); var f := (b - a).slide(Vector3.UP).normalized(); var t := Transform3D(Basis.looking_at(f, Vector3.UP), a); var pins := []
	_add("board", t, 700.0); _solid("board", t); var plate := _add("board_plate", t * Transform3D(Basis.IDENTITY, Vector3(0, 1.3, 3.0)), 700.0); _solid("board_plate", plate.global_transform); plate.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	for i in q[6]:
		var o: Vector3 = a - f * (7.0 * (q[6] - i) + 1.0); o.y = Game.world.height(o.x, o.z); var pt := Transform3D(t.basis, o); var g := Props.glow(Color(1.0, .62, .2) if q[6] == 1 else Color(1.0, .8, .4), .5); var n := _add("latch", pt, 500.0); n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON; n.add_child(Props.make("latch_lamp", g)); pins.append({at = o + Vector3.UP, node = n, y = o.y, g = g, t = 0.0})
	boards.append({at = a, to = b, f = f, t = t, plate = plate, base = plate.transform, pins = pins, T = q[4], g = q[5], up = 0.0, busy = 0.0, said = false})

func _vent(q: Array) -> void:
	var a: Vector3 = main.ground(q[0], q[1], .05); var t := Transform3D(Basis.IDENTITY, a); _add("vent", t, 700.0); _solid("vent", t); vents.append({at = a, high = q[2], said = false})
	var p := Fx.it._burst(70, q[2] / 13.0, Fx.it.puff, Color(.95, .92, .84, .15), Vector2(1.2, 3.4), Vector2(12.0, 14.5), 2.5, Vector3.ZERO, 0.0, false); p.one_shot = false; p.explosiveness = 0.0; p.preprocess = 5.0; p.visibility_aabb = AABB(Vector3(-14, -2, -14), Vector3(28, q[2] + 20.0, 28)); p.visibility_range_end = 600.0; add_child(p); p.global_position = a + Vector3.UP * .5; p.emitting = true

var swung := false
func try_line(o: Vector3) -> bool: return not swung and Game.is_awake("marrow") and posts.size() > 0 and posts[0].at.distance_to(o) < 420.0 and not "valley/%d" % FIRST_SPARK in Game.S.sparks
## what the map shows once it can be used: [place, kind]
func known() -> Array:
	var out := []; var p: Player = Game.player
	if p.can_tether: for q in posts: out.append([q.at, 0])
	for b in boards: if b.has("on"): continue      # it walks: no place on the map
	else: if p.strong and b.pins.size() == 1 or p.charge_max > 1.0: out.append([b.at, 1])
	if p.can_glide: for v in vents: out.append([v.at, 1])
	return out

func _arc(b: Dictionary, s: float) -> Vector3:
	var a: Vector3 = b.at + Vector3.UP * 2.2; return a.lerp(b.to, s / b.T) + Vector3.UP * .5 * b.g * s * (b.T - s)

## where ten of the valley's sparks hang
func spark_spots() -> Dictionary:
	var out := []
	for q in [[0, 4], [0, 9], [0, -1], [1, 5], [2, 5]]: var l := posts.filter(func(p): return p.line == q[0]); var h: Vector3 = l[q[1]].hook.global_position; out.append(h + (l[q[1] - 1].hook.global_position - h).normalized() * 1.6 + Vector3.DOWN * .9)   # just before the hook, where the rope takes you
	out.append(_arc(boards[0], boards[0].T * .55)); out.append(main.ground(728, 20, 1.1)); out.append(_arc(boards[1], boards[1].T * .55))
	out.append(vents[1].at + Vector3.UP * (vents[1].high - 6.0)); out.append(vents[2].at + Vector3.UP * (vents[2].high - 6.0))
	var d := {}; for i in out.size(): d[FIRST_SPARK + i] = out[i]
	return d

func _lamps() -> void: for i in posts.size(): posts[i].m.set_shader_parameter("power", 1.5 if lit * 6.0 > posts[i].i else .04)

func _physics_process(dt: float) -> void:
	clock += dt; var p: Player = Game.player
	if p == null or main.phase != "play": return
	if lit < 20.0 and Game.is_awake("marrow") and not main.busy(): lit += dt; _lamps()       # one lamp after another, away over the water
	var o := p.global_position; p.wind_lift = 0.0
	if tail:
		if not tail.visible and Game.is_awake("marrow") and not main.busy(): _tail_out()
		if tail.visible and p.can_tether and p.ride == null and p.grounded and p.rope == null and rungs[0].global_position.distance_to(o) < 60.0: main.hint("tail", 6.0)
	for h: Node3D in all_hooks:
		swung = swung or p.rope == h; var pw := 1.6 if p.aim == h or p.rope == h else (.05 if not p.can_tether else 1.2 if h in rungs else .4)
		if h.get_meta("pw", -1.0) != pw: h.set_meta("pw", pw); h.get_meta("glow").set_shader_parameter("power", pw)
	for v in vents:
		var d: Vector3 = o - v.at; var r := Vector2(d.x, d.z).length()
		if r < 7.5 and d.y > -1.0 and d.y < v.high + 8.0:
			p.wind_lift = 15.0 * (1.0 - smoothstep(v.high - 12.0, v.high + 2.0, d.y)) * (1.0 - smoothstep(5.0, 7.5, r)) + 2.0
			if p.can_glide: main.hint("vent", 6.0)
			elif not v.said and p.grounded: v.said = true; main.hud.note("Warm air", "It would lift a sail")
	lifts.step(dt, p)
	for b in boards: if not b.has("on") or lifts.on[b.on].live: _boarding(b, p, dt)
	if fly.size(): _flying(p, dt)

func _boarding(b: Dictionary, p: Player, dt: float) -> void:
	b.busy = maxf(0.0, b.busy - dt); b.up = move_toward(b.up, 1.0 if b.busy > 2.2 else 0.0, dt * (9.0 if b.busy > 2.2 else .7)); b.plate.transform = b.base * Transform3D(Basis(Vector3.RIGHT, b.up * 1.15), Vector3.ZERO)
	var down := 0
	for q in b.pins: q.t = maxf(0.0, q.t - dt); down += int(q.t > 0.0); q.node.position.y = move_toward(q.node.position.y, q.y - (.75 if q.t > 0.0 or b.busy > 0.0 else 0.0), dt * 9.0)
	_show_pin(b, p)
	if fly.size() or b.busy > 0.0 or p.kick_t <= 0.0 or p.frozen or main.busy(): return
	for i in b.pins.size():
		var q: Dictionary = b.pins[i]
		if q.t > 0.0 or p.global_position.distance_to(q.at) > 2.3: continue
		Sound.play("clang", q.at, 0, 1.15 if b.pins.size() > 1 else .9, 14); Fx.burst("sparks", q.at, Vector3.UP); p.ctl.rumble(.6, .8, .15); main.cam.shake = maxf(main.cam.shake, .25)
		if b.pins.size() == 1 and not p.strong: _bounce(p, q.at); main.hud.note("The pin holds", "It needs a harder kick"); return
		q.t = 1.15; down += 1
		if down == b.pins.size(): _throw(b, p); return
		if p.charge_max < 2.0 and not b.said: b.said = true; main.hud.note("Two pins", "One spring is not quick enough for both")
		elif p.charge_max >= 2.0: main.hint("pins", 5.0)

## the board says what it wants whenever Burr stands by it, not only the first time; and its pin beats like a heart to be found
func _show_pin(b: Dictionary, p: Player) -> void:
	var near := 1e9; var pin: Dictionary = b.pins[0]; var o := p.global_position
	for q in b.pins: var d := o.distance_to(q.at); if d < near and q.t <= 0.0: near = d; pin = q
	near = minf(near, o.distance_to(b.plate.global_position)); var close: bool = near < 9.0 and b.busy <= 0.0 and not fly.size() and not p.frozen
	for q in b.pins:
		var pw := .5 + (.9 + .9 * sin(clock * 5.0) if near < 26.0 and q.t <= 0.0 else 0.0); if absf(q.get("pw", .5) - pw) > .01: q.pw = pw; q.g.set_shader_parameter("power", pw)
	if not close or main.busy(): return
	if b.pins.size() == 1 and not p.strong: main.prompt("kick", "The pin holds this spring. It needs a harder kick than yours, so far")
	elif b.pins.size() == 2 and p.charge_max < 2.0: main.prompt("kick", "Two pins hold this spring. One kick is not quick enough, so far")
	elif b.pins.size() == 2: main.prompt("kick", "Kick both glowing pins, one straight after the other: the board throws you")
	elif o.distance_to(pin.at) < 2.6: main.prompt("kick", "Kick the pin: the board throws you")
	else: main.prompt("kick", "Kick the glowing pin at the end of the board: it throws you")

func _bounce(p: Player, at: Vector3) -> void: var away := (p.global_position - at).slide(Vector3.UP).normalized(); p.vel = away * 7.0 + Vector3.UP * 5.0; p.kick_t = 0.0

func _throw(b: Dictionary, p: Player) -> void:
	main.runs.stop(false); fly = {b = b, t = -.75, from = p.global_position}; p.let_go(); p.gliding = false; p.mag = false; p.ride = null; p.vel = Vector3.ZERO; p.frozen = true; p.grounded = false; p.face = b.f; Sound.play("unfold", b.at)
	main.cam.glance = b.to; main.cam.glance_t = b.T + .6

func _flying(p: Player, dt: float) -> void:
	var b: Dictionary = fly.b; fly.t += dt; var t: float = fly.t; var seat := _arc(b, 0.0)
	if t < 0.0: p.global_position = (fly.from as Vector3).lerp(seat, smoothstep(-.75, -.25, t)) + Vector3.UP * sin(PI * smoothstep(-.75, -.25, t)) * 1.2; p.face = b.f; p._basis(); return
	if t - dt < 0.0: b.busy = 3.0; Sound.play("clamp_break", b.at, 0, 1.2, 26); Fx.burst("dust", b.at, Vector3.UP, 2.0); main.cam.shake = .5; p.ctl.rumble(1.0, 1.0, .35); main.burr.mood = 1.0
	var was := p.global_position; p.global_position = _arc(b, minf(t, b.T)); p.vel = (p.global_position - was) / dt; p.face = b.f; p.air_t = t; p.spin += dt * 9.0; p._basis()
	if t >= b.T - .12:
		fly = {}; p.frozen = false; p.vel = p.vel.limit_length(30.0)
		if b.has("on"): p.ride = lifts.on[b.on].g.hull; p.vel = Vector3.DOWN * 5.0      # set down on a deck that walks
		p.hops = p.air_hops; p.charge = p.charge_max

## how a long thing lies on uneven ground: on the two highest places, one on each side of its middle. The heights of its two ends
func _lie(a: Vector3, b: Vector3) -> Vector2:
	var h := []; for i in 17: var q := a.lerp(b, i / 16.0); h.append(Game.world.height(q.x, q.z))
	var best := Vector2(1e9, 1e9)
	for i in range(0, 9): for j in range(8, 17):
		if i == j: continue
		var k: float = (h[j] - h[i]) / (j - i); var o := Vector2(h[i] - k * i, h[i] + k * (16 - i)); if o.x + o.y >= best.x + best.y: continue
		var over := true; for n in 17: if h[n] > o.x + k * n + .02: over = false; break
		if over: best = o
	return best
