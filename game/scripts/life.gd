class_name Life
extends Node3D
## Small life that comes back with each giant. Marrow: ducks, frogs and reeds at the lake. Thresher: seed beetles, flowers, butterflies, and mushrooms in the woods.
## Heron: birds. Wether: bell sheep. Widow: lights, smoke and fireflies in the keepers' village.
## Nearly all of it moves in shaders/life.gdshader. Here: where it stands, how much has come back, the sheep nearest Burr, and splashes.

const VILLAGE := Vector2(-240, 888)
const KINDS := {  # name: [giant, kind in the shader, seen to, shadows]
	"duck": ["marrow", 0, 170.0, true], "frog": ["marrow", 1, 60.0, false], "reed": ["marrow", 2, 110.0, false],
	"beetle": ["thresher", 3, 80.0, true], "flower_a": ["thresher", 4, 85.0, false], "flower_b": ["thresher", 4, 85.0, false], "flower_c": ["thresher", 4, 85.0, false], "fly": ["thresher", 7, 55.0, false], "caps": ["thresher", 8, 48.0, false],
	"bird": ["heron", 5, 0.0, false], "sheep": ["wether", 6, 200.0, true]}
const PAINTS := {
	"duck": ["2f6f78", "d9792b", "7a5b38", "2c5a45", "8a8a80", "c9a24b", "3a4a52", "e6dcc2"], "frog": ["5a8a3a", "c8702c", "8aa04a", "4f8f3c", "8a8a80", "c9a24b", "3c5a34", "e6dcc2"],
	"beetle": ["7a2f24", "b5442c", "8a5a2c", "33503a", "8a8a80", "c9a24b", "2c2a2c", "e6dcc2"], "bird": ["dcd6c4", "c4502e", "8aa0a8", "5a6a70", "a8a498", "b9c4c4", "3a4448", "efe9d8"],
	"fly": ["8a8a80", "d9792b", "6fa7b0", "4a5a50", "e6c04a", "c8503c", "2c2a2c", "e6dcc2"], "caps": ["d8ccae", "96382a", "b07a34", "8fb8a0", "7a4a30", "c4b088", "3a342c", "e6dcc2"],
	"sheep": ["cfc7b2", "a83a2a", "8a7a5c", "4a5a50", "9a927e", "c9a24b", "34302f", "e4dcc6"], "plant": ["6a8a3a", "d2503a", "e8e0c8", "4c6e2a", "9a8a5a", "e9b93c", "6a4a8a", "8c6cc0"]}
const FLOCKS := [[-250, 900, 52.0], [-120, 110, 58.0], [820, 60, 60.0], [120, -760, 70.0], [-900, 120, 62.0], [240, 1060, 66.0]]      # where the birds wheel, and how high
const HOMES := [[-72, 1044, 9], [-324, 948, 6]]             # where sheep graze, and how many
const HOUSES := [  # model, metres east and south of the well, which way its door looks (degrees; 0 = the well)
	["house_a", -14.5, -5.0, 8.0], ["house_b", 2.0, -16.0, -6.0], ["house_c", 14.5, -3.0, 12.0], ["house_a", 8.5, 14.0, -10.0], ["mill", -11.0, 12.5, 0.0]]

var main: Node
var mats := {}                    # name -> its materials
var alive := {}                   # giant -> 0..1
var cells := []                   # every MultiMesh
var frogs := {}                   # 16 m squares -> where frogs sit
var wetted := {}
var flocks := []
var finds := 0
var smoke: Array[GPUParticles3D] = []
var lamps: Array[OmniLight3D] = []
var homes := []                   # [model, where] of each house
var window_mat: ShaderMaterial
var fly_mat: ShaderMaterial
var wheel: Node3D
var centre := Vector3.ZERO
var tick := 0.0
var clock := 0.0
var shown_night := -1.0
var shown_lake := -1.0
var bell := 0.0
var r := RandomNumberGenerator.new()

