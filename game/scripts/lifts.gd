class_name Lifts
extends Node3D
## A quick way back up each giant that is awake, in its own manner. (Marrow's line of hooks is in yard.gd.)
## Thresher tows a spring on a sled. Warm air rises beside Heron. A bell rope hangs from Wether. Widow lets down a lift with lamps.
## Everything hangs from the giant as it walks and keeps its lower end on the ground; none of it exists while that giant sleeps.

const SLED := Vector3(7.5, 0, 39)       # on the last body: where the sled runs
const SLED_TO := Vector3(7.2, 3.4, 8.5)     # and where it throws to
const AIR := Vector3(20.5, 4.0, -12.0)     # the top of Heron's warm air, beside the right shoulder
const AIR_R := 7.0
const ROPE := Vector3(-24.0, 10.4, 4.0)  # the pulley of Wether's rope
const ROPE_IN := Vector3(-18.9, 5.6, 4.0)  # where the hook lets go, over the ledge
const LIFT := Vector3(-10.0, 26.35, 33.3)  # Widow's lift at the top, against the ledge behind the heart
const FAR := 650.0
var main: Node
var yard: Yard
var on := {}                 # giant -> its things
var quick := 0.0             # a climb with help is not timed
var clock := 0.0

var draught := 0.0                         # how near Burr is to Heron's warm air: weather.gd lets it be heard
func _init(m: Node, y: Yard) -> void: main = m; yard = y; name = "Lifts"
func _ready() -> void: physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
## once the giants stand
func build() -> void:
	for id in ["thresher", "heron", "wether", "widow"]:
		if not main.levels.has(id): continue
		var g: Giant = main.levels[id].bodies[-1]; var root := Node3D.new(); g.hull.add_child(root); var d := {g = g, root = root, live = false}; on[id] = d; call("_" + id, d); _show(d, false)

# --- pieces ----------------------------------------------------------------------------
func _rod(to: Node, r: float, mat: Material = null) -> MeshInstance3D:
	var c := CylinderMesh.new(); c.radial_segments = 8; c.rings = 0; c.top_radius = r; c.bottom_radius = r; c.height = 1.0; c.material = mat if mat else Props.hull_mat(); var n := MeshInstance3D.new(); n.mesh = c; n.visibility_range_end = FAR; to.add_child(n); return n
func _span(n: Node3D, a: Vector3, b: Vector3, world := false) -> void:
	var d := b - a; var l := maxf(d.length(), .01); var u := d / l; var x := u.cross(Vector3.RIGHT if absf(u.x) < .9 else Vector3.BACK).normalized(); var t := Transform3D(Basis(x, u * l, x.cross(u)), (a + b) * .5)
	if world: n.global_transform = t
	else: n.transform = t
func _box(to: Node, size: Vector3, at: Vector3) -> MeshInstance3D: var b := BoxMesh.new(); b.size = size; b.material = Props.hull_mat(); var n := MeshInstance3D.new(); n.mesh = b; n.position = at; n.visibility_range_end = FAR; to.add_child(n); return n
## small lamps in a row, so the way is seen from the ground, in rain and at night
func _beads(d: Dictionary, n: int, c: Color, r := .24) -> void:
	var s := SphereMesh.new(); s.radius = r; s.height = r * 2.0; s.radial_segments = 8; s.rings = 4; s.material = Props.glow(c, 2.2); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = s; mm.instance_count = n
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.top_level = true; mi.visibility_range_end = FAR; mi.custom_aabb = AABB(Vector3(-10, -5, -10), Vector3(20, 120, 20)); mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; (d.root as Node3D).add_child(mi); d.beads = mi
func _solid(d: Dictionary) -> MovingPart: var b := MovingPart.new(); b.giant = d.g; add_child(b); d.solid = b; return b
func _low(at: Vector3) -> float: return maxf(Game.world.height(at.x, at.z), Game.world.water_y)

func _show(d: Dictionary, yes: bool) -> void:
	d.live = yes; d.root.visible = yes
	if d.has("solid"): var b: MovingPart = d.solid; b.visible = yes; b.collision_layer = 3 if yes else 0; b.fresh = true
	if d.has("air"): d.air.emitting = yes
	if d.has("hook"):
		if yes: d.hook.add_to_group("anchor")
		else: d.hook.remove_from_group("anchor")

