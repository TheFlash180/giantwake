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
# in front of the first giant the road runs on over the open valley, with gaps to jump and hooks to swing from
const AHEAD := 1000.0
var out_at := 0.0                 # where that part begins
var holes := []                   # [from, to] in metres: no road here
var hooks := []                   # {d, up, node, glow}
var bars := []                    # bright bars where the road breaks off: [node, metres]
var beads := []                   # small lights along the way: {d, x, y, got}
var bead_mm: MultiMeshInstance3D
var bead_i := 0
var got := 0
var chain := 0
var chain_t := 0.0

func _init(m: Node) -> void: main = m; name = "Finale"

func ready_to_go() -> bool: return Game.S.awake.size() == 5

## the fifth has woken
func call_all() -> void:
	await get_tree().create_timer(8.0, false).timeout
	while main.going or main.yard.fly.size() or main.rest.sitting: await get_tree().process_frame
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

## one picture later: false when the valley has been left meanwhile
func _breath() -> bool: await get_tree().process_frame; return is_inside_tree()

## the highest thing on a giant's back, every 4 metres. Measured once for each model, a piece at a time: the picture must not stop
static var profiles := {}
func _profile(g: Giant) -> Dictionary:
	if profiles.has(g.id): return profiles[g.id]
	var out := {}
	for b in g.hull_parts:
		for c in b.get_children():
			if not c is MeshInstance3D: continue
			for s in c.mesh.get_surface_count():
				var v: PackedVector3Array = c.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				if not await _breath(): return out
				for i in range(0, v.size(), 3):
					var q := v[i]
					if absf(q.x) < 13.0: var z := int(roundf(q.z / 4.0)); if q.y > out.get(z, -99.0): out[z] = q.y
	profiles[g.id] = out; return out

func _lay() -> void:
	_lay_base(); var cur := 70.0; var tops := []; walkers.clear(); gates.clear(); var mids := []
	for id in LINE:
		if not main.giants.has(id): continue
		var bodies: Array[Giant] = main.levels[id].bodies; var back := 0.0; var front := 0.0; var prof := []
		for g in bodies:
			var pr := await _profile(g); prof.append(pr)
			if not is_inside_tree(): return
			for z in pr: back = maxf(back, z * 4.0 + g.lag); front = maxf(front, -(z * 4.0 + g.lag))
		var mid := cur + back
		for i in bodies.size(): for z in prof[i]: tops.append(Vector2(mid - bodies[i].lag - z * 4.0, bodies[i].stand + prof[i][z] + 7.5))
		bodies[0].set_meta("round", mid); walkers.append(bodies[0]); mids.append([mid + front * .35, id]); cur = mid + front + 125.0
	out_at = cur - 60.0; var total := out_at + AHEAD; rows = int(total / STEP); cx.resize(rows); cy.resize(rows); cr.resize(rows)
	var y0: PackedFloat32Array = []; y0.resize(rows)
	for i in rows:
		var d := i * STEP; var y := 15.0
		for q: Vector2 in tops: y = maxf(y, q.y - absf(q.x - d) * .62)
		y0[i] = y
		if i % 300 == 299 and not await _breath(): return
	for i in rows:
		var y := 0.0; var w := 0.0
		for k in range(-12, 13): var g2 := 13.0 - absf(k); y += y0[clampi(i + k, 0, rows - 1)] * g2; w += g2
		cy[i] = y / w
	if not await _breath(): return
	# it swings wide where there is room, and rolls right over between some of them
	for i in rows:
		var d := i * STEP; var room := 1.0
		for q in mids: room = minf(room, smoothstep(40.0, 105.0, absf(d - q[0])))
		var ends := smoothstep(20.0, 80.0, d) * smoothstep(20.0, 90.0, total - d)
		cx[i] = sin(d * .0235) * (5.0 + 19.0 * room) * ends
	_open_road(total)
	if not await _breath(): return
	for i in rows: var a := cx[mini(i + 8, rows - 1)] + cx[maxi(i - 8, 0)] - 2.0 * cx[i]; cr[i] = clampf(a * .55, -.75, .75)
	for k in mids.size() - 1:
		if k % 2 == 1: continue
		var c: float = (mids[k][0] + mids[k + 1][0]) * .5; var dir := 1.0 if k % 4 == 0 else -1.0
		for i in rows: cr[i] += dir * TAU * smoothstep(c - 62.0, c + 62.0, i * STEP)
	for q in mids: gates.append({d = q[0], id = q[1], done = false})
	for q in [170.0, 445.0, 700.0]: gates.append({d = out_at + q, id = "", done = false})
	gates.append({d = total - 22.0, id = "", done = false})
	for q: Array in [[240.0, 340.0, 1.0], [730.0, 850.0, -1.0]]:      # two slow rolls, right over
		for i in rows: cr[i] += float(q[2]) * TAU * smoothstep(out_at + float(q[0]), out_at + float(q[1]), i * STEP)
	_beads(total); laid = true
