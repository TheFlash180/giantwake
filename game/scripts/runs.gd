class_name Runs
extends Node3D
## Runs against the clock. A line of hoops through the valley; your best run rides with you as a ghost.

var main: Node
var list := []                 # {name, pts, dirs, len}
var hoops := []                # the ones standing now
var on := -1
var next := 0
var t := 0.0
var count := 0.0
var rec: PackedFloat32Array = []
var ghost: PackedFloat32Array = []
var ghost_node: Node3D
var rivals: Rivals
var rival := {}                # the friend who rides along: {name, time, line}
var rival_node: Node3D
var rival_tag: Label3D
var start_nodes := []
var off_t := 0.0
var climb := ""                # timing a climb up a giant that is awake
var climb_t := 0.0

func _init(m: Node) -> void: main = m

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for r in Story.RUNS:
		var c := Curve3D.new(); var q: Array = r[1]
		for i in q.size():
			var p := Vector3(q[i][0], 0, q[i][1]); var a: Array = q[maxi(0, i - 1)]; var b: Array = q[mini(q.size() - 1, i + 1)]; var h := Vector3(b[0] - a[0], 0, b[1] - a[1]) * .17; c.add_point(p, -h, h)
		var n := maxi(5, int(c.get_baked_length() / 85.0)); var pts := []; var dirs := []
		for i in n + 1:
			var d := c.get_baked_length() * i / n; var p := c.sample_baked(d); var f := (c.sample_baked(minf(d + 3, c.get_baked_length())) - c.sample_baked(maxf(d - 3, 0))).normalized(); p.y = Game.world.height(p.x, p.z); pts.append(p); dirs.append(f)
		list.append({name = r[0], pts = pts, dirs = dirs, len = c.get_baked_length()})
	for i in list.size():
		var g := Props.glow(Color(.45, .8, 1.0), .5); var h := _hoop(i, 0, g); h.set_meta("glow", g); start_nodes.append(h)
	ghost_node = _spirit(Color(.5, .85, 1.0)); rival_node = _spirit(Color(1.0, .55, .16)); rivals = Rivals.new(self)
	rival_tag = Label3D.new(); rival_tag.top_level = true; rival_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED; rival_tag.fixed_size = true; rival_tag.pixel_size = .0009; rival_tag.font_size = 42; rival_tag.offset = Vector2(0, 46); rival_tag.outline_size = 10; rival_tag.modulate = Color(1.0, .72, .36); rival_tag.outline_modulate = Color(.05, .05, .06, .8); rival_tag.font = Ui.theme().default_font; rival_tag.visible = false; add_child(rival_tag)

## a wheel of light: blue is you, amber is a friend
func _spirit(c: Color) -> Node3D:
	var gn := Node3D.new(); add_child(gn); gn.visible = false; gn.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	for s in [-1.0, 1.0]: var m := Props.make("spark_ring", null, Props.hull_mat()); m.scale = Vector3.ONE * 1.3; m.rotation.y = PI * .5; m.position.x = s * .2; m.transparency = .35; gn.add_child(m)
	var gm := Props.make("spark", Props.glow(c, 1.2)); gn.add_child(gm); return gn

func _hoop(r: int, i: int, g: ShaderMaterial) -> Node3D:
	var n := Props.make("hoop"); n.add_child(Props.make("hoop_glow", g)); var p: Vector3 = list[r].pts[i]; add_child(n); 
	# both legs on the ground: it leans with the slope, and what is too steep for that goes into the earth on the high side
	var f: Vector3 = list[r].dirs[i]; var sd := f.cross(Vector3.UP).normalized() * 3.7; var w := Game.world; var a := w.height(p.x + sd.x, p.z + sd.z); var b := w.height(p.x - sd.x, p.z - sd.z)
	var lean := clampf(atan2(a - b, 7.4), -.21, .21); p.y = minf(a - sin(lean) * 3.7, b + sin(lean) * 3.7)
	n.look_at_from_position(p, p + f, Vector3.UP.rotated(f, -lean)); return n

