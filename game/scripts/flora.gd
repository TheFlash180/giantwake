class_name Flora
extends Node3D
## Grass, trees, ferns and stones. Everything is placed from numbers, so nothing has to be stored.

const CELL := 64.0
var w: World
var grass: Array[MultiMeshInstance3D] = []
var rng := RandomNumberGenerator.new()
var tree_h := [19.0, 16.0, 23.0]
var tree_spots: PackedVector3Array = []   # x, z, scale: for the solid trunks

func _init(world: World) -> void: w = world

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func grass_all() -> void: rng.seed = 12; _grass()
func trees_all() -> void: _trees()
func trunks_all() -> void: _solid_trunks()
func stones_all() -> void: _stones()

# --- grass ---------------------------------------------------------------------
## the last blade of a tuft carries a blossom of so many petals: all its points lie on the tip, the normal says which way it opens and uv.y how far (grass.gdshader)
func _blades(count: int, segs: int, spread: float, width: float, petals: int) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new(); r.seed = 4
	for b in count:
		var a := r.randf() * TAU; var dir := Vector3(cos(a), 0, sin(a)); var side := Vector3(-dir.z, 0, dir.x)
		var o := Vector3(r.randf_range(-spread, spread), 0, r.randf_range(-spread, spread)); var lean := r.randf_range(.05, .34); var hh := r.randf_range(.55, 1.0)
		var prev: Array = []
		for s in segs + 1:
			var k := float(s) / segs; var c := o + dir * lean * k * k; c.y = k * hh
			var hw := width * (1.0 - pow(k, 1.6)) * .5
			var cur: Array = [c - side * hw, c + side * hw]
			if s > 0:
				var q := [prev[0], prev[1], cur[1], cur[0]]; var u := [0.0, 1.0, 1.0, 0.0]
				for i in ([0, 1, 2, 0, 2, 3] if s < segs else [0, 1, 2]):
					st.set_uv(Vector2(u[i], q[i].y)); st.set_normal(Vector3.UP); st.add_vertex(q[i])
			prev = cur
		if b == count - 1:
			var top: Vector3 = prev[0]
			for i in petals * 2:
				for v: int in [-1, i, i + 1]:
					var t := TAU * v / (petals * 2); st.set_uv(Vector2(2.0, 0.0 if v < 0 else 1.0 if v % 2 else .66)); st.set_normal(Vector3.UP if v < 0 else Vector3(cos(t), .35, sin(t)).normalized()); st.add_vertex(top)
	st.index()
	return st.commit()

func _grass() -> void:
	#       tile, count, blades, segments, spread, blade width, near, reach, height, petals
	for g in [[44.0, 17000, 9, 3, .26, .021, 0.0, 21.0, .56, 5], [120.0, 28000, 8, 2, .5, .05, 17.0, 58.0, .60, 2], [330.0, 34000, 6, 1, 1.0, .15, 50.0, 160.0, .66, 2]]:
		var mesh := _blades(g[2], g[3], g[4], g[5], g[9]); var side: float = g[0] / CUT; var lots := []; for i in CUT * CUT: lots.append(PackedVector3Array())
		for i in g[1]: var x: float = rng.randf() * g[0]; var z: float = rng.randf() * g[0]; lots[mini(int(x / side), CUT - 1) + CUT * mini(int(z / side), CUT - 1)].append(Vector3(x, 0, z))
		var m := w.ground_mat("res://shaders/grass.gdshader")
		m.set_shader_parameter("tile", g[0]); m.set_shader_parameter("near", g[6]); m.set_shader_parameter("reach", g[7]); m.set_shader_parameter("tall", g[8])
		var bed := {tile = g[0], near = g[6], from = g[6], reach = g[7], mat = m, lots = [], share = 1.0, at = Vector3.INF}; beds.append(bed)
		for l: PackedVector3Array in lots:
			var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = l.size()
			for i in l.size(): mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, l[i]))
			var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = m; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(mi); grass.append(mi); bed.lots.append(mi)

const CUT := 5                     # each bed of grass is five by five plots, so the plots behind the eye aren't drawn
var beds := []
var amount := 1.0
var seen_from := Vector3.INF

func grass_amount(k: float) -> void: amount = k; seen_from = Vector3.INF

