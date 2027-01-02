class_name Giant
extends Node3D
## A walking giant: finds its feet, bends its legs, and carries whatever stands on it.

signal stepped(at: Vector3, leg: int)

class Leg:
	var hip: Vector3            # on the hull
	var side: float
	var out: Vector3            # the way it reaches, on the hull
	var parts: Array            # coxa, thigh, shin, foot: each [solid, magnet]
	var at: Vector3             # where the ankle is
	var from: Vector3
	var to: Vector3
	var phase := 0.0
	var off := 0.0
	var up := false
	var n := Vector3.UP
	var lean := Vector3.UP
	var lay := Vector3.UP
	var tip := 0.0
	var home_z := 0.0
	var hole := 0.0             # how far the way up would have to leave the shin to reach the ground

var id := ""
var data := {}
var marks := {}
var hull: MovingPart
var hull_parts: Array = []
var legs: Array[Leg] = []
var glows: Array[ShaderMaterial] = []
var mags: Array[ShaderMaterial] = []
var hull_mat: ShaderMaterial
var paints := [Color("3f5560"), Color("a4512b"), Color("6b5a3f"), Color("8a6a35"), Color("77756c"), Color("c8a04a"), Color("2f3a3a"), Color("d8d2c0")]
# the way it walks
var route: PackedVector3Array = []
var route_len := 0.0
var s := 0.0                    # metres along its road
var speed := 0.0
var top_speed := 5.5
var stride := 20.0              # metres one leg covers in a step
var swing := .36
var lift := 8.0
var stand := 40.0               # hip height, awake
var rest := 13.0                # and asleep
var reach := 20.0
var rest_reach := 33.0
var rise := 0.0                 # 0 asleep, 1 standing
var cycle := 0.0
var pos := Vector3.ZERO
var yaw := 0.0
var tilt := Basis.IDENTITY
var sway := 0.0
var thigh := 30.0
var shin := 38.0
var ankle := 3.2
var off_r := 2.4               # the road's distance from the bone
var curl := 5.0
var clock := 0.0
var leader: Giant = null        # a long giant is several bodies, one behind the other
var lag := 0.0
var splay := 1.18              # how much wider it lies than it stands
var spins: Array = []           # turning and swinging pieces: [parts, data, angle]
var turning := 1.0
var quiet := true               # no footfalls while it is being set up

func _init(name_: String) -> void:
	id = name_; name = name_.capitalize(); process_physics_priority = 0

func _ready() -> void:
	add_to_group("giant"); _build()