func starts() -> Array: return list.map(func(r): return r.pts[0])
## Medals: ROBOT is what tests/runs.gd needs for each run, rolling clean but without tricks (the same in every try). Gold is just behind it, silver a quarter slower,
## bronze 1.7 times as long: a first ride with a tumble or two
const ROBOT := [32.6, 25.2, 50.8, 33.3, 44.5, 57.4, 31.2, 62.9, 40.6, 56.3]
const WAS := {1: 34.5}          # a run that got another route in 1.5.0. A time ridden on the old one is judged as it was then, or a gold (and the paint it brought) would be lost
func _pars(r: float) -> Array: return [ceilf(r * 1.03), ceilf(r * 1.25), ceilf(r * 1.7)]
func par(i: int) -> Array: return _pars(ROBOT[i])
func held_par(i: int) -> Array: return _pars(WAS[i]) if WAS.has(i) and _moved(i) else par(i)      # for the best time that is kept
func held(i: int) -> int: var tm: float = Game.S.times.get("run%d" % i, 0.0); return _rank(held_par(i), tm) if tm > 0.0 else 0
func medal(i: int, tm: float) -> int: return _rank(par(i), tm)
func medal_name(i: int, tm: float) -> String: return ["finished", "bronze", "silver", "gold"][medal(i, tm)]
## the climb up a giant that is awake: gold, silver, bronze, in seconds.
## tests/times.gd climbs each from several places on its round. Its middle time: Marrow 4.9, Thresher 6.6, Heron 12, Wether 9.7, Widow 49 (she makes everyone wait for her crown, up to 80).
## It never looks round for the next road, and a person does. So: gold leaves some 10 seconds for that, silver twice as long, and bronze is a first climb with stops
const CLIMBS := {"marrow": [15, 28, 75], "thresher": [18, 32, 85], "heron": [24, 42, 100], "wether": [22, 38, 95], "widow": [75, 105, 170]}
func climb_medal(id: String) -> int: var tm: float = Game.S.times.get("climb_" + id, 0.0); return _rank(CLIMBS[id], tm) if tm > 0.0 else 0
func _rank(p: Array, tm: float) -> int: return 3 if tm <= p[0] else (2 if tm <= p[1] else (1 if tm <= p[2] else 0))
func golds() -> int:
	var n := 0; for i in list.size(): if held(i) == 3: n += 1
	return n

## a ghost from before this run was laid somewhere else (Dry river, 1.5.0) would ride through the rocks
func _moved(i: int) -> bool: var g: Array = Game.S.ghosts.get("run%d" % i, []); return g.size() > 2 and Vector2(g[0], g[2]).distance_to(Vector2(list[i].pts[0].x, list[i].pts[0].z)) > 40.0
func begin(i: int) -> void:
	stop(false); on = i; start_nodes[i].visible = true; next = 1; t = 0.0; count = 3.0; rec.clear(); var p: Player = Game.player; var r: Dictionary = list[i]
	p.put(r.pts[0] - r.dirs[0] * 5.0 + Vector3.UP * 1.0, r.dirs[0]); p.frozen = true
	for k in range(1, r.pts.size()): var g := Props.glow(Color(1.0, .62, .2), .25); var h := _hoop(i, k, g); h.set_meta("glow", g); hoops.append(h)
	ghost = PackedFloat32Array(Game.S.ghosts.get("run%d" % i, [])); if _moved(i): ghost.clear()
	var mine: float = Game.S.times.get("run%d" % i, 0.0) if not _moved(i) else 0.0; rival = rivals.ahead(i, mine); _start(ghost_node, ghost); _start(rival_node, rival.get("line", PackedFloat32Array())); rival_tag.text = rival.get("name", "")
	Sound.tune("chase", 1.0); start_nodes[i].get_meta("glow").set_shader_parameter("power", 1.6); main.hud.note(r.name, Words.t("Best %s") % Ui.clock(Game.S.times.get("run%d" % i, 0.0)) if Game.S.times.has("run%d" % i) and not _moved(i) else Words.t("Gold %s") % Ui.clock(par(i)[0])); _light()
	if rival.size(): main.hud.split_l.text = Words.t("%s rides along: %s") % [rival.name, Ui.clock(rival.time)]

func _start(n: Node3D, line: PackedFloat32Array) -> void:
	n.visible = line.size() > 7; if n.visible: n.position = Vector3(line[0], line[1], line[2]); n.reset_physics_interpolation()
## the friend's name over the ghost, when it is far enough away not to be in the way
func _tag() -> void:
	rival_tag.visible = rival_node.visible and rival_node.global_position.distance_to(Game.player.global_position) > 5.0
	if rival_tag.visible: rival_tag.global_position = rival_node.global_position + Vector3.UP * 1.9
func _follow(n: Node3D, line: PackedFloat32Array) -> void:
	if not n.visible: return
	var gi := t * 10.0; var a := int(gi) * 3
	if a + 5 < line.size(): var A := Vector3(line[a], line[a + 1], line[a + 2]); var B := Vector3(line[a + 3], line[a + 4], line[a + 5]); n.position = A.lerp(B, fposmod(gi, 1.0)); if A.distance_to(B) > .05: n.look_at(n.position + (B - A)); n.rotate_object_local(Vector3.RIGHT, -t * 20.0)

func _light() -> void: for k in hoops.size(): hoops[k].get_meta("glow").set_shader_parameter("power", 2.2 if k == next - 1 else (.5 if k == next else .12)); hoops[k].visible = k >= next - 1

func stop(say := true) -> void:
	drop_climb()
	if on < 0: return
	for h in hoops: h.queue_free()
	start_nodes[on].get_meta("glow").set_shader_parameter("power", .5)
	hoops.clear(); on = -1; ghost_node.visible = false; rival_node.visible = false; rival_tag.visible = false; main.hud.split_l.text = ""; (Game.player as Player).frozen = false; main.hud.time_l.text = ""; main.retune()
	if say: main.hud.note("Run given up")