## The beds go along with the eye: the shader moves every tuft a whole bed on when it falls behind. Here each plot learns where its tufts are now.
## Seen from high up, on a giant's back, the finest blades are thinner than a dot of the screen: then the next bed takes their place, bit by bit
func follow(at: Vector3) -> void:
	var all := seen_from == Vector3.INF; var up := at.y - w.height(at.x, at.z); seen_from = at
	for b in beds.size():
		var q: Dictionary = beds[b]; var room: float = q.tile * .02      # nothing to do until the eye has gone this far
		if not all and absf(at.x - q.at.x) < room and absf(at.z - q.at.z) < room and absf(up - q.at.y) < 1.0: continue
		q.at = Vector3(at.x, up, at.z); var gone := 0.0 if b == 2 else smoothstep(24.0, 46.0, up) if b == 0 else smoothstep(62.0, 105.0, up); var share := amount * (1.0 - gone)
		if share != q.share: q.share = share; for mi in q.lots: mi.multimesh.visible_instance_count = int(mi.multimesh.instance_count * share)
		if b > 0: var before: float = beds[b - 1].share / maxf(amount, .001); if absf(q.near * before - q.from) > .01: q.from = q.near * before; q.mat.set_shader_parameter("near", q.from)
		var t: float = q.tile; var s := t / CUT; var half := t * .5; var xs := []; var zs := []
		for i in CUT:      # from where to where this row of plots is, or all the way when it is split over both ends
			var x := at.x + fposmod(i * s - at.x + half, t) - half; var z := at.z + fposmod(i * s - at.z + half, t) - half
			xs.append([x, x + s] if x + s <= at.x + half - room and x >= at.x - half + room else [at.x - half, at.x + half]); zs.append([z, z + s] if z + s <= at.z + half - room and z >= at.z - half + room else [at.z - half, at.z + half])
		for i in CUT * CUT:
			var x: Array = xs[i % CUT]; var z: Array = zs[i / CUT]; var dx := maxf(maxf(x[0] - at.x, at.x - x[1]), 0.0); var dz := maxf(maxf(z[0] - at.z, at.z - z[1]), 0.0); var fx := maxf(at.x - x[0], x[1] - at.x); var fz := maxf(at.z - z[0], z[1] - at.z); var mi: MultiMeshInstance3D = q.lots[i]
			mi.visible = share > 0.0 and dx * dx + dz * dz < (q.reach + room * 1.5) * (q.reach + room * 1.5) and fx * fx + fz * fz > q.from * q.from * .55
			if mi.visible: var e := room + 2.0; var y := w.span(x[0] - e, x[1] + e, z[0] - e, z[1] + e); mi.custom_aabb = AABB(Vector3(x[0] - e, y.x, z[0] - e), Vector3(x[1] - x[0] + e * 2.0, y.y - y.x, z[1] - z[0] + e * 2.0))

var tree_nodes := []
var tree_mats := [[], [], []]
var cast := 180.0               # up to here trees throw real shadows; past it the ground draws them from its picture of the woods
var wide := 50.0                # how far a tree can stand from the middle of its cell
## near and far: where a tree of its own hands over to its coarser self, over some metres. A cell stays as long as one tree in it may be seen
func tree_reach(a: float, b: float) -> void:
	a *= .8; b *= .85; cast = b if b > 130.0 else a; var bands := [Vector4(-2, -1, a - 12.0, a), Vector4(a - 12.0, a, b - 28.0, b), Vector4(b - 28.0, b, 1e7, 2e7)]
	for l in 3: for m in tree_mats[l]: m.set_shader_parameter("band", bands[l])
	var y := b * .75; for m in young_mats: m.set_shader_parameter("band", Vector4(-2, -1, y - 25.0, y))
	for m: MultiMeshInstance3D in young: m.visibility_range_end = y + wide; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if b > 140.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for t in tree_nodes:
		var m: MultiMeshInstance3D = t[0]
		if t[1] == 0: m.visibility_range_end = a + wide
		elif t[1] == 1: m.visibility_range_begin = maxf(a - 12.0 - wide, 0.0); m.visibility_range_end = b + wide; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if b > 130.0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif t[1] == 2: m.visibility_range_begin = b - 28.0 - wide
		else: m.visibility_range_begin = b + wide + t[2]

# --- trees ---------------------------------------------------------------------
## a bough as it is seen from close by: a spray whose two sides hang down from its middle, and smaller ones along it, each leaning its own way.
## One flat card was enough from thirty metres, but beside the camera it was a green sheet.
func _bough(st: SurfaceTool, r: RandomNumberGenerator, o: Vector3, dir: Vector3, side: Vector3, l: float, droop: float, k: float) -> void:
	var line := func(f: float) -> Vector3: return o + (dir + Vector3(0, droop * lerpf(1.1, 1.0, f) - .08 * f * f, 0)) * l * f
	_spray(st, r, o, line.call(.5), line.call(1.0), side, l * .34, .26, .12, 1.0, k)
	var n := 5 if l > 1.6 else 3 if l > .8 else 0
	for i in n:
		var f := lerpf(.24, .78, (i + r.randf() * .6) / n); var hand := -1.0 if i % 2 else 1.0; var at: Vector3 = line.call(f); var m := l * lerpf(.56, .36, f) * r.randf_range(.85, 1.15)
		var go := (dir * r.randf_range(.65, 1.0) + side * hand * r.randf_range(.55, .95) + Vector3(0, droop + r.randf_range(-.34, .12), 0)).normalized()
		var s2 := go.cross(Vector3.UP).normalized().rotated(go, r.randf_range(-.6, .6))
		_spray(st, r, at, at + go * m * .5 + Vector3(0, .03 * m, 0), at + go * m - Vector3(0, .10 * m, 0), s2, m * .40, .22, lerpf(.25, .6, f), 1.0, k, false)