# --- each giant's own --------------------------------------------------------------------
func _thresher(d: Dictionary) -> void:
	var b := _solid(d); b.add_child(Props.make("board")); b.add_child(Props.solid("board")); var plate := Props.make("board_plate"); plate.position = Vector3(0, 1.3, 3.0); b.add_child(plate); var ps := Props.solid("board_plate"); ps.position = plate.position; b.add_child(ps)
	for x in [-2.3, 2.3]: _box(b, Vector3(.4, .36, 12.5), Vector3(x, .02, 1.6)); _box(b, Vector3(.4, .8, .5), Vector3(x, .3, -4.6))
	_box(b, Vector3(5.0, .3, .6), Vector3(0, .1, 6.0)); var gl := Props.glow(Color(1.0, .62, .2), .9); var pin := Props.make("latch"); pin.position = Vector3(0, .15, 6.0); b.add_child(pin); pin.add_child(Props.make("latch_lamp", gl))
	for x in [-1.9, 1.9]: var gp := _rod(b, .07); _span(gp, Vector3(x, 1.0, 3.6), Vector3(x, 4.6, 4.0)); var s := SphereMesh.new(); s.radius = .3; s.height = .6; s.material = gl; var n := MeshInstance3D.new(); n.mesh = s; n.position = Vector3(x, 4.7, 4.0); n.visibility_range_end = FAR; b.add_child(n)
	d.chains = [_rod(d.root, .08), _rod(d.root, .08)]
	d.board = {at = Vector3.ZERO, to = Vector3.ZERO, f = Vector3.FORWARD, plate = plate, base = plate.transform, pins = [{at = Vector3.ZERO, node = pin, y = .15, g = gl, t = 0.0}], T = 2.6, g = 17.0, up = 0.0, busy = 0.0, said = false, on = "thresher"}
	yard.boards.append(d.board)

func _heron(d: Dictionary) -> void:
	var p := Fx.it._burst(150, 6.4, Fx.it.puff, Color(.95, .92, .84, .34), Vector2(1.4, 3.6), Vector2(12.0, 14.0), 2.0, Vector3.ZERO, 0.0, false); p.one_shot = false; p.explosiveness = 0.0; p.preprocess = 6.0; p.local_coords = true; p.top_level = true
	var m: ParticleProcessMaterial = p.process_material; m.emission_sphere_radius = 3.5; p.visibility_aabb = AABB(Vector3(-12, -4, -12), Vector3(24, 110, 24)); p.visibility_range_end = FAR; d.root.add_child(p); d.air = p; _beads(d, 84, Color(.72, 1.0, .86), .34)

func _wether(d: Dictionary) -> void:
	for z in [-.5, .5]: _span(_rod(d.root, .22), Vector3(-12.5, 11.2, ROPE.z + z), ROPE + Vector3(-1.0, .8, z))
	_span(_rod(d.root, .16), Vector3(-14.0, 5.0, ROPE.z), Vector3(-20.0, 11.1, ROPE.z)); var gl := Props.glow(Color(.4, .85, 1.0), 1.2); var gold := Props.hull_mat([Color("c79a3e"), Color("b5542a"), Color("a9782c"), Color("c8a04a"), Color("9a7a3a"), Color("e0b64a"), Color("6a4a2a"), Color("e8dcc0")])
	var h := Props.make("hook", null, gold); h.scale = Vector3.ONE * 2.2; h.add_child(Props.make("hook_glow", gl)); d.root.add_child(h); h.set_meta("glow", gl); h.set_meta("ride", true); d.hook = h; d.up = 0.0; d.rope = _rod(d.root, .09); yard.rungs.append(h); yard.all_hooks.append(h)
	var bell := Props.make("toll_bell", null, gold); bell.scale = Vector3.ONE * 2.6; bell.position = Vector3(ROPE.x + 2.6, ROPE.y + .7, ROPE.z); d.root.add_child(bell); d.bell = bell; d.ring = 0.0; _beads(d, 16, Color(1.0, .74, .34))

func _widow(d: Dictionary) -> void:
	var b := _solid(d); var c := CollisionShape3D.new(); var s := BoxShape3D.new(); s.size = Vector3(4.4, .4, 4.4); c.shape = s; c.position.y = -.2; b.add_child(c); _box(b, Vector3(4.4, .24, 4.4), Vector3(0, -.12, 0)); _box(b, Vector3(3.4, .5, 3.4), Vector3(0, -.45, 0))
	var gl := Props.glow(Color(.62, .86, 1.0), 2.0)
	for q in [[-2, -2], [2, -2], [-2, 2], [2, 2]]: _span(_rod(b, .09), Vector3(q[0], 0, q[1]), Vector3(q[0], 2.5, q[1])); var o := SphereMesh.new(); o.radius = .3; o.height = .7; o.material = gl; var n := MeshInstance3D.new(); n.mesh = o; n.position = Vector3(q[0], 2.7, q[1]); n.visibility_range_end = FAR; b.add_child(n)
	for z in [-1.6, 1.6]: _span(_rod(d.root, .2), Vector3(LIFT.x + 3.4 * signf(z), LIFT.y - .2, 29.5), LIFT + Vector3(2.2 * signf(z), 6.0, 0))
	_span(_rod(d.root, .2), LIFT + Vector3(-2.2, 6.0, 0), LIFT + Vector3(2.2, 6.0, 0)); d.cables = [_rod(d.root, .05), _rod(d.root, .05)]; d.k = 0.0; d.v = 0.0; d.rest = 0.0; d.go = false; _beads(d, 30, Color(.62, .86, 1.0))