func _physics_process(dt: float) -> void:
	var p: Player = Game.player
	if p == null or not main.playing(): return
	if climb != "": _climbing(dt, p)
	if on < 0:
		for i in list.size():
			var o: Vector3 = list[i].pts[0]; var d := p.global_position.distance_to(o + Vector3.UP * 1.2); start_nodes[i].visible = d < 700.0 and not main.levels.values().any(func(l): return l.waking)
			if d < 5.0 and p.grounded and not main.busy(): main.prompt("use", Words.t("Run: ") + Words.t(list[i].name)); if p.ctl.hit("use"): begin(i)
		return
	if count > 0.0:
		var c0 := ceilf(count); count -= dt; main.hud.time_l.text = str(int(ceilf(maxf(count, 0.0)))) if count > 0.0 else Words.t("Go")
		if ceilf(count) != c0 and count > 0.0: Sound.play("ready")
		if count <= 0.0: main.hud.split_l.text = ""; p.frozen = false; Sound.play("gong", Vector3.INF, -4, 1.4)
		return
	t += dt; main.hud.time_l.text = Ui.clock(t); var r: Dictionary = list[on]
	if int(t * 10.0) * 3 >= rec.size(): rec.append_array([snappedf(p.global_position.x, .01), snappedf(p.global_position.y, .01), snappedf(p.global_position.z, .01)])
	_follow(ghost_node, ghost); _follow(rival_node, rival.get("line", PackedFloat32Array())); _tag()
	var g: Vector3 = r.pts[next]; var f: Vector3 = r.dirs[next]; var q := p.global_position - g; var side := Vector2(q.dot(Vector3(-f.z, 0, f.x)), q.y)
	if absf(q.dot(f)) < 1.6 and absf(side.x) < 4.0 and side.y > -2.0 and side.y < 7.5:
		Fx.burst("shine", p.global_position, Vector3.UP); next += 1
		if next >= r.pts.size(): _finish(); return
		Sound.play("spark", Vector3.INF, -3, 1.0 + next * .02); _light(); p.set_perch(Transform3D(Basis.looking_at(f, Vector3.UP), g), null); p.perch_key = ""; p.charge = p.charge_max
	off_t = off_t + dt if q.length() > 170.0 else 0.0
	if off_t > 3.0 or p.ctl.hit("use") and t > 2.0 and q.length() > 60.0: stop()

func _finish() -> void:
	var i := on; var k := "run%d" % i; var tm := snappedf(t, .01); var old: float = Game.S.times.get(k, 0.0); var m := medal(i, tm); Sound.play("medal"); var g0 := golds()
	var best := old == 0.0 or tm < old
	if _moved(i): best = m >= held(i); old = 0.0      # the first ride of a new route as good as the old one takes its place
	if best: Game.S.times[k] = tm; Game.S.ghosts[k] = Array(rec); Game.ghost_text = ""; Game.dirty = true; Game.changed.emit("medal"); Game.save_game()
	var p := par(i); var need := "" if m == 3 else Words.t("   %s at %s") % [Words.t(["Bronze", "Silver", "Gold"][m]), Ui.clock(p[2 - m])]
	var riv := rival; stop(false); main.hud.title(Ui.clock(tm), Words.t("Gold" if m == 3 else ["Finished", "Bronze", "Silver"][m]) + need, 3.5); main.hud.split_l.text = Words.t("Ahead of %s") % riv.name if riv.size() and tm < riv.time and (old <= 0.0 or old >= riv.time) else (Words.t("%s was %.2f s faster") % [riv.name, tm - riv.time] if riv.size() and tm > riv.time else (Words.t("New best") if best and old > 0.0 else "")); get_tree().create_timer(4.0).timeout.connect(func(): main.hud.split_l.text = ""); if golds() > g0: main.check_paints()

# --- up a giant, from the first touch of its leg to the heart
func start_climb(id: String) -> void: climb = id; climb_t = 0.0; fair = false
var fair := false               # a lamp was lit on this climb: going back to an older one would be a short cut
func drop_climb() -> void: if climb != "": climb = ""; main.hud.time_l.text = ""
func _climbing(dt: float, p: Player) -> void:
	climb_t += dt; var lv: Level = main.levels.get(climb); var tt := lv.world_at(lv.heart.g, lv.heart.t).origin if lv else Vector3.INF
	if on < 0: main.hud.time_l.text = Ui.clock(climb_t) if climb_t > 1.0 else ""
	if p.global_position.distance_to(tt) < 4.2:
		var k := "climb_" + climb; var old: float = Game.S.times.get(k, 0.0); var tm := snappedf(climb_t, .01); var md := _rank(CLIMBS[climb], tm)
		if old == 0.0 or tm < old: Game.S.times[k] = tm; Game.dirty = true
		main.hud.time_l.text = ""; main.hud.title(Ui.clock(tm), (Words.t("Up %s, %s") % [climb.capitalize(), Words.t(["", "bronze", "silver", "gold"][md])] + (Words.t("   new best") if old > 0.0 and tm < old else "")) if md else Words.t("Up %s   Bronze at %s") % [climb.capitalize(), Ui.clock(CLIMBS[climb][2])], 3.5); Sound.play("medal"); climb = ""
	elif (p.ride == null and p.grounded and climb_t > 1.0) or climb_t > 900.0: climb = ""; main.hud.time_l.text = ""