## one picture of a twig, bent along its length and folded along its middle
func _spray(st: SurfaceTool, r: RandomNumberGenerator, o: Vector3, mid: Vector3, end: Vector3, side: Vector3, hw: float, hang: float, dark: float, light: float, k: float, whole := true) -> void:
	var cu := float(r.randi() % 3) / 3.0; var up := side.cross(end - o).normalized(); if up.y < 0.0: up = -up
	var rows := [o, mid, end] if whole else [o, end]; var last := rows.size() - 1
	for i in last: for h in [-1.0, 1.0]:
		var q := []
		for c in [[i, 0.0], [i, h], [i + 1, h], [i + 1, 0.0]]:
			var x: float = c[1]; var v: float = 1.0 - c[0] / float(last); var p: Vector3 = rows[c[0]] + side * hw * x - up * hw * hang * absf(x)
			var sh := lerpf(light, dark, v) * (1.0 if x != 0.0 else .86)
			# round like the whole crown, and a little like the spray itself: its two halves take the light differently
			var nn := (Vector3(p.x, 0, p.z).normalized() * .55 + Vector3(0, .55, 0) + up * .55 + side * x * .45).normalized()
			q.append([p, Vector2(cu + (x * .5 + .5) / 3.0, v * .985), Color(sh * lerpf(.72, 1.0, k), 1.0 - v, 0), nn])
		for t in ([0, 1, 2, 0, 2, 3] if h > 0.0 else [0, 2, 1, 0, 3, 2]): st.set_uv(q[t][1]); st.set_color(q[t][2]); st.set_normal(q[t][3]); st.add_vertex(q[t][0])
func _fir(sd: int, h: float, whorls: int, per: int, cards: ShaderMaterial, bark: ShaderMaterial, fine := false) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = sd
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in whorls:
		var k := (i + r.randf() * .5) / whorls; var y := h * lerpf(.21, .97, pow(k, .92))
		var ln := h * .27 * pow(1.0 - k, .72) + h * .035; var cnt := maxi(3, int(round(per * lerpf(1.0, .55, k))))
		var off := r.randf() * TAU
		for j in cnt:
			var a := off + TAU * j / cnt + r.randf_range(-.25, .25)
			var l := ln * r.randf_range(.78, 1.12); var dir := Vector3(cos(a), 0, sin(a)); var side := Vector3(-dir.z, 0, dir.x).rotated(dir, r.randf_range(-.45, .45))
			var droop := lerpf(-.34, .55, k) + r.randf_range(-.1, .1); var o := Vector3(0, y, 0)
			var mid := o + (dir + Vector3(0, droop * .6, 0)) * l * .5; var end := o + (dir + Vector3(0, droop - .08, 0)) * l
			if fine: _bough(st, r, o, dir, side, l, droop, k); continue
			var hw := l * .42; var cu := float(r.randi() % 3) / 3.0
			var pts := [o - side * hw, o + side * hw, mid + side * hw, mid - side * hw, end + side * hw, end - side * hw]
			var vv := [1.0, 1.0, .5, .5, 0.0, 0.0]; var uu := [0.0, 1.0, 1.0, 0.0, 1.0, 0.0]; var sh := [.12, .12, .62, .62, 1.0, 1.0]
			for t in [0, 1, 2, 0, 2, 3, 3, 2, 4, 3, 4, 5]:
				var p: Vector3 = pts[t]
				st.set_uv(Vector2(cu + uu[t] / 3.0, vv[t] * .985)); st.set_color(Color(sh[t] * lerpf(.72, 1.0, k), 1.0 - vv[t], 0))
				st.set_normal((Vector3(p.x, 0, p.z).normalized() * .75 + Vector3(0, .75, 0) + dir * .1).normalized()); st.add_vertex(p)
	st.set_material(cards); st.index()
	var mesh := st.commit(); if Game.has("count"): print("fir ", sd, " boughs ", whorls * per, " triangles ", mesh.surface_get_array_index_len(0) / 3)
	st = SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# height, thickness, how far the roots spread: the foot goes down into the ground, so it also meets a slope
	var n := 12 if whorls > 20 else 6; var rings := [[-1.9, 2.0, .5], [0.0, 1.75, .34], [.45, 1.35, .18], [1.3, 1.08, .06], [h * .3, .74, 0.0], [h * .62, .42, 0.0], [h * .97, .07, 0.0]]
	for s in rings.size() - 1:
		for i in n:
			var q := []
			for c in [[s, i], [s, i + 1], [s + 1, i + 1], [s + 1, i]]:
				var g: Array = rings[c[0]]; var a2: float = TAU * c[1] / n; var rad: float = h * .0165 * g[1] * (1.0 + g[2] * cos(a2 * 4.0 + sd)); var out := Vector3(cos(a2), .25 * g[2], sin(a2)).normalized()
				q.append([Vector3(cos(a2) * rad, g[0], sin(a2) * rad), out, Vector2(float(c[1]) / n, g[0])])
			for t in [0, 2, 1, 0, 3, 2]: st.set_normal(q[t][1]); st.set_uv(q[t][2]); st.set_color(Color.WHITE); st.add_vertex(q[t][0])
	st.index(); st.generate_tangents(); st.set_material(bark); st.commit(mesh)
	return mesh

