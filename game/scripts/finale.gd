class_name Finale
extends Node3D
## The Round. All five walk about the lake, nose to tail, and the Widow has woven
## one last road over their backs. The road moves with them; its shape is measured
## from the giants themselves, so it always clears them.

const LINE := ["widow", "thresher", "heron", "marrow", "wether"]    # from the back to the front
const PACE := 5.5
const STEP := 1.25                # metres between two rows of the road
const HALF := 3.4                 # half its width
const NEAR := 46.0                # it is solid this far around Burr
var main: Node
var on := false
var ending := false
var lead := 0.0                   # where the end of the line stands on the route
var base_p: PackedVector3Array = []
var base_x: PackedVector3Array = []
var base_len := 0.0
var cx: PackedFloat32Array = []
var cy: PackedFloat32Array = []
var cr: PackedFloat32Array = []
var rows := 0
var gates := []                   # {d, id, node, glow, done}
var gate := 0
var pd := 4.0                     # how far along the road Burr is
var lamp := 4.0                   # where a fall brings Burr back to
var tiles := {}                   # row -> MovingPart
var spare: Array[MovingPart] = []
var skin: MeshInstance3D
var mat: ShaderMaterial
var t := 0.0
var off_t := 0.0
var walkers: Array[Giant] = []

func _init(m: Node) -> void: main = m; name = "Finale"

func ready_to_go() -> bool: return Game.S.awake.size() == 5

## the fifth has woken
func call_all() -> void:
	await get_tree().create_timer(8.0, false).timeout
	while main.going: await get_tree().process_frame
	if not on and main.phase == "play" and ready_to_go(): begin()

# --- the shape of the road ---------------------------------------------------------
func _lay_base() -> void:
	var g: Giant = main.giants.marrow; base_len = g.route_len; var n := int(base_len / 2.0); var raw: PackedVector3Array = []
	for i in n: raw.append(g.on_route(i * base_len / n))
	base_p.resize(n); base_x.resize(n)
	for i in n:
		var p := Vector3.ZERO; for k in range(-7, 8): p += raw[posmod(i + k, n)]
		p /= 15.0; var y := 0.0; for k in range(-20, 21): y += raw[posmod(i + k * 2, n)].y
		p.y = y / 41.0; base_p[i] = p
	for i in n: base_x[i] = (base_p[(i + 3) % n] - base_p[posmod(i - 3, n)]).slide(Vector3.UP).normalized().cross(Vector3.UP)

## the highest thing on a giant's back, every 4 metres
func _profile(g: Giant) -> Dictionary:
	var out := {}
	for b in g.hull_parts:
		for c in b.get_children():
			if not c is MeshInstance3D: continue
			for s in c.mesh.get_surface_count():
				var v: PackedVector3Array = c.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				for i in range(0, v.size(), 3):
					var q := v[i]
					if absf(q.x) < 13.0: var z := int(roundf(q.z / 4.0)); if q.y > out.get(z, -99.0): out[z] = q.y
	return out