var laid := false

## heights and bends of the open road: [metres on, height above the ground]
const HILLS := [[0, 0], [95, 36], [131, 38], [147, 35], [200, 32], [290, 44], [360, 42], [380, 42], [412, 38], [470, 32], [570, 74], [640, 40], [664, 41], [681, 37], [780, 48], [900, 40], [1000, 62]]
const GAPS := [[131.0, 147.0], [380.0, 412.0], [664.0, 681.0]]
func _open_road(total: float) -> void:
	holes.clear(); var from := cy[int((out_at) / STEP)]
	for g in GAPS: holes.append([out_at + float(g[0]), out_at + float(g[1])])
	for i in rows:
		var d := i * STEP - out_at
		if d < 0.0: continue
		var k := 0
		while k < HILLS.size() - 2 and d > HILLS[k + 1][0]: k += 1
		var a: Array = HILLS[k]; var b: Array = HILLS[k + 1]; cy[i] = lerpf(from if k == 0 else float(a[1]), float(b[1]), smoothstep(0.0, 1.0, (d - a[0]) / (b[0] - a[0])))
		var calm := 1.0; for g in GAPS: calm = minf(calm, maxf(smoothstep(g[0] - 25.0, g[0] - 75.0, d), smoothstep(g[1] + 20.0, g[1] + 70.0, d)))
		cx[i] = sin(d * .021) * 21.0 * calm * smoothstep(20.0, 90.0, d) * smoothstep(0.0, 90.0, total - out_at - d) + cx[i] * smoothstep(60.0, 0.0, d)