## a low spreading bush of the same twigs, about 1.2 metres high and 3 wide
func _bush(sd: int, cards: ShaderMaterial) -> ArrayMesh:
	var r := RandomNumberGenerator.new(); r.seed = sd; var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 30
	for i in n:
		var k := (i + .5) / n; var a := i * 2.39996 + r.randf_range(-.3, .3); var rise := lerpf(.06, 1.25, pow(k, 1.3)) + r.randf_range(-.08, .08); var l := lerpf(1.55, 1.0, k) * r.randf_range(.8, 1.15)
		var flat_ := Vector3(cos(a), 0, sin(a)); var dir := (flat_ * cos(rise) + Vector3.UP * sin(rise)); var side := flat_.cross(Vector3.UP).rotated(flat_, r.randf_range(-.5, .5)); var o := flat_ * r.randf_range(0.0, .35) + Vector3(0, r.randf_range(-.05, .12), 0)
		var mid := o + dir * l * .5 + Vector3.UP * .10; var end := o + dir * l - Vector3.UP * .08; var hw := l * .40; var cu := float(r.randi() % 3) / 3.0
		var pts := [o - side * hw, o + side * hw, mid + side * hw, mid - side * hw, end + side * hw, end - side * hw]; var vv := [1.0, 1.0, .5, .5, 0.0, 0.0]; var uu := [0.0, 1.0, 1.0, 0.0, 1.0, 0.0]; var sh := [.15, .15, .6, .6, 1.0, 1.0]
		for t in [0, 1, 2, 0, 2, 3, 3, 2, 4, 3, 4, 5]:
			var p: Vector3 = pts[t]; st.set_uv(Vector2(cu + uu[t] / 3.0, vv[t] * .985)); st.set_color(Color(sh[t] * lerpf(.7, 1.0, k), (1.0 - vv[t]) * .4, 0)); st.set_normal((p + Vector3(0, .5, 0)).normalized()); st.add_vertex(p)
	st.set_material(cards); st.index(); return st.commit()

func _cross(h: float, mat: ShaderMaterial, idx: int) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var hw := h * .36
	for i in 3:
		var a := PI * i / 3.0; var s := Vector3(cos(a), 0, sin(a))
		for t in [[-1, 0], [1, 0], [1, 1], [-1, 0], [1, 1], [-1, 1]]:
			st.set_uv(Vector2((idx + .5 + t[0] * .5) / 3.0, 1.0 - t[1])); st.set_color(Color(.55 + t[1] * .45, 0, 0))
			st.set_normal((s * t[0] * .7 + Vector3(0, .7, 0)).normalized()); st.add_vertex(s * t[0] * hw + Vector3(0, t[1] * h * 1.02 - .3, 0))
	st.set_material(mat); return st.commit()