func _init(m: Node) -> void: main = m; name = "Life"

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF; r.seed = 41
	for id in Game.ORDER: alive[id] = 1.0 if Game.is_awake(id) else 0.0
	_village(); _shore(); _fields(); _birds(); _sheep(); _fireflies(); _small()
	for id in alive: _come(id)
	_slow()

# --- making -------------------------------------------------------------------------
func _mat(n: String) -> Array:
	if mats.has(n): return mats[n]
	var k: Array = KINDS[n]; var c := PackedColorArray(); for h in PAINTS.get(n, PAINTS.plant): c.append(Color(h))
	var out := []
	for lit in [0.0, 1.0]:
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/life.gdshader"); m.set_shader_parameter("kind", k[1]); m.set_shader_parameter("paints", c); m.set_shader_parameter("height_map", Game.world.height_tex)
		m.set_shader_parameter("reach", k[2]); m.set_shader_parameter("lit", lit); m.set_shader_parameter("alive", alive[k[0]]); out.append(m)
	mats[n] = out; return out

## one MultiMesh: list of [Transform3D, Color(phase, and what the shader wants)]
func _many(n: String, list: Array, room: float, to := 0.0) -> MultiMeshInstance3D:
	if Props.meshes.is_empty(): Props._load()
	var mesh: Mesh = Props.meshes[n]; var mid := Vector3.ZERO; for q in list: mid += q[0].origin
	mid /= list.size(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = mesh; mm.instance_count = list.size(); var box := AABB()
	for i in list.size(): var t: Transform3D = list[i][0]; t.origin -= mid; mm.set_instance_transform(i, t); mm.set_instance_custom_data(i, list[i][1]); box = box.expand(t.origin)
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = mid; mi.custom_aabb = box.grow(room); mi.extra_cull_margin = 0.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if KINDS[n][3] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = to; var m := _mat(n)
	for s in mesh.get_surface_count(): mesh.surface_set_material(s, m[1] if s > 0 else m[0])
	mi.set_meta("giant", KINDS[n][0]); mi.visible = alive[KINDS[n][0]] > 0.0; add_child(mi); cells.append(mi); return mi

func _scatter(n: String, all: Array, size: float, room: float) -> void:
	var by := {}
	for q in all:
		var k := Vector2i(int(floor(q[0].origin.x / size)), int(floor(q[0].origin.z / size)))
		if not by.has(k): by[k] = []
		by[k].append(q)
	for k in by: _many(n, by[k], room, KINDS[n][2] + size * .75)

func _taken(x: float, z: float) -> bool:
	var w := Game.world
	return (w.flora != null and w.flora.is_open(x, z)) or Vector2(x, z).distance_to(VILLAGE) < 30.0

func _spin(x: float, y: float, z: float, s: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, y, z))
func _own(a := -1.0, b := -1.0, c := -1.0) -> Color: return Color(r.randf(), a if a >= 0.0 else r.randf(), b if b >= 0.0 else r.randf(), c if c >= 0.0 else r.randf())

## the edge of the full lake
func _shore() -> void:
	var w := Game.world; var ducks := []; var fr := []; var reeds := []
	for i in 230: for j in 290:
		var x := -930.0 + (i + r.randf()) * 6.0; var z := -640.0 + (j + r.randf()) * 6.0; var h := w.height(x, z)
		if h < 26.0 or h > 30.7 or w.normal(x, z).y < .9: continue
		if h > 29.0 and h < 30.35:
			var patch := sin(x * .021 + 1.3) + sin(z * .027) + sin((x + z) * .043)       # they stand in beds, not everywhere
			if patch > .35 and not _taken(x, z): for k in 3: var px := x + r.randf_range(-2.6, 2.6); var pz := z + r.randf_range(-2.6, 2.6); var ph := w.height(px, pz); if ph > 28.8 and ph < 30.5: reeds.append([_spin(px, ph - .05, pz, r.randf_range(.8, 1.25)), _own()])
			if h > 29.75 and r.randf() < .55 and not _taken(x, z):
				var n := w.normal(x, z); var f := Vector3(n.x, 0, n.z).normalized(); if f.length() < .5: continue
				var t := Transform3D(Basis.looking_at(f, Vector3.UP).scaled(Vector3.ONE * r.randf_range(1.1, 1.6)), Vector3(x, h, z)); fr.append([t, _own()])
				var k2 := Vector2i(int(floor(x / 16.0)), int(floor(z / 16.0))); if not frogs.has(k2): frogs[k2] = []
				frogs[k2].append([Vector3(x, h, z), f])
		elif h < 28.4 and r.randf() < .05:
			var way := r.randf(); for k in r.randi_range(2, 5): ducks.append([_spin(x + r.randf_range(-3, 3), 30.0, z + r.randf_range(-3, 3), r.randf_range(1.1, 1.45)), Color(r.randf(), r.randf(), way, 0)])
	_scatter("duck", ducks, 96.0, 11.0); _scatter("frog", fr, 64.0, 5.0); _scatter("reed", reeds, 64.0, 3.0)