func _build() -> void:
	var base := "res://assets/models/" + id
	data = JSON.parse_string(FileAccess.get_file_as_string(base + ".json"))
	var blob := FileAccess.get_file_as_bytes(base + ".solid").to_float32_array()
	var x: Dictionary = data.extra; thigh = x.thigh; shin = x.shin; ankle = x.ankle; off_r = x.r; curl = x.curl
	if x.has("paints"): paints = []; for c in x.paints: paints.append(Color(c))
	var w: Dictionary = x.get("walk", {})
	for k in ["stand", "rest", "reach", "rest_reach", "stride", "swing", "lift", "splay"]: if w.has(k): set(k, float(w[k]))
	if w.has("speed"): top_speed = float(w.speed)
	var scene: Node = load(base + ".glb").instantiate(); var meshes := {}
	for m in scene.find_children("*", "MeshInstance3D", true, false): meshes[String(m.name)] = m.mesh
	scene.queue_free()
	hull_mat = ShaderMaterial.new(); hull_mat.shader = load("res://shaders/hull.gdshader")
	hull_mat.set_shader_parameter("tex_a", load("res://assets/tex/hull_a.webp")); hull_mat.set_shader_parameter("tex_n", load("res://assets/tex/hull_n.webp"))
	hull_mat.set_shader_parameter("fan", 1.0 if id == "widow" else 0.0); if id == "wether": hull_mat.set_shader_parameter("horn", Vector2(8.6, -39.2))      # HC and HS in tools/make_wether.py
	set_paints(paints); for k in x.get("look", {}): hull_mat.set_shader_parameter(k, x.look[k])   # clean, moss
	var shapes := {}
	for k in data.parts:
		var d: Dictionary = data.parts[k]; shapes[k] = {}
		for t in ["col", "mag", "rail"]:
			if d.has(t):
				var f := blob.slice(int(d[t][0]), int(d[t][0]) + int(d[t][1])); var v := PackedVector3Array(); v.resize(f.size() / 3)
				for i in v.size(): var j := i - (i % 3) + (3 - i % 3) % 3; v[i] = Vector3(f[j * 3], f[j * 3 + 1], f[j * 3 + 2])   # turned over: Godot counts corners the other way
				var sh := ConcavePolygonShape3D.new(); sh.set_faces(v); shapes[k][t] = sh
		for mk in d.marks: marks[mk] = d.marks[mk]; marks[mk].on = k
	hull_parts = _part("hull", meshes, shapes); hull = hull_parts[0]
	var hips: Array = x.hips
	for i in hips.size():
		var l := Leg.new(); l.hip = Vector3(hips[i][0], hips[i][1], hips[i][2]); l.home_z = l.hip.z
		l.out = Vector3(x.outs[i][0], 0, x.outs[i][1]).normalized() if x.has("outs") else Vector3(signf(l.hip.x), 0, 0); l.side = signf(l.out.x) if absf(l.out.x) > .3 else 0.0
		l.off = float(w.offs[i]) if w.has("offs") else 0.0
		for k in ["coxa", "thigh", "shin", "foot", "tongue"]: l.parts.append(_part(k, meshes, shapes))
		legs.append(l)
	for k in x.get("spin", {}): spins.append([_part(k, meshes, shapes), x.spin[k], 0.0]); turned[k] = spins[-1][0][0]
	for k in ["moss", "clean"]: if x.has(k): hull_mat.set_shader_parameter(k, float(x[k]))
	if x.has("lamps"): for q in glows: q.set_shader_parameter("colour", Color(x.lamps))

## its own lamps: dim asleep, bright awake; k from 0 to 1 lights them one after another, from the feet up
func kindle(k: float, full: float) -> void:
	for i in glows.size():
		var r: float = float({"tongue": 0, "foot": 1, "shin": 2, "thigh": 3, "coxa": 4, "hull": 5, "crown": 7}.get(glows[i].get_meta("part"), 6)) + (i % 5) * .17
		glows[i].set_shader_parameter("power", lerpf(.15, full, smoothstep(r / 9.0, r / 9.0 + .06, k)))
var turned := {}                # name -> the solid of a turning piece

func set_paints(p: Array) -> void:
	paints = p; var a := PackedColorArray(); for c in p: a.append(c)
	hull_mat.set_shader_parameter("paints", a)

func _part(k: String, meshes: Dictionary, shapes: Dictionary) -> Array:
	var out := []
	for t in ["col", "mag"]:
		var b := MovingPart.new(); b.giant = self; b.name = k + "_" + t
		if t == "mag": b.collision_layer = 1 | 4
		if shapes[k].has(t): var c := CollisionShape3D.new(); c.shape = shapes[k][t]; b.add_child(c)
		add_child(b, true); out.append(b)
	if shapes[k].has("rail"):      # low walls along the railings: only Burr feels them, not the camera, the rope or the mites
		var w := MovingPart.new(); w.giant = self; w.name = k + "_rail"; w.of = out[0]; w.collision_layer = Player.L_RAIL
		var wc := CollisionShape3D.new(); wc.shape = shapes[k].rail; w.add_child(wc); add_child(w, true); out.append(w)
	var mi := MeshInstance3D.new(); mi.mesh = meshes[k]; mi.lod_bias = 2.0
	for i in mi.mesh.get_surface_count():
		var nm: String = mi.mesh.surface_get_material(i).resource_name if mi.mesh.surface_get_material(i) else "hull"
		if nm == "hull": mi.set_surface_override_material(i, hull_mat)
		else:
			var m := ShaderMaterial.new(); m.shader = load("res://shaders/%s.gdshader" % nm); mi.set_surface_override_material(i, m); m.set_meta("part", k); (mags if nm == "mag" else glows).append(m)
	out[0].add_child(mi); out[0].set_meta("mesh", mi)
	return out