func _card_mat(h: float, a: String, nrm: String, flat_card: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/tree.gdshader")
	m.set_shader_parameter("card_a", load(a)); m.set_shader_parameter("card_n", load(nrm)); m.set_shader_parameter("height", h); m.set_shader_parameter("flat_card", 1.0 if flat_card else 0.0)
	return m

func tree_meshes(lod: int) -> Array:
	var out := []
	for i in 3:
		var h: float = tree_h[i]
		var bark := ShaderMaterial.new(); bark.shader = load("res://shaders/bark.gdshader"); bark.set_shader_parameter("height", h); bark.set_shader_parameter("bark_a", load("res://assets/tex/bark_a.jpg")); bark.set_shader_parameter("bark_n", load("res://assets/tex/bark_n.jpg")); bark.set_shader_parameter("ground_a", load("res://assets/tex/ground_a.webp"))
		var cards := _card_mat(h, "res://assets/tex/fir_a.webp", "res://assets/tex/fir_n.webp", false)
		if lod == 0: out.append(_fir(40 + i, h, [21, 18, 24][i], [7, 8, 6][i], cards, bark, true))
		elif lod == 1: out.append(_fir(40 + i, h, [17, 15, 19][i], [6, 6, 5][i], cards, bark))
		else: out.append(_cross(h, _card_mat(h, "res://assets/tex/firfar_a.png", "res://assets/tex/firfar_n.png", true), i))
	return out

## where no tree or big stone may stand: under the giants' feet and along the timed runs
var open_ground: PackedByteArray = []
func _clear() -> void:
	open_ground.resize(400 * 400)
	for id in w.routes: _sweep(w.routes[id].map(func(q): return Vector2(q[0], q[2])), 37.0, true)
	for r in Story.RUNS: _sweep(r[1].map(func(q): return Vector2(q[0], q[1])), 11.0, false)
func _sweep(pts: Array, r: float, ring: bool) -> void:
	for i in pts.size() - (0 if ring else 1):
		var a: Vector2 = pts[i]; var b: Vector2 = pts[(i + 1) % pts.size()]; var n := int(ceil(a.distance_to(b) / 6.0))
		for k in n:
			var p := a.lerp(b, float(k) / n); var c := int(ceil(r / 8.0))
			for dx in range(-c, c + 1): for dz in range(-c, c + 1): if (dx * dx + dz * dz) * 64.0 <= r * r: open_ground[clampi(int(p.x / 8.0) + 200 + dx, 0, 399) + 400 * clampi(int(p.y / 8.0) + 200 + dz, 0, 399)] = 1
## places where something was built: x, z, how far around them nothing grows or lies
var built: PackedVector3Array = []
func _built() -> void:
	built.append(Vector3(Life.VILLAGE.x, Life.VILLAGE.y, 29.0))
	for i in Story.STONES.size(): var q := Valley.stone_spot(w, i); built.append(Vector3(q.x, q.z, 6.0))
	for q in Yard.BOARDS: built.append(Vector3(q[0], q[1], 8.0)); built.append(Vector3(q[2], q[3], 5.0))
	for q in Yard.LINES: for i in q[1].size() - 1:
		for k in 12: var a := Vector2(q[1][i][0], q[1][i][1]).lerp(Vector2(q[1][i + 1][0], q[1][i + 1][1]), k / 11.0); built.append(Vector3(a.x, a.y, 9.0))
func is_built(x: float, z: float, more := 0.0) -> bool:
	for q in built: var dx := q.x - x; var dz := q.y - z; var r := q.z + more; if dx * dx + dz * dz < r * r: return true
	return false
## trees and big stones that would stand in a giant's way, asleep or walking: found by tests/trees.gd --fell
var felled: PackedVector2Array = []
var stood: PackedVector3Array = []      # and where they were: a sleeping giant still lies the way it did round them
func _felled() -> void:
	if FileAccess.file_exists(World.DIR + "felled.json"): for q in JSON.parse_string(FileAccess.get_file_as_string(World.DIR + "felled.json")): felled.append(Vector2(q[0], q[1]))
	felled.sort()
func is_felled(x: float, z: float) -> bool:
	var i := felled.bsearch(Vector2(x - 1.0, -INF))
	while i < felled.size() and felled[i].x < x + 1.0:
		if absf(felled[i].y - z) < 1.0: return true
		i += 1
	return false
func is_open(x: float, z: float) -> bool: return open_ground[clampi(int(x / 8.0) + 200, 0, 399) + 400 * clampi(int(z / 8.0) + 200, 0, 399)] == 1

var leaf := PackedByteArray()
## how thick the wood is over a place, 0 to 1
func canopy(x: float, z: float) -> float: return minf(leaf[clampi(int(x / 8.0) + 200, 0, 399) + 400 * clampi(int(z / 8.0) + 200, 0, 399)] / 6.0, 1.0) if leaf.size() else 0.0

func _trees() -> void:
	_clear(); _built(); _felled(); var gone := 0
	var lods := [tree_meshes(0), tree_meshes(1)]
	if ResourceLoader.exists("res://assets/tex/firfar_a.png"): lods.append(tree_meshes(2))
	for l in lods.size(): for q: ArrayMesh in lods[l]: for i in q.get_surface_count(): tree_mats[l].append(q.surface_get_material(i)); (q.surface_get_material(i) as ShaderMaterial).set_shader_parameter("height_map", w.height_tex)
	var gl := FastNoiseLite.new(); gl.seed = 5; gl.frequency = .016; gl.fractal_octaves = 2; leaf.resize(160000)
	var cells := {}; var sp := 7.6; var cnt := int(3000.0 / sp); var total := 0
	for j in cnt:
		for i in cnt:
			var x := (i - cnt * .5 + rng.randf_range(-.46, .46)) * sp; var z := (j - cnt * .5 + rng.randf_range(-.46, .46)) * sp
			var k := rng.randf(); var c := w.control(x, z)
			var lone := .012 if c.r < .05 and c.a < .3 else 0.0
			var glade := smoothstep(-.42, .1, gl.get_noise_2d(x, z))      # the wood opens into glades here and there
			if k > c.b * .70 * glade + lone: continue
			var y := w.height(x, z)
			if y < w.water_y + 3.0 or y > 330.0 or w.normal(x, z).y < .74 or is_open(x, z): continue
			var s := rng.randf_range(.55, 1.2) * (1.0 if c.b > .5 else .8)
			var b := Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s * rng.randf_range(.9, 1.1), s, s * rng.randf_range(.9, 1.1)))
			b = Basis(Vector3(1, 0, 0), rng.randf_range(-.04, .04)) * b
			var key := Vector2i(int(floor(x / CELL)), int(floor(z / CELL))); var v := rng.randi() % 3
			if is_felled(x, z): stood.append(Vector3(x, z, s)); gone += 1; continue
			if is_built(x, z): gone += 1; continue      # after the dice, so that every other tree stays where it was
			if not cells.has(key): cells[key] = [[], [], []]
			cells[key][v].append(Transform3D(b, Vector3(x, y, z)))
			tree_spots.append(Vector3(x, z, s)); total += 1
			for ox in [-1, 0, 1]:
				for oz in [-1, 0, 1]: leaf[clampi(int(x / 8.0) + 200 + ox, 0, 399) + 400 * clampi(int(z / 8.0) + 200 + oz, 0, 399)] += 1
	var ranges := [[0.0, 75.0], [75.0, 210.0], [210.0, 0.0]] if lods.size() == 3 else [[0.0, 75.0], [75.0, 0.0]]
	var blocks := {}
	for key in cells:
		for v in 3:
			var list: Array = cells[key][v]
			if list.is_empty(): continue
			var fit := 0.0
			for l in lods.size():
				var mi := _multi(lods[l][v], list, ranges[l], l < 2); tree_nodes.append([mi, l])
				if l == 1: var c := mi.position + mi.get_aabb().get_center(); for t: Transform3D in list: fit = maxf(fit, c.distance_to(t.origin + Vector3(0, tree_h[v] * .5, 0)))
				wide = maxf(wide if tree_nodes.size() > 3 else 0.0, fit + 2.0)
				if l < 2: continue
				var bk := Vector3i(key.x >> 2, v, key.y >> 2)
				if not blocks.has(bk): blocks[bk] = [[], []]
				blocks[bk][0].append(mi); blocks[bk][1].append_array(list)
	# far away sixteen cells of trees are drawn as one: a thousand draws less
	for bk in blocks:
		var far := _multi(lods[2][bk.y], blocks[bk][1], [ranges[2][0] + 200.0, 0.0], false); var o := far.position + far.get_aabb().get_center(); var room := 0.0
		for mi in blocks[bk][0]: room = maxf(room, o.distance_to(mi.position + mi.get_aabb().get_center())); mi.visibility_parent = mi.get_path_to(far)
		tree_nodes.append([far, 3, room + 1.0])
	_wood()
	_young(lods[1])
	tree_reach(75.0, 210.0)
	if Game.testing: print("a cell reaches ", wide); print("trees ", total, " (", gone, " stood where something is built) in ", cells.size(), " cells")