## lights in chains that weave from side to side, and show the way over the gaps
func _beads(total: float) -> void:
	beads.clear(); bead_i = 0; got = 0; chain = 0; var d := 40.0; var n := 0
	while d < total - 40.0:
		var side := 1.0 if n % 2 == 0 else -1.0
		for i in 9:
			var at := d + i * 4.5
			if not holes.any(func(h): return at > h[0] - 9.0 and at < h[1] + 8.0): beads.append({d = at, x = side * sin(i / 8.0 * PI) * 2.3, y = 1.0, got = false})
		d += 78.0; n += 1
	for h: Array in [holes[0], holes[2]]:
		for i in 6: var k := i / 5.0; beads.append({d = lerpf(h[0] - 1.0, h[1] + 3.0, k), x = 0.0, y = 1.2 + sin(k * PI) * 1.9, got = false})
	beads.sort_custom(func(a, b): return a.d < b.d)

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
	main.runs.stop(false); on = true; ending = false; var p: Player = Game.player; p.frozen = true; p.vel = Vector3.ZERO; main.hud.cinema(true); Sound.tune("", 2.0)
	await main.hud.fade(1.0, 1.0).finished
	main.hud.speak("All five are awake.\nThey are going round the lake together,\nthe way they used to.", "", 5.0)
	await _lay()
	if not laid: return
	lead = 0.0; gate = 0; pd = 5.0; lamp = 5.0; t = 0.0
	for g in walkers:
		for b in main.levels[g.id if main.levels.has(g.id) else _id_of(g)].bodies: b.route.clear(); b.set_meta("old", b.speed); b.route.append_array((main.giants.marrow as Giant).route if b != main.giants.marrow else _marrow_route()); b.route_len = base_len; b.step_len = base_len / b.route.size()
	for g in walkers:
		g.rise = 1.0; g.turning = 1.0
		for b in main.levels[_id_of(g)].bodies: b.rise = 1.0; b.place(lead + float(g.get_meta("round")) - b.lag)
	if mat == null:
		mat = ShaderMaterial.new(); mat.shader = load("res://shaders/aurora_road.gdshader"); skin = MeshInstance3D.new(); skin.mesh = ArrayMesh.new(); skin.material_override = mat; skin.top_level = true; skin.custom_aabb = AABB(Vector3(-3000, -500, -3000), Vector3(6000, 2000, 6000)); skin.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; skin.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(skin)
	for q in gates:
		q.glow = Props.glow(Color(.4, 1.0, .75), .8); q.node = Props.make("hoop"); q.node.add_child(Props.make("hoop_glow", q.glow)); q.node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(q.node); q.node.scale = Vector3.ONE * 1.2
	if hooks.is_empty():
		var g3 := Props.glow(Color(.5, 1.0, .85), 1.2); var hk := Props.make("hook"); hk.add_child(Props.make("hook_glow", g3)); add_child(hk); hk.add_to_group("anchor"); hk.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		var halo := MeshInstance3D.new(); var tm := TorusMesh.new(); tm.inner_radius = 1.0; tm.outer_radius = 1.16; tm.rings = 40; tm.ring_segments = 8; halo.mesh = tm; halo.rotation.x = PI / 2.0; halo.position.y = -.6; halo.material_override = g3; halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; hk.add_child(halo)
		hooks.append({d = holes[1][0] + 19.0, up = 13.0, node = hk, glow = g3})
		var bm := BoxMesh.new(); bm.size = Vector3(HALF * 2.0 + .3, .16, .22); var bg := Props.glow(Color(1.0, .62, .2), 2.0)
		for h in holes: for e in h: var bn := MeshInstance3D.new(); bn.mesh = bm; bn.material_override = bg; bn.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; bn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(bn); bars.append([bn, e])
		bead_mm = MultiMeshInstance3D.new(); bead_mm.multimesh = MultiMesh.new(); bead_mm.multimesh.transform_format = MultiMesh.TRANSFORM_3D; var sm := SphereMesh.new(); sm.radius = .17; sm.height = .34; sm.radial_segments = 12; sm.rings = 6; bead_mm.multimesh.mesh = sm
		bead_mm.multimesh.instance_count = 64; bead_mm.material_override = Props.glow(Color(.75, 1.0, .85), 2.2); bead_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; bead_mm.top_level = true; bead_mm.custom_aabb = AABB(Vector3(-3000, -500, -3000), Vector3(6000, 1500, 6000)); bead_mm.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; add_child(bead_mm)
	main.weather.take({"mood": World.MOODS.night, "rain": 0.0, "snow": 0.0}); main.weather.force_k = 1.0; main.weather.fast = true
	_solid(); await main.wait(5.5 if not Game.testing else .2)
	_to_lamp(); Sound.tune("round", 1.0); main.hud.cinema(false); p.frozen = false; main.hud.fade(0.0, 1.5); main.hud.title("The Round", "one road over all of them", 3.5)

func _marrow_route() -> PackedVector3Array:
	var r: PackedVector3Array = []; for q in Game.world.routes.marrow: r.append(Vector3(q[0], q[1], q[2]))
	return r
func _id_of(g: Giant) -> String:
	for id in main.levels: if g in main.levels[id].bodies: return id
	return ""