## open ground: flowers in drifts, beetles between them
func _fields() -> void:
	var w := Game.world; var fl := {"flower_a": [], "flower_b": [], "flower_c": []}; var be := []; var names := fl.keys()
	for i in 520:
		var x := r.randf_range(-1300, 1100); var z := r.randf_range(-900, 1350)
		if i < 26: x = VILLAGE.x + r.randf_range(-150, 190); z = VILLAGE.y + r.randf_range(-130, 210)       # more of them where a journey begins
		var h := w.height(x, z)
		if h < 32.5 or h > 190.0 or w.normal(x, z).y < .92 or w.control(x, z).b > .35: continue
		var kind: String = names[r.randi() % 3]; var long := r.randf_range(7.0, 17.0); var a := r.randf() * TAU; var d := Vector2(cos(a), sin(a))
		drifts.append(Vector3(x, long, z))
		for k in int(long * 4.5):
			var u := (r.randf() + r.randf() - 1.0) * long; var v := (r.randf() + r.randf() - 1.0) * long * .38; var px := x + d.x * u - d.y * v; var pz := z + d.y * u + d.x * v; var c := w.control(px, pz)
			if c.r > .25 or _taken(px, pz) or w.normal(px, pz).y < .86: continue
			fl[kind if r.randf() < .86 else names[r.randi() % 3]].append([_spin(px, w.height(px, pz) - .03, pz, r.randf_range(.85, 1.45)), _own()])
		if i % 3 == 0 or i < 26:
			var way := r.randf(); if not _taken(x, z) and not _taken(x + 9, z) and not _taken(x - 9, z) and not _taken(x, z + 9) and not _taken(x, z - 9): for k in r.randi_range(2, 4): be.append([_spin(x + r.randf_range(-2, 2), h, z + r.randf_range(-2, 2), r.randf_range(.85, 1.25)), Color(r.randf(), r.randf(), way, 0)])
	for n in fl: _scatter(n, fl[n], 110.0, 2.0)
	_scatter("beetle", be, 96.0, 14.0)

