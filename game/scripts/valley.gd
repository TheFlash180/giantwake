class_name Valley
extends Node3D
## What lies about in the valley: lost sparks and the last keeper's waystones.

var main: Node
var spots: Array[Vector3] = []
var sparks := []
var stones := []
var turning: Array[Node3D] = []
var reading := -1
var chair := Transform3D.IDENTITY
var clock := 0.0

func _init(m: Node) -> void: main = m

static func _flat(w: World, x: float, z: float, r: float, high := false) -> Vector3:
	var best := -1e9; var at := Vector3(x, 0, z)
	for i in 60:
		var a := i * 2.4; var d := r * sqrt(i / 60.0); var px := x + cos(a) * d; var pz := z + sin(a) * d; var h := w.height(px, pz); var n := w.normal(px, pz).y
		var s := n * 40.0 - d * .15 - w.control(px, pz).b * 25.0 + (h * .8 if high else 0.0) - (60.0 if h < w.water_y + 2.0 else 0.0) - (30.0 if n < .9 else 0.0)
		if s > best and w.trodden(px, pz, 13.0): s -= 90.0
		if s > best: best = s; at = Vector3(px, h, pz)
	return at
## where the i-th stone really stands
static func stone_spot(w: World, i: int) -> Vector3:
	if not w.has_meta("stone%d" % i): var q: Array = Story.STONES[i]; w.set_meta("stone%d" % i, _flat(w, q[0], q[1], 34.0 if i != 14 else 110.0, i == 14))
	return w.get_meta("stone%d" % i)

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; var w := Game.world
	for i in Story.STONES.size():
		var q: Array = Story.STONES[i]; var p := stone_spot(w, i); var a := i * 1.7 if i else -.6; var f := Vector3(sin(a), 0, cos(a)); var bd := 1e9; var a0 := a
		for k in 12:      # the words face the most level side, as near as can be to the wanted one
			var b1 := a0 + k * TAU / 12.0; var g1 := Vector3(sin(b1), 0, cos(b1)); var dd := 0.0
			for r in [2.5, 6.0, 12.0, 20.0]: var e: Vector3 = p + g1 * r; dd += absf(w.height(e.x, e.z) - p.y) / r
			dd += .25 * (1.0 - cos(b1 - a0)); if dd < bd: bd = dd; a = b1; f = g1
		var g := Props.glow(Color(1.0, .72, .38), .08); var n := Props.make("stone", null); add_child(n); n.global_transform = Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, sin(i * 5.1) * .06), p); n.add_child(Props.make("stone_glow", g)); n.visibility_range_end = 700
		var b := StaticBody3D.new(); b.collision_layer = 1; n.add_child(b); b.add_child(Props.solid("stone"))
		var read: bool = ("stone%d" % i) in Game.S.stones; g.set_shader_parameter("power", 1.0 if read else .35); stones.append({at = p, f = f, g = g, read = read, words = q})
		if i == 14: var ch := Props.make("chair", null, Props.hull_mat([], .9, .3)); add_child(ch); var lk := Vector3(-.56, 0, -.83); var cp := p + lk * 1.5 + lk.cross(Vector3.UP) * 2.8; cp.y = w.height(cp.x, cp.z); ch.global_transform = Transform3D(Basis(Vector3.UP, atan2(.56, .83)), cp); ch.scale = Vector3.ONE * 1.25; chair = ch.global_transform      # it looks over the lake
	# forty places worth climbing to: tops, edges and islands, well apart
	var r := RandomNumberGenerator.new(); r.seed = 77; var c := []
	for i in 2600:
		var x := r.randf_range(-1330, 1200); var z := r.randf_range(-1420, 1380); var h := w.height(x, z); var n := w.normal(x, z).y
		if h < 33.0 or h > 262.0 or n < .8: continue
		var ring := 0.0; for k in 8: ring += w.height(x + cos(k * .785) * 34.0, z + sin(k * .785) * 34.0)
		c.append([h - ring / 8.0 + (5.0 if w.control(x, z).b > .6 else 0.0) + r.randf() * 2.0, Vector3(x, h, z)])
	c.sort_custom(func(a, b): return a[0] > b[0])
	for q in c:
		if spots.size() >= 40: break
		var ok := true
		for s in spots: if s.distance_to(q[1]) < 235.0: ok = false; break
		if ok: spots.append(q[1])
	var yard: Dictionary = main.yard.spark_spots()      # ten of them hang where the oilers' things lead
	for i in yard: if i < spots.size(): spots[i] = yard[i] - Vector3.UP * _up(i)
	for i in spots.size():
		var key := "valley/%d" % i
		if not key in Game.S.sparks: sparks.append(main.make_spark(self, Transform3D(Basis.IDENTITY, spots[i] + Vector3.UP * _up(i)), key)); if i in yard: sparks[-1].r2 = 10.0     # taken in passing, on a rope or a sail

func _up(i: int) -> float: return 1.1 if i % 3 else 3.6
func known() -> Array:
	var o := []
	for s in sparks:
		for q in stones: if q.read and q.at.distance_to(s.node.global_position) < 520.0: o.append(s.node.global_position); break
	return o

func _process(dt: float) -> void:
	clock += dt
	for i in turning.size(): var n := turning[i]; n.get_child(0).rotation.y = clock * 1.6 + i; n.get_child(1).rotation = Vector3(sin(clock * .7 + i) * .5, clock * .9 + i, 0)

func _physics_process(_dt: float) -> void:
	var p: Player = Game.player
	if p == null or main.phase != "play": return
	var o := p.global_position
	for i in range(sparks.size() - 1, -1, -1): if main.try_spark(sparks[i], o): sparks.remove_at(i)
	if reading >= 0:
		if stones[reading].at.distance_to(o) > 7.0 or (p.ctl.hit("use") and clock > _t + .6): reading = -1; main.hud.hush(); main.burr.look_at_p = Vector3.INF
		return
	for i in stones.size():
		var s: Dictionary = stones[i]
		if s.at.distance_squared_to(o) > 16.0 or i == 14 and main.rest.by_chair(o): continue
		main.prompt("use", "Read")
		if p.ctl.hit("use"):
			p.hearts.fill(); reading = i; _t = clock; main.hud.speak(s.words[2], s.words[3] if s.words.size() > 3 else ""); main.burr.look_at_p = s.at + Vector3.UP * 1.6; Sound.play("perch", s.at, 0, .75); s.g.set_shader_parameter("power", 1.0)
			p.set_perch(Transform3D(Basis.looking_at(-s.f, Vector3.UP), s.at + s.f * 2.6), null); p.perch_key = "stone%d" % i; Game.S.at = ["stone", i]; Game.dirty = true
			if not s.read: s.read = true; Game.add("stones", "stone%d" % i); Fx.burst("shine", s.at + Vector3.UP * 1.6); Game.save_game()
		return
var _t := 0.0