func _hole(i: int) -> bool: return holes.any(func(h): return (i + .5) * STEP > h[0] and (i + .5) * STEP < h[1])

func _to_lamp() -> void:
	bead_i = 0; chain = 0
	var p: Player = Game.player; pd = lamp; _solid(); var f := frame(lamp, lead); p.set_perch(f, null); p.go_perch(); off_t = 0.0

# --- while it goes on ------------------------------------------------------------------
func _solid() -> void:
	var a := maxi(0, int((pd - NEAR * .6) / STEP)); var b := mini(rows - 2, int((pd + NEAR) / STEP)); var la := maxi(0, int(lamp / STEP) - 4); var want := {}
	for i in range(a, b + 1): if not _hole(i): want[i] = true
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
	if not on or not laid: return
	lead += PACE * dt
	for g in walkers: g.speed = PACE
	if ending: main.weather.force.mood = _late(); _solid(); return
	var p: Player = Game.player; var o := p.global_position
	if p.frozen: _solid(); return
	t += dt
	# the nearest place on the road, looking a little way both ways
	var best := 1e9; var at := pd
	for k in range(-10, 17): var d := clampf(pd + k * 1.5, 0.0, (rows - 2) * STEP); var l := _pt(d, lead).distance_squared_to(o); if l < best: best = l; at = d
	pd = at; _solid(); p.set_perch(frame(lamp, lead), null)
	_gather(dt, p, o)
	for h in holes:      # at a gap the wheel flies off the end; it doesn't cling round the edge
		if p.mag and pd > h[0] - .9 and pd < h[0] + 2.0 and p.vel.dot(-frame(pd, lead).basis.z) > 2.0: p.mag = false; p.lost_mag = 0.0; p.mag_off = .3; p.up = Vector3.UP; p.grounded = false
	if absf(pd - (float(holes[0][0]) - 60.0)) < 10.0: main.hint("gap", 6.0)
	if p.can_tether and absf(pd - (float(holes[1][0]) - 45.0)) < 10.0: main.hint("hook", 6.0)
	off_t = off_t + dt if best > 12.0 * 12.0 or (p.grounded and (p.ride == null or p.ride.giant)) else 0.0      # on the ground, or on a giant's back under the road
	if off_t > 1.4: Game.S.falls += 1; _to_lamp(); return
	if gate < gates.size() and pd > gates[gate].d and best < 100.0: _pass(gates[gate])
	main.weather.force.mood = _sky(clampf(pd / (rows * STEP), 0, 1))

func _sky(k: float) -> Dictionary:
	if k < .72: return World.mix_mood(World.MOODS.night, World.MOODS.gold, smoothstep(.38, .72, k))
	return World.mix_mood(World.MOODS.gold, World.MOODS.fair, smoothstep(.8, 1.0, k))

## the light of the ending: a clear warm morning
func _late() -> Dictionary: var m := World.mix_mood(World.MOODS.fair, World.MOODS.gold, .38); m.fog = .00022; m.vol = .0003; m.elev = 20.0; return m

func _pass(q: Dictionary) -> void:
	q.done = true; gate += 1; q.glow.set_shader_parameter("power", 3.0); Sound.play("spark_all"); Game.player.ctl.rumble(.4, .7, .25)
	if q.id != "":
		var g: Giant = main.giants[q.id]; lamp = q.d + 6.0; Sound.play("voice/" + q.id, g.hull.global_position, 2, 1.0, 300.0); Fx.burst("shine", q.node.global_position, Vector3.UP, 3.0); main.hud.note(q.id.capitalize(), Story.TITLES[q.id])
	elif gate == gates.size(): _end()
	else: lamp = q.d + 6.0; Fx.burst("shine", q.node.global_position, Vector3.UP, 3.0)