var drifts := []                  # where flowers stand: x, how long, z
## the very small, made here: a butterfly of tin, 34 cm over its wings, and three mushrooms together
func _paint(st: SurfaceTool, part: float, layer: int, paint: int, ao := 1.0) -> void: st.set_uv(Vector2(part + .005, 0.0)); st.set_color(Color(ao, 0.0, (layer + .5) / 8.0, (paint + .5) / 16.0))
func _make_fly() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [1.0, -1.0]:
		for w in [[[.0, -.05], [.06, -.13], [.14, -.16], [.17, -.11], [.13, -.03], [.0, .01]], [[.0, .0], [.11, -.01], [.13, .05], [.09, .11], [.04, .12], [.0, .05]]]:      # fore wing and hind wing
			var mid := Vector2.ZERO; for p in w: mid += Vector2(p[0], p[1]) / w.size()
			for ring in [[1.0, 2, 6, 0.0], [.74, 0, 1, .003]]:      # a dark rim, and the colour on both faces of it
				for face in [1.0, -1.0] if ring[3] > 0.0 else [1.0]:
					for i in w.size():
						for c in [mid, Vector2(w[i][0], w[i][1]), Vector2(w[(i + 1) % w.size()][0], w[(i + 1) % w.size()][1])]:
							var q: Vector2 = mid + (c - mid) * ring[0]; _paint(st, 1.0 if side > 0.0 else 2.0, ring[1], ring[2]); st.set_normal(Vector3(0, face, 0)); st.add_vertex(Vector3(q.x * side, ring[3] * face, q.y))
	var along := [[-.11, .0], [-.085, .014], [-.02, .012], [.09, .006], [.11, .0]]
	for i in 4: for k in 5:
		var a := k * TAU / 5; var b := (k + 1) * TAU / 5; var l: Array = along[i]; var m: Array = along[i + 1]
		for q in [[l, a], [m, a], [m, b], [l, a], [m, b], [l, b]]: _paint(st, 0.0, 2, 6); var n := Vector3(cos(q[1]), sin(q[1]), 0); st.set_normal(n); st.add_vertex(n * q[0][1] + Vector3(0, 0, q[0][0]))
	return st.commit()
func _make_caps() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for c in [[0.0, 0.0, .24, .105, .0], [.15, .06, .15, .07, .25], [-.07, .14, .105, .052, -.2]]:      # where, how high, how wide, how it leans
		var h: float = c[2]; var w: float = c[3]; var foot := Vector3(c[0], -.03, c[1]); var top := foot + Vector3(c[4] * h * .6, h + .03, 0.0)
		#            along the stem, out, layer, paint, shade
		var rows := [[0.0, w * .26, 0, 0, .5], [.5, w * .17, 0, 0, .8], [1.0, w * .2, 0, 0, .5], [1.0 - w * .25 / h, w * .95, 0, 3, .7], [1.0 - w * .12 / h, w, 0, 1, .9], [1.0 + w * .35 / h, w * .78, 0, 1, 1.0], [1.0 + w * .62 / h, w * .4, 0, 1, 1.0], [1.0 + w * .7 / h, 0.0, 0, 1, 1.0]]
		var ns := []      # round, not faceted: each ring's normal is the middle of its neighbours'
		for i in rows.size(): var b: Array = rows[maxi(i - 1, 0)]; var e: Array = rows[mini(i + 1, rows.size() - 1)]; var n := Vector2((e[0] - b[0]) * h, b[1] - e[1]); ns.append(n.normalized() if i < rows.size() - 1 else Vector2(0, 1))
		for i in rows.size() - 1:
			var l: Array = rows[i]; var m: Array = rows[i + 1]; var flat := Vector2(.2, -1.0).normalized()
			for k in 11:
				for q in [[l, k, i], [m, k, i + 1], [m, k + 1, i + 1], [l, k, i], [m, k + 1, i + 1], [l, k + 1, i]]:
					var a: float = q[1] * TAU / 11; var o := Vector3(cos(a), 0, sin(a)); var up: Vector2 = flat if i == 2 else ns[q[2]]
					_paint(st, 0.0, 0, m[3], q[0][4]); st.set_normal(Vector3(o.x * up.x, up.y, o.z * up.x).normalized()); st.add_vertex(foot.lerp(top, q[0][0]) + o * q[0][1])
	return st.commit()