func _lay() -> void:
	_lay_base(); var cur := 70.0; var tops := []; walkers.clear(); gates.clear(); var mids := []
	for id in LINE:
		if not main.giants.has(id): continue
		var bodies: Array[Giant] = main.levels[id].bodies; var back := 0.0; var front := 0.0; var prof := []
		for g in bodies:
			var pr := _profile(g); prof.append(pr)
			for z in pr: back = maxf(back, z * 4.0 + g.lag); front = maxf(front, -(z * 4.0 + g.lag))
		var mid := cur + back
		for i in bodies.size(): for z in prof[i]: tops.append(Vector2(mid - bodies[i].lag - z * 4.0, bodies[i].stand + prof[i][z] + 7.5))
		bodies[0].set_meta("round", mid); walkers.append(bodies[0]); mids.append([mid + front * .35, id]); cur = mid + front + 125.0
	var total := cur + 10.0; rows = int(total / STEP); cx.resize(rows); cy.resize(rows); cr.resize(rows)
	var y0: PackedFloat32Array = []; y0.resize(rows)
	for i in rows:
		var d := i * STEP; var y := 15.0
		for q: Vector2 in tops: y = maxf(y, q.y - absf(q.x - d) * .62)
		y0[i] = y
	for i in rows:
		var y := 0.0; var w := 0.0
		for k in range(-12, 13): var g2 := 13.0 - absf(k); y += y0[clampi(i + k, 0, rows - 1)] * g2; w += g2
		cy[i] = y / w
	# it swings wide where there is room, and rolls right over between some of them
	for i in rows:
		var d := i * STEP; var room := 1.0
		for q in mids: room = minf(room, smoothstep(40.0, 105.0, absf(d - q[0])))
		var ends := smoothstep(20.0, 80.0, d) * smoothstep(20.0, 90.0, total - d)
		cx[i] = sin(d * .0235) * (5.0 + 19.0 * room) * ends
	for i in rows: var a := cx[mini(i + 8, rows - 1)] + cx[maxi(i - 8, 0)] - 2.0 * cx[i]; cr[i] = clampf(a * .55, -.75, .75)
	for k in mids.size() - 1:
		if k % 2 == 1: continue
		var c: float = (mids[k][0] + mids[k + 1][0]) * .5; var dir := 1.0 if k % 4 == 0 else -1.0
		for i in rows: cr[i] += dir * TAU * smoothstep(c - 62.0, c + 62.0, i * STEP)
	for q in mids: gates.append({d = q[0], id = q[1], done = false})
	gates.append({d = total - 22.0, id = "", done = false})

func _base(s: float) -> Array:
	var f := fposmod(s, base_len) / base_len * base_p.size(); var i := int(f) % base_p.size(); var j := (i + 1) % base_p.size(); var k := f - int(f); return [base_p[i].lerp(base_p[j], k), base_x[i].lerp(base_x[j], k)]

func _pt(d: float, s0: float) -> Vector3:
	var f := clampf(d / STEP, 0.0, rows - 1.001); var i := int(f); var k := f - i; var b := _base(s0 + d)
	return b[0] + b[1] * lerpf(cx[i], cx[i + 1], k) + Vector3.UP * lerpf(cy[i], cy[i + 1], k)

func frame(d: float, s0: float) -> Transform3D:
	var p := _pt(d, s0); var f := (_pt(d + 1.5, s0) - _pt(d - 1.5, s0)).normalized(); var i := clampi(int(d / STEP), 0, rows - 2); var r := lerpf(cr[i], cr[i + 1], clampf(d / STEP - i, 0, 1))
	return Transform3D(Basis.looking_at(f, Vector3.UP).rotated(f, r), p)

# --- begin ---------------------------------------------------------------------------
func begin() -> void:
	if on: return
	main.runs.stop(false); on = true; ending = false; var p: Player = Game.player; p.frozen = true; main.hud.cinema(true); Sound.tune("", 2.0)
	await main.hud.fade(1.0, 1.0).finished
	main.hud.speak("All five are awake.\nThey are going round the lake together,\nthe way they used to.", "", 5.0)
	_lay(); lead = 0.0; gate = 0; pd = 5.0; lamp = 5.0; t = 0.0
	for g in walkers:
		for b in main.levels[g.id if main.levels.has(g.id) else _id_of(g)].bodies: b.route.clear(); b.set_meta("old", b.speed); b.route.append_array((main.giants.marrow as Giant).route if b != main.giants.marrow else _marrow_route()); b.route_len = base_len; b.step_len = base_len / b.route.size()
	for g in walkers:
		g.rise = 1.0; g.turning = 1.0
		for b in main.levels[_id_of(g)].bodies: b.rise = 1.0; b.place(lead + float(g.get_meta("round")) - b.lag)
	if mat == null:
		mat = ShaderMaterial.new(); mat.shader = load("res://shaders/aurora_road.gdshader"); skin = MeshInstance3D.new(); skin.mesh = ArrayMesh.new(); skin.material_override = mat; skin.top_level = true; skin.custom_aabb = AABB(Vector3(-3000, -500, -3000), Vector3(6000, 2000, 6000)); skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; skin.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(skin)
	for q in gates:
		q.glow = Props.glow(Color(.4, 1.0, .75), .8); q.node = Props.make("hoop"); q.node.add_child(Props.make("hoop_glow", q.glow)); q.node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(q.node); q.node.scale = Vector3.ONE * 1.2
	main.weather.take({"mood": World.MOODS.night, "rain": 0.0, "snow": 0.0}); main.weather.force_k = 1.0; main.weather.fast = true
	_solid(); await main.wait(5.5 if not Game.testing else .2)
	_to_lamp(); Sound.tune("round", 1.0); main.hud.cinema(false); p.frozen = false; main.hud.fade(0.0, 1.5); main.hud.title("The Round", "one road over all of them", 3.5)