# --- every step ----------------------------------------------------------------------------
func step(dt: float, p: Player) -> void:
	clock += dt; quick = maxf(0.0, quick - dt); p.airy = null; draught = move_toward(draught, 0.0, dt)
	if yard.rungs.has(p.rope) or yard.fly.has("b") and yard.fly.b.has("on"): quick = .5
	for id in on:
		var d: Dictionary = on[id]; var yes: bool = Game.is_awake(id) and not main.finale.on and not main.levels[id].waking and (d.g.global_position + d.g.pos).distance_to(p.global_position) < FAR
		if yes != d.live: _show(d, yes)
		if yes: call("_go_" + id, d, dt, p)
	if quick > 0.0: main.runs.drop_climb()

func _say(k: String, at: Vector3, p: Player, near := 45.0) -> void: if p.ride == null and p.grounded and not main.busy() and at.distance_to(p.global_position) < near: main.hint(k, 7.0)

func _go_thresher(d: Dictionary, _dt: float, p: Player) -> void:
	var t: Transform3D = d.g.hull.now; var o := t * SLED; var f := (-t.basis.z).slide(Vector3.UP).normalized(); var a := o + f * 4.5; var c := o - f * 6.5; a.y = _low(a); c.y = _low(c); f = (a - c).normalized(); var x := f.cross(Vector3.UP).normalized()
	o.y = maxf(_low(o), (a.y * 6.5 + c.y * 4.5) / 11.0) + .22; var st := Transform3D(Basis(x, x.cross(f), -f), o); (d.solid as MovingPart).move_to(st)
	for i in 2: _span(d.chains[i], t * Vector3(3.4 * i, 2.4, 16.0), st * Vector3(-2.3 + 4.6 * i, .5, -4.6), true)
	var b: Dictionary = d.board; b.at = o; b.to = t * SLED_TO; b.f = (b.to - o).slide(Vector3.UP).normalized(); b.pins[0].at = st * Vector3(0, 1.2, 6.0); _say("sled", o, p)

func _go_heron(d: Dictionary, _dt: float, p: Player) -> void:
	var top: Vector3 = d.g.hull.now * AIR; var y := _low(top); var foot := Vector3(top.x, y, top.z); d.air.global_transform = Transform3D(Basis.IDENTITY, foot + Vector3.UP)
	var away := Vector2(p.global_position.x - top.x, p.global_position.z - top.z).length(); draught = maxf(draught, smoothstep(38.0, 6.0, away) * smoothstep(top.y + 25.0, top.y, p.global_position.y))
	var mm: MultiMesh = d.beads.multimesh; var n := mm.instance_count; d.beads.global_transform = Transform3D(Basis.IDENTITY, foot)
	# two threads winding up
	for i in n: var k := fposmod(i / float(n) + clock * .06, 1.0); var a := k * TAU * 3.0 + clock * .5 + PI * (i % 2); mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * sin(k * PI) ** .4), Vector3(cos(a) * 5.0, k * (top.y - y), sin(a) * 5.0)))
	var q := p.global_position - top; var r := Vector2(q.x, q.z).length(); _say("draught", foot, p, 40.0)
	if r > AIR_R + 1.5 or q.y > 8.0 or p.rope or main.busy(): return
	p.wind_lift = maxf(p.wind_lift, 15.0 * (1.0 - smoothstep(-5.0, 5.0, q.y)) * (1.0 - smoothstep(AIR_R - 1.0, AIR_R + 1.5, r)) + 1.8)
	if not p.gliding: return
	# the air walks with Heron, and so does whoever hangs in it
	p.airy = d.g.hull; quick = 1.5
	if p.ride != d.g.hull: p._swap(d.g.hull, get_physics_process_delta_time())