## a picture of the woods from above, a dot for every metre and a half: how high the branches reach there. The ground is darker below them
func _wood() -> void:
	const N := 2048; const M := 1.5; var d := PackedByteArray(); d.resize(N * N); var t0 := Time.get_ticks_msec()
	for t in tree_spots:
		var cx := t.x / M + N * .5 - .5; var cz := t.y / M + N * .5 - .5; var r := (5.4 * t.z + .6) / M; var top := 18.5 * t.z / 26.0 * 255.0
		for j in range(maxi(int(ceil(cz - r)), 0), mini(int(cz + r), N - 1) + 1):
			for i in range(maxi(int(ceil(cx - r)), 0), mini(int(cx + r), N - 1) + 1):
				var v := int(top * (1.0 - sqrt((i - cx) * (i - cx) + (j - cz) * (j - cz)) / r)); if v > d[j * N + i]: d[j * N + i] = v
	var img := Image.create_from_data(N, N, false, Image.FORMAT_R8, d); img.generate_mipmaps()
	var tx := ImageTexture.create_from_image(img); w.mats[0].set_shader_parameter("wood_map", tx); for l in tree_mats: for m in l: m.set_shader_parameter("wood_map", tx)
	if Game.testing: print("the woods from above: ", Time.get_ticks_msec() - t0, " ms")

## between the grass and the grown trees: young firs along the edge of the woods, and low spreading ones in groups on the open meadow. Nothing solid
var young := []
var young_mats: Array[ShaderMaterial] = []
func _young(ms: Array) -> void:
	var r := RandomNumberGenerator.new(); r.seed = 77      # its own dice, or every stone after it would lie elsewhere
	var gl := FastNoiseLite.new(); gl.seed = 21; gl.frequency = .013; gl.fractal_octaves = 2; var meshes := []
	for q: ArrayMesh in ms:
		var c: ArrayMesh = q.duplicate()
		for i in c.get_surface_count(): var mt: ShaderMaterial = q.surface_get_material(i).duplicate(); c.surface_set_material(i, mt); young_mats.append(mt)
		meshes.append(c)
	for i in 3: var bm := (ms[i] as ArrayMesh).surface_get_material(0).duplicate() as ShaderMaterial; bm.set_shader_parameter("height", 6.0); young_mats.append(bm); meshes.append(_bush(60 + i, bm))
	var cells := {}; var sp := 7.0; var cnt := int(2700.0 / sp); var n := 0
	for j in cnt:
		for i in cnt:
			var x := (i - cnt * .5 + r.randf_range(-.5, .5)) * sp; var z := (j - cnt * .5 + r.randf_range(-.5, .5)) * sp; var k := r.randf(); var a := r.randf(); var turn := r.randf() * TAU; var v := r.randi() % 3
			if k > .34: continue
			var can := canopy(x, z); var low := can <= 0.0
			if k > (.30 * smoothstep(.12, .42, gl.get_noise_2d(x, z)) if low else .34 * (1.0 - can)): continue
			var c := w.control(x, z)
			if c.r > .05 or c.a > .6 or is_open(x, z) or is_built(x, z): continue
			var y := w.height(x, z)
			if y < w.water_y + 4.0 or y > 260.0 or w.normal(x, z).y < .80: continue
			var s := lerpf(.07, .26, a * a); var b := Basis(Vector3.UP, turn).scaled(Vector3.ONE * s)
			if low:
				s = lerpf(.5, 1.5, a * a); v += 3; b = Basis(Quaternion(Vector3.UP, w.normal(x, z))) * Basis(Vector3.UP, turn).scaled(Vector3(s, s * lerpf(.75, 1.15, k / .3), s))
			var key := Vector2i(int(floor(x / CELL)), int(floor(z / CELL)))
			if not cells.has(key): cells[key] = [[], [], [], [], [], []]
			cells[key][v].append(Transform3D(b, Vector3(x, y, z))); n += 1
	for key in cells: for v in 6: if cells[key][v].size(): young.append(_multi(meshes[v], cells[key][v], [0.0, 150.0], true))
	if Game.testing: print("young trees ", n)