func _move(p: Array, t: Transform3D) -> void:
	p[0].move_to(t)
	if p[1].get_child_count(): p[1].move_to(t)      # a piece without a magnet road has nothing there
	if p.size() > 2: p[2].move_to(t)

func mark(k: String) -> Transform3D:
	var m: Dictionary = marks[k]; var f := Vector3(m.f[0], m.f[1], m.f[2]); var u := Vector3(m.u[0], m.u[1], m.u[2])
	return mark_on(k).now * Transform3D(Basis.looking_at(f, u), Vector3(m.p[0], m.p[1], m.p[2]))

func mark_on(k: String) -> MovingPart: return turned.get(marks[k].on, hull)   # most marks sit on the hull, some on a turning piece

# --- the road it walks ----------------------------------------------------------------
func set_route(r: Array) -> void:
	for p in r: route.append(Vector3(p[0], p[1], p[2]))
	route_len = 0.0
	for i in route.size(): route_len += route[i].distance_to(route[(i + 1) % route.size()])
	step_len = route_len / route.size()
var step_len := 8.0

func on_route(d: float) -> Vector3:
	var f := fposmod(d, route_len) / step_len; var i := int(f) % route.size(); return route[i].lerp(route[(i + 1) % route.size()], f - int(f))

func place(d: float) -> void:
	s = d; quiet = true; pos = on_route(s); var a := on_route(s + 12.0) - on_route(s - 12.0); yaw = atan2(-a.x, -a.z)
	for i in legs.size():
		var l := legs[i]; l.at = _home(l, 0.0); l.from = l.at; l.to = l.at; l.up = false
	_pose(1.0 / 60.0); _pose(1.0 / 60.0)
	if rise < .5: for l in legs: if l.hole > -.8 or _treed(l): _settle(l)
	_pose(1.0 / 60.0); quiet = false

## a tree in the way of the road up this leg
func _treed(l: Leg) -> bool:
	if Game.world.flora == null: return false
	var c: Vector3 = l.parts[4][0].now.origin
	for t: Vector3 in Game.world.flora.stood + Game.world.flora.tree_spots: if absf(t.x - c.x) < 6.5 and absf(t.y - c.z) < 6.5: return true
	return false

## asleep on a hillside: the nearest spot from where the road on this leg comes down to the ground
func _settle(l: Leg) -> void:
	var h := l.at; var o := Basis(Vector3.UP, yaw) * l.out; var a := o.cross(Vector3.UP); var best := l.hole + (9.0 if _treed(l) else 0.0); var to := h
	for q: Vector2 in [Vector2(-3, 0), Vector2(3, 0), Vector2(0, 4), Vector2(0, -4), Vector2(-6, 0), Vector2(6, 0), Vector2(-5, 5), Vector2(-5, -5), Vector2(5, 5), Vector2(5, -5), Vector2(0, 8), Vector2(0, -8), Vector2(-9, 0), Vector2(9, 0)]:
		l.at = _ground(h + o * q.x + a * q.y); _leg(l, hull.now); var k := l.hole + (9.0 if _treed(l) else 0.0); if k < best - .3: best = k; to = l.at
		if best < -.8: break
	l.at = to; l.from = to; l.to = to

func _ground(p: Vector3) -> Vector3: p.y = Game.world.height(p.x, p.z) + ankle - .25; return p

func _home(l: Leg, ahead: float) -> Vector3:
	var d := s + ahead; var c := on_route(d) if ahead != 0.0 else pos
	var y := yaw
	if ahead != 0.0: var a := on_route(d + 12.0) - on_route(d - 12.0); y = atan2(-a.x, -a.z)
	return _ground(c + Basis(Vector3.UP, y) * Vector3(l.hip.x, 0, l.home_z * lerpf(splay, 1.0, rise)) + Basis(Vector3.UP, y) * l.out * lerpf(rest_reach, reach, rise))