func _gather(dt: float, p: Player, o: Vector3) -> void:
	chain_t -= dt; if chain_t < 0.0: chain = 0
	while bead_i < beads.size() and beads[bead_i].d < pd - 4.0: bead_i += 1
	for i in range(bead_i, mini(bead_i + 6, beads.size())):
		var q: Dictionary = beads[i]
		if q.got or q.d > pd + 4.0: continue
		var f := frame(q.d, lead); var v := o - (f.origin + f.basis.x * float(q.x) + f.basis.y * float(q.y))
		if v.length() > 1.75: continue
		q.got = true; got += 1; chain = mini(chain + 1, 9); chain_t = 1.6; Sound.step("spark", chain - 1, -9.0); Fx.burst("shine", o, p.up, .5); p.ctl.rumble(.12, 0, .05)

func goals() -> Array: return [{at = gates[gate].node.global_position + Vector3.UP * 3.0, col = Color(.5, 1.0, .8)}] if gate < gates.size() and not ending else []

func _process(dt: float) -> void:
	if not on or not laid or skin == null: return
	var s0 := lead - PACE * (1.0 - Engine.get_physics_interpolation_fraction()) * get_physics_process_delta_time()
	mat.set_shader_parameter("dawn", smoothstep(.4, .85, pd / (rows * STEP)))
	for q in gates: var f := frame(q.d, s0); q.node.global_transform = Transform3D(f.basis.scaled(Vector3.ONE * 1.2), f.origin)
	for q in hooks: var f := frame(q.d, s0); q.node.global_transform = Transform3D(f.basis.scaled(Vector3.ONE * 1.8), f.origin + f.basis.y * float(q.up)); q.glow.set_shader_parameter("power", 2.6 if Game.player.aim == q.node or Game.player.rope == q.node else 1.2)
	for q in bars: q[0].global_transform = frame(q[1], s0)
	var shown := 0
	for i in range(maxi(0, bead_i - 6), beads.size()):
		var q: Dictionary = beads[i]
		if q.d > pd + 260.0 or shown >= 64: break
		if not q.got: var f := frame(q.d, s0); bead_mm.multimesh.set_instance_transform(shown, Transform3D(f.basis, f.origin + f.basis.x * float(q.x) + f.basis.y * float(q.y))); shown += 1
	bead_mm.multimesh.visible_instance_count = shown
	# the skin: fine close by, coarse far away; broken at the gaps
	var m: ArrayMesh = skin.mesh; m.clear_surfaces()
	var d := maxf(0.0, pd - 420.0); var e := minf((rows - 2) * STEP, pd + 620.0)
	for h in holes + [[e, e + 1.0]]:
		if d >= e: break
		if d > h[1]: continue
		_strip(m, d, minf(h[0], e), s0); d = h[1]
	if ending: end_t += dt

func _strip(m: ArrayMesh, d: float, e: float, s0: float) -> void:
	var v: PackedVector3Array = []; var n: PackedVector3Array = []; var u: PackedVector2Array = []
	var ix: PackedInt32Array = []; var row := 0
	while true:
		var f := frame(d, s0); var x := f.basis.x * HALF
		for c in ACROSS + 1: var k := float(c) / ACROSS; v.append(f.origin + x * (k * 2.0 - 1.0)); n.append(f.basis.y); u.append(Vector2(k, d))
		if row > 0: for c in ACROSS: var i := row * (ACROSS + 1) + c; var j := i - ACROSS - 1; ix.append_array([j, i, j + 1, j + 1, i, i + 1])
		row += 1
		if d >= e: break
		d = minf(e, d + (STEP if absf(d - pd) < 45.0 else (3.0 if absf(d - pd) < 160.0 else 7.0)))
	if row < 2: return
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = v; a[Mesh.ARRAY_NORMAL] = n; a[Mesh.ARRAY_TEX_UV] = u; a[Mesh.ARRAY_INDEX] = ix; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
const ACROSS := 6                 # so it bends and twists softly