func _small() -> void:
	if Props.meshes.is_empty(): Props._load()
	Props.meshes.fly = _make_fly(); Props.meshes.caps = _make_caps(); var w := Game.world; var fl := []; var ca := []
	for i in drifts.size():      # over the flowers
		var d: Vector3 = drifts[i]; if i % 2 and i > 40: continue
		for k in r.randi_range(2, 5): var x := d.x + r.randf_range(-.5, .5) * d.y; var z := d.z + r.randf_range(-.5, .5) * d.y; if not _taken(x, z): fl.append([_spin(x, w.height(x, z), z, r.randf_range(.8, 1.25)), _own()])
	if w.flora: for t: Vector3 in w.flora.tree_spots:      # at the foot of a tree in the woods, one in four
		if r.randf() > .25 or w.control(t.x, t.y).b < .4: continue
		for k in r.randi_range(1, 3):
			var a := r.randf() * TAU; var far := r.randf_range(.75, 2.2); var x := t.x + cos(a) * far; var z := t.y + sin(a) * far
			if _taken(x, z) or w.control(x, z).r > .06 or w.normal(x, z).y < .8 or w.flora.is_built(x, z): continue
			ca.append([_spin(x, w.height(x, z), z, r.randf_range(.9, 1.9)), _own()])
		if r.randf() < .05: fl.append([_spin(t.x + 3.0, w.height(t.x + 3.0, t.y), t.y, r.randf_range(.8, 1.2)), _own()])
	if Game.testing: print("butterflies ", fl.size(), ", mushrooms ", ca.size())
	_scatter("fly", fl, 96.0, 7.0); _scatter("caps", ca, 64.0, 1.0)

func _birds() -> void:
	for q in FLOCKS:
		var o: Vector3 = main.ground(q[0], q[1], q[2]); var l := []; var g := r.randf()
		for i in 17: l.append([Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * r.randf_range(1.5, 2.1)), o + Vector3(0, r.randf_range(-7, 7), 0)), Color(r.randf(), r.randf(), g, r.randf())])
		_many("bird", l, 90.0, 1300.0)

func _fireflies() -> void:
	fly_mat = ShaderMaterial.new(); fly_mat.shader = load("res://shaders/firefly.gdshader"); var m := QuadMesh.new(); m.size = Vector2.ONE; m.material = fly_mat; var w := Game.world
	var spots := [[VILLAGE.x, VILLAGE.y, 26.0, 60]]; for q in HOMES: spots.append([q[0], q[1], 30.0, 34])
	for k in frogs: if r.randf() < .10: spots.append([k.x * 16.0 + 8.0, k.y * 16.0 + 8.0, 13.0, 16])
	for s in spots:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_custom_data = true; mm.mesh = m; mm.instance_count = s[3]; var o: Vector3 = main.ground(s[0], s[1])
		for i in s[3]: var a := r.randf() * TAU; var d: float = sqrt(r.randf()) * s[2]; var x: float = s[0] + cos(a) * d; var z: float = s[1] + sin(a) * d; mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, maxf(w.height(x, z), w.water_y) + r.randf_range(.5, 2.6), z) - o)); mm.set_instance_custom_data(i, _own())
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.position = o; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; mi.visibility_range_end = 90.0 + s[2]; mi.custom_aabb = AABB(Vector3(-s[2] - 4, -14, -s[2] - 4), Vector3(s[2] * 2 + 8, 32, s[2] * 2 + 8)); mi.set_meta("night", true); mi.visible = false; add_child(mi); cells.append(mi)