func _multi(mesh: Mesh, list: Array, rg: Array, shadows: bool, mat: Material = null) -> MultiMeshInstance3D:
	# keep every cell near the origin of its own node, so its distance is measured from its middle
	var mid := Vector3.ZERO
	for t in list: mid += t.origin
	mid /= list.size()
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = mesh; mm.instance_count = list.size()
	for i in list.size(): mm.set_instance_transform(i, Transform3D(list[i].basis, list[i].origin - mid))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = mid
	if mat: mi.material_override = mat
	mi.visibility_range_begin = rg[0]; mi.visibility_range_end = rg[1]
	mi.visibility_range_begin_margin = 0.0; mi.visibility_range_end_margin = 0.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("rg", rg); add_child(mi)
	return mi

func _solid_trunks() -> void:
	var shape := CylinderShape3D.new(); shape.radius = .34; shape.height = 12.0
	var bodies := {}
	for t in tree_spots:
		var key := Vector2i(int(floor(t.x / 256.0)), int(floor(t.y / 256.0)))
		if not bodies.has(key):
			var b := StaticBody3D.new(); b.collision_layer = Player.L_TREE; bodies[key] = b
		PhysicsServer3D.body_add_shape(bodies[key].get_rid(), shape.get_rid(), Transform3D(Basis.IDENTITY, Vector3(t.x, w.height(t.x, t.y) + 5.0, t.y)))
	for k in bodies: add_child(bodies[k])      # last, or it is worked out anew for every tree
	set_meta("trunk", shape)

# --- stones, ferns, dead wood ----------------------------------------------------
func _meshes_in(path: String) -> Array:
	var root: Node = load(path).instantiate(); var out := []
	for c in root.find_children("*", "MeshInstance3D", true, false): out.append(c.mesh)
	root.queue_free(); return out

func rock_mat(mesh: Mesh, grey: float, moss: float, tint := Color.WHITE) -> ShaderMaterial:
	var o: StandardMaterial3D = mesh.surface_get_material(0); var m := ShaderMaterial.new(); m.shader = load("res://shaders/rock.gdshader")
	m.set_shader_parameter("tex_a", o.albedo_texture); m.set_shader_parameter("tex_n", o.normal_texture); m.set_shader_parameter("tex_r", o.roughness_texture)
	m.set_shader_parameter("grain", load("res://assets/tex/ground_a.webp")); m.set_shader_parameter("grey", grey); m.set_shader_parameter("moss", moss); m.set_shader_parameter("tint", tint); m.set_shader_parameter("height_map", w.height_tex); return m