func _physics_process(dt: float) -> void:
	clock += dt
	if leader: speed = leader.speed; rise = leader.rise; s = leader.s - lag; stepping_free = leader.stepping_free; shudder = leader.shudder
	else: s += speed * dt; _shudder(dt)
	var rate := maxf(speed / stride, .0)
	if stepping_free > 0.0: rate = maxf(rate, stepping_free)
	cycle += rate * dt
	pos = on_route(s); var a := on_route(s + 12.0) - on_route(s - 12.0); yaw = lerp_angle(yaw, atan2(-a.x, -a.z), 1.0 - exp(-1.5 * dt))
	for i in legs.size():
		var l := legs[i]; var ph := fposmod(cycle + l.off, 1.0)
		if ph < swing and rate > 0.0:
			if not l.up: l.up = true; l.from = l.at
			var k := ph / swing; var left := (swing - ph) / maxf(rate, .001)
			l.to = _home(l, speed * (left + (1.0 - swing) / maxf(rate, .001) * .5) if speed > .1 else 0.0)
			var e := k * k * (3.0 - 2.0 * k); var p := l.from.lerp(l.to, e)
			p.y += sin(pow(k, .85) * PI) * lift * clampf(l.from.distance_to(l.to) / 8.0, .35, 1.0); l.at = p
		elif l.up:
			l.up = false; l.at = _ground(l.at); l.n = Game.world.normal(l.at.x, l.at.z)
			if not quiet: stepped.emit(l.at - Vector3.UP * ankle, i)
	_pose(dt)
var stepping_free := 0.0

func _pose(dt: float) -> void:
	# the back rides on the feet
	var h := 0.0; var fr := 0.0; var bk := 0.0; var lf := 0.0; var rt := 0.0; var nf := 0; var nb := 0; var nl := 0; var nr := 0
	for l in legs:
		var y := l.at.y - ankle if not l.up else lerpf(l.from.y, l.to.y, .5) - ankle
		h += y
		if l.home_z < -1.0: fr += y; nf += 1
		elif l.home_z > 1.0: bk += y; nb += 1
		if l.side < 0.0: lf += y; nl += 1
		elif l.side > 0.0: rt += y; nr += 1
	h /= legs.size()
	var pitch := clampf((fr / maxf(nf, 1) - bk / maxf(nb, 1)) / 60.0 * .6, -.10, .10) if nf and nb else 0.0; var roll := clampf((rt / maxf(nr, 1) - lf / maxf(nl, 1)) / 60.0 * .5, -.08, .08) if nl and nr else 0.0
	var bob := sin(cycle * TAU * 2.0) * .55 * clampf(speed / top_speed, 0, 1); var breathe := sin(clock * .55) * .10
	sway = sin(cycle * TAU) * .022 * clampf(speed / top_speed, 0, 1)
	var tb := Basis(Vector3.RIGHT, pitch + sin(cycle * TAU * 2.0 + .8) * .006 * clampf(speed, 0, 1)) * Basis(Vector3.BACK, roll + sway)
	tilt = tilt.slerp(tb, 1.0 - exp(-1.6 * dt)) if not quiet else tb
	var want := h + lerpf(rest, stand, rise) + bob + breathe
	hy = lerpf(hy, want, 1.0 - exp(-2.2 * dt)) if not quiet else want
	var t := Transform3D(Basis(Vector3.UP, yaw) * tilt, Vector3(pos.x, hy, pos.z)) * shudder
	_move(hull_parts, t)
	for l in legs: _leg(l, t)
	for q in spins:
		var d: Dictionary = q[1]; q[2] += dt * float(d.get("rate", 0.0)) * turning
		var a: float = q[2]
		if d.has("amp"): a = sin(clock * float(d.freq) + float(d.get("off", 0.0))) * float(d.amp) * lerpf(.25, 1.0, clampf(speed / top_speed, 0, 1)) * turning
		_move(q[0], t * Transform3D(Basis(Vector3(d.axis[0], d.axis[1], d.axis[2]).normalized(), a), Vector3(d.p[0], d.p[1], d.p[2])))