# --- the village -----------------------------------------------------------------------
func _village() -> void:
	centre = main.ground(VILLAGE.x, VILLAGE.y); window_mat = ShaderMaterial.new(); window_mat.shader = load("res://shaders/window.gdshader"); var mat := Props.hull_mat([Color("6d7f78"), Color("8a4a30"), Color("4f6a70"), Color("3f5a4c"), Color("a59a80"), Color("c8a04a"), Color("4a4a48"), Color("c9bd9f")], 2.6, .45)
	_stand("well", Transform3D(Basis(Vector3.UP, .5), centre), mat, 260.0)
	for i in HOUSES.size():
		var q: Array = HOUSES[i]; var at: Vector3 = main.ground(VILLAGE.x + q[1], VILLAGE.y + q[2]); var low := at.y; for k in 8: low = minf(low, Game.world.height(at.x + cos(k * TAU / 8) * 4.0, at.z + sin(k * TAU / 8) * 4.0))
		at.y = lerpf(at.y, low, .5); var f := Vector3(centre.x - at.x, 0, centre.z - at.z).normalized(); var t := Transform3D(Basis(Vector3.UP, atan2(f.x, f.z) + deg_to_rad(q[3])), at); _stand(q[0], t, mat, 900.0); homes.append([q[0], t])
		if q[0] == "mill": wheel = Props.make("mill_sails", null, mat); add_child(wheel); wheel.transform = t * Transform3D(Basis.IDENTITY, Vector3(0, 15.3, -1.15)); wheel.visibility_range_end = 900.0; _find(t * Vector3(0, 12.4, 0))
		else:
			var top: Vector3 = {"house_a": Vector3(1.7, 7.3, -2.7), "house_b": Vector3(-1.8, 10.5, -1.6), "house_c": Vector3(0, 8.4, 0)}[q[0]]
			var p := Fx.it._burst(26, 7.0, Fx.it.puff, Color(.66, .66, .70, .36), Vector2(.5, 2.6), Vector2(1.1, 1.7), 9.0, Vector3(.28, .10, .16), .12, false); p.one_shot = false; p.explosiveness = 0.0; p.emitting = false; p.preprocess = 6.0; p.visibility_aabb = AABB(Vector3(-6, -1, -6), Vector3(26, 20, 22)); p.visibility_range_end = 420.0; add_child(p); p.global_position = t * top; smoke.append(p)
			if q[0] == "house_b": _find(t * Vector3(0, 9.9, 1.4))
	for q in [[-5.0, -9.0], [9.5, -9.5], [3.5, 7.0], [-6.5, 5.0]]:
		var at: Vector3 = main.ground(VILLAGE.x + q[0], VILLAGE.y + q[1]); var t := Transform3D(Basis(Vector3.UP, atan2(q[1], -q[0])), at); _stand("lamp", t, mat, 220.0, false)
		var l := OmniLight3D.new(); l.light_color = Color(1.0, .62, .28); l.omni_range = 11.0; l.omni_attenuation = 1.3; l.light_energy = 0.0; l.visible = false; l.shadow_enabled = false; l.distance_fade_enabled = true; l.distance_fade_begin = 110.0; l.distance_fade_length = 30.0; add_child(l); l.global_position = t * Vector3(.5, 2.35, 0); lamps.append(l)
	for i in 34:       # a broken ring of fence, open where the ways come in
		var a := i * TAU / 34.0; if i % 9 in [0, 1] or i in [14, 15, 24]: continue
		var at: Vector3 = main.ground(VILLAGE.x + cos(a) * 23.5, VILLAGE.y + sin(a) * 23.5); var b: Vector3 = main.ground(VILLAGE.x + cos(a + .085) * 23.5, VILLAGE.y + sin(a + .085) * 23.5); var x := (b - at).normalized(); _stand("fence", Transform3D(Basis(x, Vector3.UP, x.cross(Vector3.UP).normalized()).orthonormalized(), at), mat, 170.0, false)

func _stand(n: String, t: Transform3D, mat: ShaderMaterial, far: float, solid := true) -> void:
	var m := Props.make(n, window_mat, mat); add_child(m); m.global_transform = t; m.visibility_range_end = far
	if solid: var b := StaticBody3D.new(); b.collision_layer = 1; add_child(b); b.global_transform = t; b.add_child(Props.solid(n))
	if Props.solids.has(n + "_rail"): var w := StaticBody3D.new(); w.collision_layer = Player.L_RAIL; add_child(w); w.global_transform = t; w.add_child(Props.solid(n + "_rail"))

## a lost spark on a roof
func _find(at: Vector3) -> void:
	var key := "village/%d" % finds; finds += 1
	if not key in Game.S.sparks: main.valley.sparks.append(main.make_spark(self, Transform3D(Basis.IDENTITY, at), key))