func _stones() -> void:
	var M := "res://assets/models/"
	beds_of.seed = 9; beds_of.frequency = .022; beds_of.fractal_octaves = 2; var rocks := {}; var root: Node = load(M + "crags.glb").instantiate(); for c in root.find_children("crag_*", "MeshInstance3D", true, false): rocks[str(c.name)] = c.mesh
	root.free(); var skin := ShaderMaterial.new(); skin.shader = load("res://shaders/crag.gdshader"); skin.set_shader_parameter("tex_a", load("res://assets/tex/ground_a.webp")); skin.set_shader_parameter("tex_n", load("res://assets/tex/ground_n.webp")); skin.set_shader_parameter("height_map", w.height_tex)
	# file, spacing, smallest, largest, seen to, solid, where (0 open ground, 1 slopes, 2 forest floor), chance, grey, moss, sunk
	for k in [["boulders", 46.0, .8, 2.7, 420.0, true, 0, .34, .75, .5, .22], ["stones", 34.0, .4, 1.7, 300.0, true, 0, .3, .5, .7, .2], ["rock_moss_set_01", 15.0, .35, 1.1, 170.0, false, 0, .28, .3, .3, .3],
			["crags", 74.0, .8, 2.3, 900.0, true, 1, .8, .7, .6, .3], ["crags", 58.0, .8, 2.4, 800.0, true, 1, .7, .8, .6, .3], ["dead_tree_trunk_02", 24.0, .8, 1.7, 160.0, false, 2, .35, .2, .55, .33], ["fern_02", 3.4, 1.4, 2.8, 46.0, false, 2, .5, 0.0, 0.0, .02]]:
		var own: bool = k[0] in ["crags", "stones", "boulders"]; var ms := []; var names := []      # our own stones are all in one file
		if own: for m in rocks: if m.begins_with("crag_s") == (k[0] != "crags"): ms.append(rocks[m]); names.append(m)
		if not own: ms = _meshes_in(M + k[0] + ".glb"); names = [k[0]] if k[5] else range(ms.size()).map(func(i): return "%s_%d" % [k[0], i])
		var cells := {}; var sp: float = k[1]; var cnt := int(2700.0 / sp); var solid := []
		if k[0] == "fern_02": cnt = int(2500.0 / sp)
		var fern: bool = k[0] == "fern_02"; var woods := PackedByteArray(); var bw := cnt / 4 + 1
		if fern:      # half a million places to ask about, most of them in the open: look at blocks of sixteen first
			woods.resize(bw * bw)
			for j in bw: for i in bw: woods[j * bw + i] = 1 if maxf(w.control((i * 4 + 1 - cnt * .5) * sp, (j * 4 + 1 - cnt * .5) * sp).b, w.control((i * 4 + 3 - cnt * .5) * sp, (j * 4 + 3 - cnt * .5) * sp).b) > .3 else 0
		for j in cnt:
			for i in cnt:
				if fern and woods[j / 4 * bw + i / 4] == 0 or rng.randf() > k[7]: continue
				var x := (i - cnt * .5 + rng.randf_range(-.48, .48)) * sp; var z := (j - cnt * .5 + rng.randf_range(-.48, .48)) * sp
				var c := w.control(x, z)
				if c.r > .06 or (k[5] and is_open(x, z)): continue
				if k[6] == 2 and c.b < .5: continue
				var nn := w.normal(x, z)
				if k[6] == 1 and (nn.y > .84 or nn.y < .45): continue
				if k[6] == 0 and nn.y < .8: continue
				var y := w.height(x, z); var s := lerpf(k[2], k[3], pow(rng.randf(), 2.2))
				var up := Vector3.UP.lerp(nn, .75).normalized(); var side := up.cross(Vector3(cos(rng.randf() * TAU), 0, sin(rng.randf() * TAU))).normalized()
				var b := Basis(side, up, side.cross(up)).scaled(Vector3.ONE * s)
				var key := Vector2i(int(floor(x / CELL)), int(floor(z / CELL))); var v := rng.randi() % ms.size()
				if k[5] and (is_open(x + 5.5 * s, z) or is_open(x - 5.5 * s, z) or is_open(x, z + 5.5 * s) or is_open(x, z - 5.5 * s)) and k[0] == "crags": continue      # all of it off the roads and out of the giants' way
				if not cells.has(key): cells[key] = {}
				if not cells[key].has(v): cells[key][v] = []
				var tf := Transform3D(b, Vector3(x, y, z) - up * s * k[10] * 1.5); var low: bool = not k[5] and not fern      # small stones and fallen trunks: solid too, all but the smallest, and none where giants and runs go
				if low and is_open(x, z) or not fern and (is_built(x, z, s) or is_felled(x, z)): continue
				cells[key][v].append(tf); if not low or s > .85: solid.append([v, tf])
				if fern: for n in int(smoothstep(-.1, .45, beds_of.get_noise_2d(x, z)) * 3.9):      # where they like it they stand in beds
					var a := rng.randf() * TAU; var q := Vector3(cos(a), 0, sin(a)) * rng.randf_range(.9, 2.6); var cv := rng.randi() % ms.size(); q += Vector3(x, 0, z); if w.control(q.x, q.z).r > .06: continue
					q.y = w.height(q.x, q.z) - .03; if not cells[key].has(cv): cells[key][cv] = []
					cells[key][cv].append(Transform3D((b * Basis(Vector3.UP, a * 3.0)).scaled(Vector3.ONE * rng.randf_range(.75, 1.25)), q))
		if fern and Game.testing: print("ferns ", cells.values().reduce(func(a: int, c: Dictionary) -> int: return a + c.values().reduce(func(e: int, l: Array) -> int: return e + l.size(), 0), 0), " in ", cells.size(), " cells")
		var mats := []
		if own: skin = skin.duplicate()      # each kind with its own reach
		for m in ms: mats.append(_fern_mat(m) if fern else (skin if own else rock_mat(m, k[8], k[9])))
		for key in cells:
			for v in cells[key]: if cells[key][v].size(): stone_nodes.append([_multi(ms[v], cells[key][v], [0.0, k[4]], not fern, mats[v]), k[4], k[5], mats[v]])
		if not fern: _solid(names, ms, solid)

var beds_of := FastNoiseLite.new()
func _fern_mat(m: Mesh) -> ShaderMaterial:
	var o: StandardMaterial3D = m.surface_get_material(0); var f := ShaderMaterial.new(); f.shader = load("res://shaders/fern.gdshader")
	f.set_shader_parameter("tex_a", o.albedo_texture); f.set_shader_parameter("tex_n", o.normal_texture); return f
var stone_nodes := []
## how fine the stones are, and how far the small ones and the ferns are seen
func stone_detail(bias: float, far: float) -> void:
	for q in stone_nodes: var r: float = q[1] if q[2] else q[1] * far; q[0].lod_bias = bias; q[0].visibility_range_end = r + CELL * .72; q[3].set_shader_parameter("reach", r)      # a group stays as long as one of it may be seen

func _solid(names: Array, ms: Array, list: Array) -> void:
	var shapes := []
	for i in ms.size():
		var f := "res://assets/world/%s.solid" % names[mini(i, names.size() - 1)]       # from tools/bake_stones.gd
		if not FileAccess.file_exists(f): shapes.append(ms[i].create_convex_shape(true, true)); continue
		var pts := FileAccess.get_file_as_bytes(f).to_vector3_array()
		if names[0].begins_with("crag"): var t := ConcavePolygonShape3D.new(); t.set_faces(pts); shapes.append(t)
		else: var s := ConvexPolygonShape3D.new(); s.points = pts; shapes.append(s)
	var body := StaticBody3D.new(); body.collision_layer = 1
	for it in list:
		var t: Transform3D = it[1]
		PhysicsServer3D.body_add_shape(body.get_rid(), shapes[it[0]].get_rid(), t)
	add_child(body); body.set_meta("shapes", shapes)