func _go_wether(d: Dictionary, dt: float, p: Player) -> void:
	var g: Giant = d.g; var t := g.hull.now; var top := t * ROPE; var h: Node3D = d.hook; var low := Vector3(top.x, _low(top) + 4.4, top.z); var from := t * Vector3(ROPE.x, ROPE_IN.y, ROPE.z); var to := t * ROPE_IN; var long := maxf(from.y - low.y, 1.0); var at := Vector3.ZERO; var was: float = d.up
	if p.rope == h:
		d.hang = d.get("hang", 0.0) + dt
		if d.hang > .3: d.up += dt * minf(12.0, 3.0 + (d.hang - .3) * 14.0) * (1.0 if d.up < long - 4.0 else .55)
		if was == 0.0 and d.up > 0.0: d.ring = 1.0; Sound.play("gong", d.bell.global_position, 2, 1.0, 40); p.ctl.rumble(.3, .5, .25)
		elif int(d.up / 11.0) > int(was / 11.0): d.ring = 1.0; Sound.play("gong", d.bell.global_position, -2, 1.12 + .12 * int(d.up / 11.0), 30)
	else: d.hang = 0.0; d.up = maxf(0.0, minf(d.up, long) - dt * 16.0)
	var over: float = d.up - long; at = low.lerp(from, clampf(d.up / long, 0.0, 1.0)) if over < 0.0 else from.lerp(to, smoothstep(0.0, 1.0, clampf(over / from.distance_to(to), 0.0, 1.0))); h.global_position = at
	if p.rope == h:      # it hangs still under the hook, and is set down on the ledge
		var side := (at - p.global_position).slide(Vector3.UP); p.vel = p.vel.lerp(Vector3(side.x * 5.0, p.vel.y, side.z * 5.0), 1.0 - exp(-7.0 * dt))
		if over >= from.distance_to(to): p.let_go(); p.vel = Vector3.ZERO; p.air_t = 0.0; p.hops = p.air_hops; Sound.play("tether_off", at)
	d.ring = maxf(0.0, d.ring - dt * .45); d.bell.rotation.z = sin(clock * 6.5) * .55 * d.ring; var pul := top if over < 0.0 else t * Vector3(lerpf(ROPE.x, ROPE_IN.x, clampf(over / 5.1, 0, 1)), ROPE.y, ROPE.z); _span(d.rope, pul, at + Vector3.UP * 1.0, true); _row(d, at + Vector3.UP * 1.6, pul); _say("bellrope", low, p)

func _go_widow(d: Dictionary, dt: float, p: Player) -> void:
	var g: Giant = d.g; var t := g.hull.now; var top := t * LIFT; var b: MovingPart = d.solid; var y := -1e9
	for q in [[-2.2, -2.2], [2.2, -2.2], [-2.2, 2.2], [2.2, 2.2], [0, 0]]: var c := t * (LIFT + Vector3(q[0], 0, q[1])); y = maxf(y, _low(c))
	var low := Vector3(top.x, y + .3, top.z); var long := maxf(top.y - low.y, 1.0); var aboard: bool = p.ride == b; var was: float = d.k
	# up as soon as somebody stands on it, down again when they have gone
	d.rest = (d.rest + dt if d.rest >= 0.0 else dt) if aboard else (d.rest - dt if d.rest <= 0.0 else -dt)
	if d.rest > .45: d.go = true
	elif d.rest < -2.0: d.go = false
	d.v = move_toward(d.v, (15.0 if d.go else -20.0), dt * 9.0); if d.go: d.v = minf(d.v, sqrt(maxf(0.0, long - d.k) * 14.0) + .25)
	else: d.v = maxf(d.v, -sqrt(maxf(0.0, d.k) * 14.0) - .25)
	d.k = clampf(d.k + d.v * dt, 0.0, long); if d.k == 0.0 or d.k == long: d.v = 0.0
	var under := p.global_position - b.now.origin; b.collision_layer = 0 if not d.go and d.k > .02 and under.y < .3 and Vector2(under.x, under.z).length() < 4.5 else 3      # coming down it can press nobody into the ground
	if was == 0.0 and d.k > 0.0: Sound.play("unfold", b.now.origin, 0, .7, 14); Sound.play("gong", b.now.origin, -8, 1.9, 14)
	if was < long and d.k == long and d.go: Sound.play("clang", b.now.origin, -8, .8, 12)
	if aboard or d.go and d.k > .1 and p.ride == g.hull and p.global_position.distance_to(b.now.origin) < 6.0: quick = .5
	if aboard: Sound.loop("tether_reel", .5 if absf(d.v) > .5 else 0.0, .6, b)
	var e := smoothstep(.0, 1.0, d.k / long); var yaw := Basis(Vector3.UP, g.yaw); b.move_to(Transform3D(yaw.slerp(t.basis.orthonormalized(), e), low.lerp(top, d.k / long)))
	for i in 2: _span(d.cables[i], t * (LIFT + Vector3(-2.2 + 4.4 * i, 6.0, 0)), b.now * Vector3(-2.2 + 4.4 * i, 0, 0), true)
	_row(d, low, top + Vector3.UP * 5.0); _say("lift", low, p)

func _row(d: Dictionary, a: Vector3, b: Vector3) -> void:
	var mm: MultiMesh = d.beads.multimesh; d.beads.global_transform = Transform3D(Basis.IDENTITY, a); for i in mm.instance_count: mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, (b - a) * (i + .5) / mm.instance_count))