# --- sheep ------------------------------------------------------------------------------
func _sheep() -> void:
	for q in HOMES:
		var l := []; var beasts := []; var o: Vector3 = main.ground(q[0], q[1])
		for i in q[2]:
			var a: float = i * 2.4; var d := 3.0 + 2.6 * sqrt(i * 1.7); var at: Vector3 = main.ground(q[0] + cos(a) * d, q[1] + sin(a) * d); var s := r.randf_range(.92, 1.22) if i % 4 else .66
			beasts.append({at = at, yaw = r.randf() * TAU, v = 0.0, g = r.randf() * 6.0, down = 1.0, ph = r.randf(), s = s, to = at, wait = r.randf() * 6.0, up = 0.0}); l.append([Transform3D(Basis(Vector3.UP, beasts[-1].yaw).scaled(Vector3.ONE * s), at), Color(beasts[-1].ph, 0, 1, 0)])
		flocks.append({o = o, l = beasts, m = _many("sheep", l, 70.0, 260.0)})

func _herd(f: Dictionary, dt: float, p: Vector3, pv: float) -> void:
	var mm: MultiMesh = f.m.multimesh; var mid: Vector3 = f.m.position; var w := Game.world
	for i in f.l.size():
		var b: Dictionary = f.l[i]; var d := Vector2(b.at.x - p.x, b.at.z - p.z); var far := d.length(); var near: float = 7.5 + minf(pv * .45, 8.0) + b.ph * 2.5
		if absf(p.y - b.at.y) > 9.0: far = 99.0
		b.wait -= dt; var want := 0.0; var dir := Vector2(b.to.x - b.at.x, b.to.z - b.at.z)
		if far < near:              # out of Burr's way, and back towards the others when there is room
			var home := Vector2(f.o.x - b.at.x, f.o.z - b.at.z); dir = d.normalized() + home * .018 + Vector2(-d.y, d.x).normalized() * (.35 if b.ph > .5 else -.35); want = 3.4 + 3.6 * (1.0 - far / near); b.up = 2.2; b.to = b.at; b.wait = 2.0 + b.ph * 3.0
			if b.v < .4 and bell <= 0.0: bell = .5; Sound.play("gong", b.at, -20.0, 2.6 + b.ph * .5, 5.0)
		elif far < near + 9.0: b.up = maxf(b.up, .6)
		elif b.wait < 0.0:
			if dir.length() < .7: b.wait = 9.0 + r.randf() * 17.0; var go := Vector2(f.o.x - b.at.x, f.o.z - b.at.z).limit_length(7.0) * .7 + Vector2.from_angle(r.randf() * TAU) * r.randf_range(2.0, 6.0); b.to = b.at + Vector3(go.x, 0, go.y)      # a few steps, rather homewards
			else: want = .75
		b.up = maxf(0.0, b.up - dt)
		for j in f.l.size():
			if j == i: continue
			var e: Dictionary = f.l[j]; var gx: float = b.at.x - e.at.x; var gz: float = b.at.z - e.at.z; var gg := gx * gx + gz * gz
			if gg < 2.6: b.at.x += gx * dt * .9; b.at.z += gz * dt * .9
		b.v = move_toward(b.v, want, dt * (9.0 if want > 1.0 else 2.5))
		if b.v > .02:
			if dir.length() > .05: b.yaw = rotate_toward(b.yaw, atan2(-dir.x, -dir.y), dt * (6.5 if want > 1.0 else 1.6))
			var nx: float = b.at.x - sin(b.yaw) * b.v * dt; var nz: float = b.at.z - cos(b.yaw) * b.v * dt
			if w.normal(nx, nz).y > .8 and w.height(nx, nz) > w.water_y + .5: b.at.x = nx; b.at.z = nz
			elif want < 1.0: b.to = b.at      # no way on: grazes here
			b.g += b.v * dt * (3.1 if b.v > 1.5 else 4.6) / b.s
			if b.v > 2.0 and bell <= 0.0: bell = .28 + r.randf() * .3; Sound.play("gong", b.at, -25.0, 2.5 + b.ph * .7, 4.0)
		elif far < near + 9.0 and far > .5: b.yaw = rotate_toward(b.yaw, atan2(d.x, d.y), dt * .7)       # turns to look
		b.down = move_toward(b.down, 0.0 if b.up > 0.0 or b.v > .3 else 1.0, dt * (4.0 if b.up > 0.0 else 1.2)); b.at.y = w.height(b.at.x, b.at.z)
		var n := w.normal(b.at.x, b.at.z).lerp(Vector3.UP, .4).normalized(); var fw := Vector3(-sin(b.yaw), 0, -cos(b.yaw)); var x := fw.cross(n).normalized()
		mm.set_instance_transform(i, Transform3D(Basis(x, n, -n.cross(x)) * b.s, b.at - mid)); mm.set_instance_custom_data(i, Color(b.ph, b.g, b.down, clampf(b.v * (.9 if b.v < 1.5 else .3), 0.0, 1.0)))