# --- the end --------------------------------------------------------------------------
var end_t := 0.0
func _end() -> void:
	ending = true; end_t = 0.0; bead_mm.hide(); for q in gates.slice(0, -1): q.node.hide()
	hooks[0].node.hide(); hooks[0].node.remove_from_group("anchor"); main.hud.note("The Round", "%d of %d lights gathered" % [got, beads.size()]); var p: Player = Game.player; var best: float = Game.S.times.get("round", 0.0)
	if best == 0.0 or t < best: Game.S.times["round"] = t
	Game.S.ended = true; Game.save_game(); p.ctl.rumble(1, 1, .8); Sound.tune("end", 2.0); Sound.play("wake"); main.phase = "end"; main.hud.cinema(true); main.cam.held = _film
	Fx.burst("boom", p.global_position, Vector3.UP, 2.5); await main.wait(1.6 if not Game.testing else .1); p.frozen = true; p.to_legs(); main.burr.mood = 1.0
	if Game.testing and not Game.has("film"): return
	await main.wait(BURR - end_t)
	for g in walkers: Sound.play("voice/" + _id_of(g), g.hull.global_position, 2, 1.0, 500.0); await main.wait(EACH)
	main.hud.words.anchor_top = .42
	await main.wait(3.0); main.skip_ok = true
	for l in Story.ENDING:
		if l == "": await main.wait(.7); continue
		main.hud.speak(l, "", 3.4); await main.wait(4.4)
	main.skip_ok = false; await main.hud.fade(1.0, 3.0).finished; main.restart()

## the ending: Burr, then each giant going by as it calls, then all of them over the water
const BURR := 5.0
const EACH := 3.0
const SHOTS := {"widow": [62.0, 58.0, 4.0, 58.0, 52.0], "thresher": [96.0, 46.0, 5.0, 34.0, 46.0], "heron": [92.0, 64.0, 4.0, 90.0, 64.0], "marrow": [128.0, 62.0, 6.0, 34.0, 46.0], "wether": [118.0, -62.0, 8.0, 48.0, 50.0]}      # ahead, aside, up, look at, lens
func _film(c: Camera3D, _dt: float) -> void:
	var p: Vector3 = Game.player.global_position; var turn := int((end_t - BURR) / EACH)
	if end_t >= BURR and turn < walkers.size():
		var g: Giant = walkers[turn]; var q: Array = SHOTS[_id_of(g)]; var fw := (-g.hull.global_basis.z).slide(Vector3.UP).normalized(); var k := fposmod(end_t - BURR, EACH)
		var at2 := g.pos + fw * (float(q[0]) - k * 1.5) + fw.cross(Vector3.UP) * float(q[1]); at2.y = maxf(Game.world.height(at2.x, at2.z), Game.world.lake_y) + float(q[2]) + k * .4
		c.fov = float(q[4]); c.look_at_from_position(at2, g.pos + Vector3.UP * float(q[3]) + fw * 12.0); return
	if end_t < BURR: var f := frame(minf(pd, (rows - 3) * STEP), lead); var a := end_t * .12; c.fov = 48; c.look_at_from_position(p + f.basis.x * (3.5 + end_t * .5) + Vector3.UP * (1.0 + end_t * .3) - f.basis.z * (3.0 - a * 4.0), p + Vector3.UP * .3); return
	# from the far shore of the lake, with all five of them in sight and the water between
	var mid := Vector3.ZERO; for g in walkers: mid += (g as Giant).pos / walkers.size()
	var o := Vector3.ZERO; for q in range(0, base_p.size(), 20): o += base_p[q]
	o /= ceilf(base_p.size() / 20.0); var k := end_t - BURR - EACH * walkers.size(); var way := (o - mid).slide(Vector3.UP); var at := o + way.rotated(Vector3.UP, -.22 + k * .005) * (.95 - minf(k * .004, .25)); at.y = maxf(Game.world.height(at.x, at.z), Game.world.lake_y) + 26.0 + k * .5
	c.fov = 44; c.look_at_from_position(at, mid + Vector3.UP * 30.0)