var hy := 0.0
var shudder := Transform3D.IDENTITY
var shake_t := 1.0
var shake_k := 0.0
## moved with the giant's own steps: a tween would leap ahead when time stands still for a blow, and fling whoever just let go.
## The tall ones turn less, or the top of the needle whips
func _shudder(dt: float) -> void:
	if shake_t >= 1.0: return
	shake_t = minf(1.0, shake_t + dt / 1.3); var t := shake_t; var k := shake_k * (1.0 - t); shudder = Transform3D(Basis(Vector3.BACK, sin(t * 26.0) * .012 * k * minf(1.0, 24.0 / stand)), Vector3(0, sin(t * 31.0) * .16 * k, 0))

func _leg(l: Leg, t: Transform3D) -> void:
	var hip := t * l.hip; var up := t.basis.y; var d := l.at - hip; var out := d - up * d.dot(up)
	if out.length() < 1.0: out = t.basis * l.out
	out = out.normalized(); var x := up.cross(-out).normalized()
	_move(l.parts[0], Transform3D(Basis(x, up, -out), hip))
	var len := clampf(d.length(), absf(shin - thigh) + 1.0, (shin + thigh) * .995); d = d.normalized()
	var ca := clampf((thigh * thigh + len * len - shin * shin) / (2.0 * thigh * len), -1.0, 1.0)
	var y := (-d).cross(x).normalized()                      # the road side, square to the straight line
	var b := (d * ca + y * sqrt(1.0 - ca * ca)).normalized(); var knee := hip + b * thigh
	_move(l.parts[1], Transform3D(Basis(x, (-b).cross(x).normalized(), -b), hip))
	var b2 := (hip + d * len - knee).normalized()
	_move(l.parts[2], Transform3D(Basis(x, (-b2).cross(x).normalized(), -b2), knee))
	var n := l.n if not l.up else Vector3.UP; l.lean = l.lean.lerp(n, .12).normalized()
	var fz := out - l.lean * out.dot(l.lean)
	_move(l.parts[3], Transform3D(Basis.looking_at(fz.normalized(), l.lean), l.at))
	# the way up slides on the shin until it rests on the ground
	var y2 := (-b2).cross(x).normalized(); var c := l.at + y2 * (off_r + curl)
	var gy := l.at.y - ankle if l.up else Game.world.height(c.x, c.z)
	if not l.up: gy = Game.world.height(c.x + b2.x * 2.0, c.z + b2.z * 2.0) * .5 + gy * .5
	c += b2 * ((c.y - gy - curl) / maxf(-b2.y, .3))
	l.hole = b2.dot(c - knee) - (shin + 1.7); if l.hole > 0.0: c -= b2 * l.hole      # never off the end of the shin: a hole in the road is worse than a ramp a little over the ground
	# a leaning shin: the ramp turns with it, so the two meet without a step. An upright one: the ramp stays level
	var ry := y2 * .5 - b2 * .866; var g := Vector3.UP
	if not l.up: g = Game.world.normal(c.x, c.z); g = (g - x * g.dot(x)).normalized()
	l.lay = l.lay.lerp(g, .15).normalized() if not quiet else g
	var gl := (l.lay - x * l.lay.dot(x)).normalized()
	l.tip = gl.angle_to(ry) * signf(ry.cross(gl).dot(x))
	if ry.cross(gl).dot(x) > 0.0: ry = gl.slerp(ry, smoothstep(.66, .52, gl.angle_to(ry))).normalized()
	else: ry = gl.slerp(ry, smoothstep(.14, .40, gl.angle_to(ry))).normalized()   # a shin that leans out further than the ramp is bent: lay the ramp flat
	_move(l.parts[4], Transform3D(Basis(x, ry, x.cross(ry)), c))