# --- every frame, and four times a second ---------------------------------------------------
func _process(dt: float) -> void:
	clock += dt; tick -= dt; bell -= dt
	var p: Player = Game.player
	if p == null: return
	var o := p.global_position
	if tick <= 0.0: tick = .25; _slow()
	if wheel.visible and o.distance_squared_to(centre) < 160000.0: wheel.rotate_object_local(Vector3.BACK, dt * (.25 + main.weather.wind * 1.6))
	if alive.wether > 0.0: for f in flocks: if o.distance_squared_to(f.o) < 22500.0: _herd(f, minf(dt, .05), o, p.vel.length())

func _slow() -> void:
	for id in alive:
		if alive[id] < 1.0 and Game.is_awake(id) and (main.phase != "play" or not main.busy()): alive[id] = 1.0 if main.weather.fast else minf(alive[id] + .25 / 22.0, 1.0); _come(id)
	var w := Game.world
	if absf(w.lake_y - shown_lake) > .01: shown_lake = w.lake_y; for n in ["duck", "frog"]: for m in mats.get(n, []): m.set_shader_parameter("water", shown_lake)
	var night := clampf(float(main.weather.shown.get("stars", 0.0)), 0.0, 1.0)
	if absf(night - shown_night) > .008 or (alive.widow < 1.0 and alive.widow > 0.0):
		shown_night = night; for n in mats: for m in mats[n]: m.set_shader_parameter("night", night)
		var on: float = alive.widow * smoothstep(.15, .7, night); fly_mat.set_shader_parameter("on", on); window_mat.set_shader_parameter("colour", Color(.10, .13, .16).lerp(Color(1.0, .66, .30), smoothstep(0.0, .4, alive.widow))); window_mat.set_shader_parameter("power", .02 + alive.widow * .16 + on * 1.15)
		for l in lamps: l.visible = on > .01; l.light_energy = on * 5.0
		for c in cells: if c.has_meta("night"): c.visible = on > .01
	if Game.player == null or alive.marrow <= 0.0: return
	var o: Vector3 = Game.player.global_position
	if absf(o.y - shown_lake) > 5.0: return
	var k := Vector2i(int(floor(o.x / 16.0)), int(floor(o.z / 16.0)))
	for dx in [-1, 0, 1]: for dz in [-1, 0, 1]:
		for f in frogs.get(k + Vector2i(dx, dz), []):
			var d: float = f[0].distance_to(o)
			if d < 4.6 and not wetted.has(f):
				wetted[f] = true; var at: Vector3 = f[0] + f[1] * 3.4; at.y = shown_lake
				if Game.world.depth(at) > .1: Fx.burst("splash", at, Vector3.UP, .35); Sound.play("splash", at, -10.0, 1.7, 4.0)
			elif d > 9.0: wetted.erase(f)

func _come(id: String) -> void:
	for n in KINDS: if KINDS[n][0] == id: for m in mats.get(n, []): m.set_shader_parameter("alive", alive[id])
	for c in cells: if c.get_meta("giant", "") == id: c.visible = alive[id] > 0.0
	if id == "widow": for s in smoke: s.emitting = alive[id] > .3