func _marrow_route() -> PackedVector3Array:
	var r: PackedVector3Array = []; for q in Game.world.routes.marrow: r.append(Vector3(q[0], q[1], q[2]))
	return r
func _id_of(g: Giant) -> String:
	for id in main.levels: if g in main.levels[id].bodies: return id
	return ""

func _to_lamp() -> void:
	var p: Player = Game.player; pd = lamp; _solid(); var f := frame(lamp, lead); p.set_perch(f, null); p.go_perch(); off_t = 0.0

# --- while it goes on ------------------------------------------------------------------
func _solid() -> void:
	var a := maxi(0, int((pd - NEAR * .6) / STEP)); var b := mini(rows - 2, int((pd + NEAR) / STEP)); var la := maxi(0, int(lamp / STEP) - 4); var want := {}
	for i in range(a, b + 1): want[i] = true
	for i in range(la, mini(la + 10, rows - 1)): want[i] = true
	for i in tiles.keys(): if not want.has(i): spare.append(tiles[i]); tiles.erase(i)
	for i in want:
		if not tiles.has(i):
			var q: MovingPart = spare.pop_back() if spare.size() else _tile()
			q.fresh = true; tiles[i] = q
		(tiles[i] as MovingPart).move_to(frame((i + .5) * STEP, lead))
	for q in spare: if q.position.y > -400.0: q.fresh = true; q.move_to(Transform3D(Basis.IDENTITY, Vector3(0, -500, 0)))

func _tile() -> MovingPart:
	var q := MovingPart.new(); q.collision_layer = 1 | 4; var s := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = Vector3(HALF * 2.0, .3, STEP * 1.16); s.shape = b; s.position.y = -.15; q.add_child(s); add_child(q); return q

func _physics_process(dt: float) -> void:
	if not on: return
	lead += PACE * dt
	for g in walkers: g.speed = PACE
	if ending: main.weather.force.mood = _sky(1.0); _solid(); return
	var p: Player = Game.player; var o := p.global_position
	if p.frozen: _solid(); return
	t += dt
	# the nearest place on the road, looking a little way both ways
	var best := 1e9; var at := pd
	for k in range(-10, 17): var d := clampf(pd + k * 1.5, 0.0, (rows - 2) * STEP); var l := _pt(d, lead).distance_squared_to(o); if l < best: best = l; at = d
	pd = at; _solid(); p.set_perch(frame(lamp, lead), null)
	off_t = off_t + dt if best > 12.0 * 12.0 or (p.ride == null and p.grounded) else 0.0
	if off_t > 1.4: Game.S.falls += 1; _to_lamp(); return
	if gate < gates.size() and pd > gates[gate].d and best < 100.0: _pass(gates[gate])
	main.weather.force.mood = _sky(clampf(pd / (rows * STEP), 0, 1))

func _sky(k: float) -> Dictionary:
	if k < .72: return World.mix_mood(World.MOODS.night, World.MOODS.gold, smoothstep(.38, .72, k))
	return World.mix_mood(World.MOODS.gold, World.MOODS.fair, smoothstep(.8, 1.0, k))

func _pass(q: Dictionary) -> void:
	q.done = true; gate += 1; q.glow.set_shader_parameter("power", 3.0); Sound.play("spark_all"); Game.player.ctl.rumble(.4, .7, .25)
	if q.id != "":
		var g: Giant = main.giants[q.id]; lamp = q.d + 6.0; Sound.play("voice/" + q.id, g.hull.global_position, 2, 1.0, 300.0); Fx.burst("shine", q.node.global_position, Vector3.UP, 3.0); main.hud.note(q.id.capitalize(), Story.TITLES[q.id])
	else: _end()

func goals() -> Array: return [{at = gates[gate].node.global_position + Vector3.UP * 3.0, col = Color(.5, 1.0, .8)}] if gate < gates.size() and not ending else []

func _process(dt: float) -> void:
	if not on or rows == 0 or skin == null: return
	var s0 := lead - PACE * (1.0 - Engine.get_physics_interpolation_fraction()) * get_physics_process_delta_time()
	mat.set_shader_parameter("dawn", smoothstep(.4, .85, pd / (rows * STEP)))
	for q in gates: var f := frame(q.d, s0); q.node.global_transform = Transform3D(f.basis.scaled(Vector3.ONE * 1.2), f.origin)
	# the skin: fine close by, coarse far away
	var v: PackedVector3Array = []; var n: PackedVector3Array = []; var u: PackedVector2Array = []; var d := maxf(0.0, pd - 420.0); var e := minf((rows - 2) * STEP, pd + 620.0)
	while d <= e:
		var f := frame(d, s0); var x := f.basis.x * HALF; v.append(f.origin - x); v.append(f.origin + x); n.append(f.basis.y); n.append(f.basis.y); u.append(Vector2(0, d)); u.append(Vector2(1, d)); d += STEP if absf(d - pd) < 45.0 else (3.0 if absf(d - pd) < 160.0 else 7.0)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; var m: ArrayMesh = skin.mesh; m.clear_surfaces(); if v.size() > 3: m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLE_STRIP, a)
	if ending: end_t += dt

# --- the end --------------------------------------------------------------------------
var end_t := 0.0
func _end() -> void:
	ending = true; end_t = 0.0; var p: Player = Game.player; var best: float = Game.S.times.get("round", 0.0)
	if best == 0.0 or t < best: Game.S.times["round"] = t
	Game.S.ended = true; Game.save_game(); p.ctl.rumble(1, 1, .8); Sound.tune("end", 2.0); Sound.play("wake"); main.phase = "end"; main.hud.cinema(true); main.cam.held = _film
	Fx.burst("boom", p.global_position, Vector3.UP, 2.5); await main.wait(1.6 if not Game.testing else .1); p.frozen = true; p.to_legs(); main.burr.mood = 1.0
	if Game.testing and not Game.has("film"): return
	for g in walkers: Sound.play("voice/" + _id_of(g), g.hull.global_position, 2, 1.0, 500.0); await main.wait(2.2)
	main.hud.words.anchor_top = .42
	await main.wait(3.0); main.skip_ok = true
	for l in Story.ENDING:
		if l == "": await main.wait(.7); continue
		main.hud.speak(l, "", 3.4); await main.wait(4.4)
	main.skip_ok = false; await main.hud.fade(1.0, 3.0).finished; main.restart()

func _film(c: Camera3D, _dt: float) -> void:
	var p: Vector3 = Game.player.global_position
	if end_t < 6.0: var f := frame(minf(pd, (rows - 3) * STEP), lead); var a := end_t * .12; c.fov = 48; c.look_at_from_position(p + f.basis.x * (3.5 + end_t * .5) + Vector3.UP * (1.0 + end_t * .3) - f.basis.z * (3.0 - a * 4.0), p + Vector3.UP * .3); return
	# from the far shore of the lake, with all five of them in sight and the water between
	var mid := Vector3.ZERO; for g in walkers: mid += (g as Giant).pos / walkers.size()
	var o := Vector3.ZERO; for q in range(0, base_p.size(), 20): o += base_p[q]
	o /= ceilf(base_p.size() / 20.0); var k := end_t - 6.0; var way := (o - mid).slide(Vector3.UP); var at := o + way.rotated(Vector3.UP, -.22 + k * .005) * (.95 - minf(k * .004, .25)); at.y = maxf(Game.world.height(at.x, at.z), Game.world.lake_y) + 26.0 + k * .5
	c.fov = 44; c.look_at_from_position(at, mid + Vector3.UP * 30.0)
