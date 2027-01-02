class_name MapView
extends Control
## The map: the whole valley, to move about in and to look at closely. Everything on it can be chosen with the cross or the bumpers; the left stick (or the
## mouse) moves the paper, the triggers (or the mouse wheel) bring it nearer. Read waystones and woken hearts can be travelled to.

static var tex: Texture2D       # read once, behind the loading picture
const SPAN := 3400.0
const LANDS := [["The Long Lake", 40, -90, 0], ["The Fir Woods", -930, 60, 1], ["The Red Mesas", 880, 60, 1], ["Bell Moor", 260, 1060, 1], ["The Snowfields", 30, -1260, 1], ["Keepers' Hollow", -240, 888, 2], ["Dry River", 190, -720, 2], ["The Island", -80, -10, 2]]
const HOMES := {"marrow": [0, 60, 620.0], "thresher": [-930, 60, 560.0], "heron": [880, 60, 520.0], "wether": [260, 1060, 520.0], "widow": [30, -1260, 640.0]}
const LEFT := 520.0             # the column of words
static var last := {}           # where the paper lay when it was closed

var menu: Menu
var main: Node
var paper: TextureRect
var view: Control               # the window the paper is seen through
var marks: Control
var words: VBoxContainer
var mid := Vector2.ZERO         # metres, in the middle of the window
var zoom := 1.0
var to_mid := Vector2.ZERO
var to_zoom := 1.0
var spots := []                 # {name, at, kind, go?, ...}
var chosen := -1
var aimed := false              # the place in the middle is meant, not the thing chosen with the cross
var cross := Vector2.ZERO       # when all of the paper is in sight it cannot move: then the cross goes over it instead
var full_t := -9.0              # when a sixth mark was refused
var free := false               # the stick moved the paper: what is nearest to the middle is chosen
var held := false               # the mouse has it
var clock := 0.0
var shown := -2

func _init(m: Menu) -> void: menu = m; main = m.main; set_anchors_preset(Control.PRESET_FULL_RECT); mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	var o := LEFT + (Ui.size(100) - 100) * 1.4
	view = Control.new(); view.position = Vector2(o, 40); view.size = size - Vector2(o + 50, 150); view.clip_contents = true; view.mouse_filter = Control.MOUSE_FILTER_STOP; add_child(view); view.gui_input.connect(_mouse)
	paper = TextureRect.new(); paper.texture = tex; paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; paper.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; paper.mouse_filter = Control.MOUSE_FILTER_IGNORE; view.add_child(paper)
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/map.gdshader"); paper.material = sm; var h := []
	for id in HOMES: var q: Array = HOMES[id]; h.append(Vector4(q[0] / SPAN + .5, q[1] / SPAN + .5, q[2] / SPAN, 1.0 if Game.is_awake(id) else 0.0))
	sm.set_shader_parameter("homes", h)
	marks = Control.new(); marks.set_anchors_preset(Control.PRESET_FULL_RECT); marks.mouse_filter = Control.MOUSE_FILTER_IGNORE; view.add_child(marks); marks.draw.connect(_draw_marks)
	_gather()
	var p := Game.player.global_position; var me := Vector2(p.x, p.z)
	if last.is_empty(): zoom = 1.25; mid = me
	else: zoom = last.zoom; mid = me
	to_zoom = zoom; to_mid = _inside(mid, zoom); mid = to_mid
	var near := -1
	for i in spots.size():
		var b := Button.new(); b.flat = true; b.size = Vector2(40, 40); b.set_meta("n", menu.n_); menu.n_ += 1; b.mouse_filter = Control.MOUSE_FILTER_PASS; b.tooltip_text = ""; var e := StyleBoxEmpty.new()
		for st in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(st, e)
		b.focus_entered.connect(_choose.bind(i)); b.mouse_entered.connect(func(): if not held: free = true; b.grab_focus()); b.pressed.connect(_go.bind(i)); b.gui_input.connect(func(ev: InputEvent): if ev is InputEventMouseButton and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _wheel(ev)); view.add_child(b); spots[i].b = b
		if spots[i].kind != "burr" and (near < 0 or spots[i].has("go") and not spots[near].has("go") or spots[i].has("go") == spots[near].has("go") and _flat(spots[i].at).distance_to(me) < _flat(spots[near].at).distance_to(me)): near = i
	if near >= 0: menu.remember["map0"] = spots[near].b.get_meta("n")
	var v := VBoxContainer.new(); v.position = Vector2(110, 84); v.custom_minimum_size.x = o - 160; v.size.x = o - 160; v.add_theme_constant_override("separation", 6); add_child(v)
	v.add_child(Ui.label("Map", 60, Ui.PALE, 1)); var gl := Ui.label(main.goal_text(), 24, Ui.AMBER); gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(gl); v.add_child(Ui.gap(20)); v.add_child(Ui.line(70)); v.add_child(Ui.gap(8))
	words = VBoxContainer.new(); words.add_theme_constant_override("separation", 6); v.add_child(words)
	# what the small marks mean, at the foot of the column
	var k := Control.new(); k.mouse_filter = Control.MOUSE_FILTER_IGNORE; add_child(k); var nm := ["Waystone, to travel", "Run against the clock", "Lost spark"]
	if main.yard.known().any(func(q): return q[1] == 0): nm.append("Hook for the tether")
	if main.yard.known().any(func(q): return q[1] == 1): nm.append("Springboard or warm air")
	var hh := float(Ui.size(34)); k.position = Vector2(110, view.position.y + view.size.y - hh * nm.size())
	for i in nm.size(): var l := Ui.label(nm[i], 21, Ui.DIM); l.position = Vector2(38, i * hh); k.add_child(l)
	k.draw.connect(_key.bind(k, nm, hh))
	_place()

func _key(k: Control, nm: Array, hh: float) -> void:
	for i in nm.size():
		var c := Vector2(12, (i + .42) * hh)
		match nm[i].left(3):
			"Way": k.draw_colored_polygon(_stone(c, 9.0), Color(.95, .92, .85))
			"Run": k.draw_arc(c + Vector2(0, 5), 9.0, PI, TAU, 20, Color(.62, .86, 1.0), 3.5, true)
			"Los": k.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -9), c + Vector2(6.5, 0), c + Vector2(0, 9), c + Vector2(-6.5, 0)]), Ui.AMBER)
			"Hoo": k.draw_circle(c, 4.0, Color(.62, .88, 1.0))
			"Spr": Menu._lift(k, c)

static func _flat(p: Vector3) -> Vector2: return Vector2(p.x, p.z)

## everything that can be chosen
func _gather() -> void:
	var S: Dictionary = Game.S; spots.append({name = "Burr", at = Game.player.global_position, kind = "burr"})
	for id: String in main.giants:
		if not id in Game.ORDER: continue
		var g: Giant = main.giants[id]; var met: bool = id in S.met or Game.is_awake(id)
		if met: spots.append({name = id.capitalize(), at = g.pos, kind = "giant", id = id})
		elif Game.is_awake("marrow") and (id != "widow" or S.awake.size() == 4) or id == "marrow": spots.append({name = "Something large", at = g.pos, kind = "unmet", id = id})
	var rides := {}
	for q in main.travel_spots():
		if q.has("run"): rides[q.run] = q; continue
		var it := {name = q.name, at = q.at, kind = "round" if q.has("round") else "stone", go = q}
		if q.has("stone"): it.stone = q.stone
		if q.has("giant"):      # the heart belongs to the giant that is there already
			for s in spots: if s.get("id", "") == q.giant: s.go = q
		else: spots.append(it)
	for i in main.runs.starts().size(): spots.append({name = Story.RUNS[i][0], at = main.runs.starts()[i], kind = "run", run = i})
	for s in spots: if s.kind == "run" and rides.has(s.run): s.go = rides[s.run]
	for s in spots: s.at = Vector3(s.at)

## what is known about it, in words
func _tell(i: int) -> void:
	for c in words.get_children(): words.remove_child(c); c.queue_free()
	menu.map_go = i >= 0 and spots[i].has("go"); menu._foot()
	if i < 0: return
	var q: Dictionary = spots[i]; var S: Dictionary = Game.S; var lines := []; var sub := ""; var act := ""
	match q.kind:
		"burr": sub = "You are here"; lines.append(["Lost sparks found", str(S.sparks.size())])
		"unmet": sub = "Go and see what it is"
		"giant":
			var id: String = q.id; sub = Story.TITLES[id]; var on := Game.is_awake(id); lines.append(["", "Awake" if on else "Asleep"]); var l: Level = main.levels.get(id)
			if l and not on: lines.append(["Clamps left", str(l.left())])
			if l: var have: int = S.sparks.filter(func(s): return str(s).begins_with(id + "/")).size(); lines.append(["Lost sparks", Words.t("%d of %d") % [have, _all_sparks(l)]])
			if S.times.has("climb_" + id): lines.append(["Fastest climb", Ui.clock(S.times["climb_" + id])])
			act = "Go to its heart"
		"stone": sub = "“" + Words.t(str(Story.STONES[q.stone][1 + 1])).replace("\n", " ") + "”"; act = "Go there"
		"round": sub = "All five giants walk together. The last ride goes over all of them."; act = "Ride it"
		"run":
			sub = "A ride against the clock"; var k := "run%d" % q.run; var par: Array = main.runs.held_par(q.run)
			if S.times.has(k): var t: float = S.times[k]; lines.append(["Your best", Ui.clock(t)]); lines.append(["Medal", "Gold" if t <= par[0] else "Silver" if t <= par[1] else "Bronze" if t <= par[2] else "None yet"])
			else: lines.append(["", "Not ridden yet"])
			lines.append(["Gold", Ui.clock(main.runs.par(q.run)[0])]); act = "Go to its start"
	var w := words.get_parent_control().size.x if words.get_parent_control() else 400.0
	words.add_child(Ui.label(q.name, 40, Ui.PALE, 1)); var sl := Ui.label(sub, 24, Color(Ui.PALE, .82)); sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; sl.custom_minimum_size.x = minf(w, size.x * .3); words.add_child(sl); words.add_child(Ui.gap(10))
	if q.kind != "burr": lines.append(["From here", "%d m" % (int(_flat(q.at).distance_to(_flat(Game.player.global_position)) / 10.0) * 10)])
	for r in lines:
		var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 14); words.add_child(h)
		if r[0] != "": h.add_child(Ui.label(r[0], 23, Ui.DIM))
		h.add_child(Ui.label(r[1], 23, Ui.PALE, 2))
	words.add_child(Ui.gap(14))
	if q.has("go"): var h2 := HBoxContainer.new(); h2.add_theme_constant_override("separation", 12); h2.add_child(Ui.Glyph.new("ok_", menu.ctl, 34)); h2.add_child(Ui.label(act, 26, Ui.AMBER, 2)); words.add_child(h2)
	if q.kind != "burr": var h3 := HBoxContainer.new(); h3.add_theme_constant_override("separation", 12); h3.add_child(Ui.Glyph.new("mark_", menu.ctl, 34)); h3.add_child(Ui.label("Take the mark away" if main.way.find(_what(i), 6.0) >= 0 else "Mark it, to follow", 26, Way.PINK, 2)); words.add_child(h3)
	if q.kind == "run" and not q.has("go") and not S.times.has("run%d" % q.run): var t3 := Ui.label("Ride it once, and you can come back to it from here.", 22, Ui.DIM); t3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t3.custom_minimum_size.x = sl.custom_minimum_size.x; words.add_child(t3)
	elif not spots.any(func(s): return s.has("go")): var t2 := Ui.label("Read a waystone and you can travel back to it from here.", 22, Ui.DIM); t2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; t2.custom_minimum_size.x = sl.custom_minimum_size.x; words.add_child(t2)

func _all_sparks(l: Level) -> int:
	var n := 0
	for g in l.bodies: for k: String in g.marks: if k.begins_with("spark_"): n += 1
	return n

func _choose(i: int) -> void:
	if not free: aimed = false
	if i == chosen: return
	chosen = i; Sound.play("ui_move", Vector3.INF, -6)
	if not free: to_mid = _inside(_flat(spots[i].at), to_zoom) if not _seen(spots[i].at) else to_mid
	marks.queue_redraw()
func _seen(at_: Vector3) -> bool: var p := _to(_flat(at_), to_mid, to_zoom); return Rect2(Vector2.ONE * 90, view.size - Vector2.ONE * 180).has_point(p)
func _go(i: int) -> void:
	if not spots[i].has("go"): Sound.play("ui_back", Vector3.INF, -8); return      # a mark is set with its own button, never by this one
	Sound.play("ui_ok"); var q: Dictionary = spots[i].go; menu.close(); main.travel(q)

# --- the player's own marks --------------------------------------------------------------
## on what is under the middle (or was chosen with the cross); on nothing in particular: on the bare place
func mark() -> void:
	if aimed: _mark_at(to_mid + cross / _scale(to_zoom))
	elif chosen >= 0 and spots[chosen].kind != "burr": _mark_spot(chosen)
	else: Sound.play("ui_back", Vector3.INF, -8)
func _what(i: int) -> Variant: var q: Dictionary = spots[i]; return q.id if q.kind in ["giant", "unmet"] else [q.at.x, q.at.z]
func _mark_spot(i: int) -> void: _marked(main.way.toggle(_what(i), 6.0))
func _mark_at(m: Vector2) -> void:
	var room := 24.0 / _scale(to_zoom); var best := -1
	for i in main.way.list().size(): var a: Vector3 = main.way.at(main.way.list()[i]); if _flat(a).distance_to(m) < room: _marked(main.way.toggle(main.way.list()[i])); return
	for i in spots.size(): if spots[i].kind != "burr" and _flat(spots[i].at).distance_to(m) < room: best = i; room = _flat(spots[i].at).distance_to(m)
	if best >= 0: _mark_spot(best)
	else: _marked(main.way.toggle([m.x, m.y], 1.0))
func _marked(k: int) -> void:
	Sound.play(["ui_back", "ui_back", "ui_ok"][k + 1], Vector3.INF, -4); if k < 0: full_t = clock
	shown = -2; marks.queue_redraw()

## the next place in turn: first those one can go to
func turn(d: int) -> void:
	var l := range(spots.size()).filter(func(i): return spots[i].has("go")); if l.is_empty(): l = range(spots.size())
	var k := l.find(chosen); free = false; (spots[l[posmod(k + d, l.size())] if k >= 0 else l[0]].b as Button).grab_focus()

# --- the paper -------------------------------------------------------------------------
func _scale(z: float) -> float: return view.size.x / SPAN * z                 # pixels to a metre
func _least() -> float: return minf(1.0, view.size.y / view.size.x)
func _inside(m: Vector2, z: float) -> Vector2:
	var half := view.size * .5 / _scale(z); var r := Vector2(maxf(SPAN * .5 - half.x, 0), maxf(SPAN * .5 - half.y, 0)); return Vector2(clampf(m.x, -r.x, r.x), clampf(m.y, -r.y, r.y))
func _to(m: Vector2, c: Vector2, z: float) -> Vector2: return (m - c) * _scale(z) + view.size * .5
func at(p: Vector3) -> Vector2: return _to(Vector2(p.x, p.z), mid, zoom)
func _place() -> void:
	var s := SPAN * _scale(zoom); paper.size = Vector2(s, s); paper.position = _to(Vector2.ONE * -SPAN * .5, mid, zoom)
	for q in spots: if q.has("b"): (q.b as Button).position = at(q.at) - q.b.size * .5
	marks.queue_redraw()

func _process(dt: float) -> void:
	dt = minf(dt, .1); clock += dt; var ctl := menu.ctl; var st := Vector2.ZERO; var z := 0.0
	if ctl.pad and is_visible_in_tree():
		st = Vector2(Input.get_joy_axis(ctl.device, JOY_AXIS_LEFT_X), Input.get_joy_axis(ctl.device, JOY_AXIS_LEFT_Y)); var st2 := Vector2(Input.get_joy_axis(ctl.device, JOY_AXIS_RIGHT_X), Input.get_joy_axis(ctl.device, JOY_AXIS_RIGHT_Y)); if st2.length() > st.length(): st = st2
		z = Input.get_joy_axis(ctl.device, JOY_AXIS_TRIGGER_RIGHT) - Input.get_joy_axis(ctl.device, JOY_AXIS_TRIGGER_LEFT)
	else: z = float(Input.is_physical_key_pressed(KEY_EQUAL) or Input.is_physical_key_pressed(KEY_KP_ADD)) - float(Input.is_physical_key_pressed(KEY_MINUS) or Input.is_physical_key_pressed(KEY_KP_SUBTRACT)); st = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	var mean := to_mid + cross / _scale(to_zoom)
	if absf(z) > .08: to_zoom = clampf(to_zoom * exp(z * 1.9 * dt), _least(), 5.0); to_mid = _inside(to_mid, to_zoom)
	if st.length() > .22:
		free = true; aimed = true; var lim := Vector2.ONE * SPAN * .47; mean = (mean + st * (st.length() - .15) * dt * view.size.x * .85 / _scale(to_zoom)).clamp(-lim, lim); to_mid = _inside(mean, to_zoom); var best := -1; var near := 70.0
		for i in spots.size(): var d := _to(_flat(spots[i].at), to_mid, to_zoom).distance_to(_to(mean, to_mid, to_zoom)); if d < near: near = d; best = i
		if best >= 0 and best != chosen: (spots[best].b as Button).grab_focus()
	elif ctl.pad: free = false
	if aimed: to_mid = _inside(mean, to_zoom); var hv := view.size * .5 - Vector2.ONE * 24.0; cross = ((mean - to_mid) * _scale(to_zoom)).clamp(-hv, hv)
	else: cross = Vector2.ZERO
	var k := 1.0 - exp(-14.0 * dt); var was := [mid, zoom]; zoom = lerpf(zoom, to_zoom, k); mid = mid.lerp(to_mid, k); last = {zoom = to_zoom}
	if was != [mid, zoom]: _place()
	elif Engine.get_process_frames() % 2 == 0: marks.queue_redraw()
	if shown != chosen: shown = chosen; _tell(chosen)

func _wheel(e: InputEventMouseButton) -> void:
	if not e.pressed: return
	var p := view.get_local_mouse_position() - view.size * .5; var m := to_mid + p / _scale(to_zoom); to_zoom = clampf(to_zoom * (1.18 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.18), _least(), 5.0); to_mid = _inside(m - p / _scale(to_zoom), to_zoom); free = true
func _mouse(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]: _wheel(e)
		elif e.button_index == MOUSE_BUTTON_LEFT: held = e.pressed
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed: _mark_at(mid + (view.get_local_mouse_position() - view.size * .5) / _scale(zoom))
	elif e is InputEventMouseMotion and held: free = true; to_mid = _inside(to_mid - e.relative / _scale(to_zoom), to_zoom); mid = to_mid; _place()

# --- what is drawn on it ---------------------------------------------------------------
func _text(p: Vector2, t: String, px: float, c: Color, f: Font, wide := 0.0) -> void:
	t = Words.t(t)
	var fs := Ui.size(px); var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + wide * (t.length() - 1); var x := p.x - w * .5
	if wide <= 0.0: marks.draw_string_outline(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 7, Color(.03, .035, .04, .8 * c.a)); marks.draw_string(f, Vector2(x, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c); return
	for pass_ in 2:
		var q := x
		for ch in t:
			if pass_ == 0: marks.draw_string_outline(f, Vector2(q, p.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(.03, .035, .04, .55 * c.a))
			else: marks.draw_string(f, Vector2(q, p.y), ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
			q += f.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + wide

func _draw_marks() -> void:
	var big := smoothstep(.9, 2.6, zoom); var u := lerpf(1.0, 1.5, big) * lerpf(1.0, Game.set_.text, .5); var P: Player = Game.player; var me := at(P.global_position); var D := marks
	for l in LANDS:      # names of the land, wide and quiet
		var c := _to(Vector2(l[1], l[2]), mid, zoom); var a: float = [.9, .85, smoothstep(1.3, 1.9, zoom) * .85][l[3]]; if a > .02: _text(c, Words.t(l[0]).to_upper() if l[3] < 2 else l[0], [30, 27, 22][l[3]] * lerpf(.62, 1.0, smoothstep(.7, 1.2, zoom)), Color(.98, .95, .86, a), Ui.f_title, [9.0, 8.0, 1.5][l[3]] * lerpf(1.0, 1.7, big) * lerpf(.35, 1.0, smoothstep(.7, 1.2, zoom)))
	# the way to go: from Burr to the giant that is next
	var goal: Variant = _goal()
	if goal != null and _flat(goal).distance_to(_flat(P.global_position)) > 60.0:
		var g := at(goal); var len_ := me.distance_to(g); var dir := (g - me) / maxf(len_, 1.0); var s := 24.0 + fmod(clock * 16.0, 20.0)
		while s < len_ - 26.0: D.draw_line(me + dir * s, me + dir * minf(s + 10.0, len_ - 26.0), Color(.05, .05, .06, .5), 6.0, true); D.draw_line(me + dir * s, me + dir * minf(s + 10.0, len_ - 26.0), Color(Ui.AMBER, .95), 3.0, true); s += 20.0
	for s in main.known_sparks(): var c := at(s); _gem(c, 6.5 * u, Ui.AMBER)
	for q in main.yard.known():
		var c := at(q[0])
		if q[1] == 0: D.draw_circle(c, 4.0 * u, Color(.05, .06, .07, .6)); D.draw_circle(c, 2.4 * u, Color(.62, .88, 1.0))
		else: D.draw_circle(c, 11.0 * u, Color(.05, .06, .07, .6)); Menu._lift(D, c)
	for i in spots.size():
		var q: Dictionary = spots[i]; var c := at(q.at); var on := i == chosen
		match q.kind:
			"giant", "unmet": _giant(q, c, on)
			"stone":
				D.draw_colored_polygon(_stone(c + Vector2(0, 1.5), 10.5 * u), Color(.05, .06, .07, .8)); D.draw_colored_polygon(_stone(c, 8.0 * u), Ui.AMBER if on else Color(.95, .92, .85)); D.draw_line(c + Vector2(-3, -3) * u, c + Vector2(3, -3) * u, Color(.2, .2, .2), 1.5); D.draw_line(c + Vector2(-3, 1) * u, c + Vector2(3, 1) * u, Color(.2, .2, .2), 1.5)
			"run":
				D.draw_arc(c + Vector2(0, 5) * u, 9.0 * u, PI, TAU, 20, Color(.05, .06, .07, .8), 7.0, true); D.draw_arc(c + Vector2(0, 5) * u, 9.0 * u, PI, TAU, 20, _medal(q.run), 3.5, true)
				if zoom > 2.0 or on: _text(c + Vector2(0, 50 if on else 24) * u, q.name, 20, Color(.85, .95, 1.0), Ui.f_bold)
			"round": D.draw_arc(c, 13.0 * u, 0, TAU, 32, Ui.AMBER, 4.0, true)
		if on and q.kind != "giant" and q.kind != "unmet":
			var rr := 19.0 * u + sin(clock * 4.0) * 1.5; D.draw_arc(c, rr, 0, TAU, 40, Color(.05, .05, .06, .6), 6.0, true); D.draw_arc(c, rr, 0, TAU, 40, Ui.AMBER, 2.5, true)
			if q.kind == "stone": _text(c + Vector2(0, -38 if on else -26) * u, q.name, 21, Ui.PALE, Ui.f_bold)
	var f := _flat(P.face).normalized(); if f.length() < .5: f = Vector2.UP
	var sd := Vector2(-f.y, f.x); var pulse := fmod(clock * .7, 1.0); D.draw_arc(me, 12.0 + pulse * 26.0, 0, TAU, 40, Color(1, 1, 1, .6 * (1.0 - pulse)), 2.0, true)
	D.draw_colored_polygon([me + f * 19.0 * u, me - f * 12.0 * u + sd * 13.0 * u, me - f * 5.5 * u, me - f * 12.0 * u - sd * 13.0 * u], Color(.05, .055, .06, .9)); D.draw_colored_polygon([me + f * 14.5 * u, me - f * 8.5 * u + sd * 9.0 * u, me - f * 3.5 * u, me - f * 8.5 * u - sd * 9.0 * u], Color(1, 1, 1))
	# the player's own way: from Burr to mark after mark
	var way: Array = main.way.list(); var from := me; var pk := Way.PINK
	for i in way.size():
		var c := at(main.way.at(way[i])); var ln := from.distance_to(c); var di := (c - from) / maxf(ln, 1.0); var s0 := 16.0 + (fmod(clock * 16.0, 16.0) if i == 0 else 0.0)
		while s0 < ln - 12.0: var e0 := minf(s0 + 8.0, ln - 12.0); D.draw_line(from + di * s0, from + di * e0, Color(.05, .05, .06, .6), 6.0, true); D.draw_line(from + di * s0, from + di * e0, pk if i == 0 else Color(pk, .6), 3.0, true); s0 += 16.0
		from = c
	for i in range(way.size() - 1, -1, -1):
		var c := at(main.way.at(way[i])); var hd := c + Vector2(0, -24) * u
		for k in 2: var r := (13.0 if k == 0 else 10.5) * u; var cl := Color(.04, .04, .05, .9) if k == 0 else pk; D.draw_circle(hd, r, cl); D.draw_colored_polygon([hd + Vector2(-r * .85, r * .5), hd + Vector2(r * .85, r * .5), c + Vector2(0, 2.0 - k * 5.0) * u], cl)
		var fs := Ui.size(17 * u); var tw2 := Ui.f_bold.get_string_size(str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; D.draw_string(Ui.f_bold, hd + Vector2(-tw2 * .5, fs * .36), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(.08, .05, .07))
	if clock - full_t < 2.5: _text(Vector2(view.size.x * .5, view.size.y - 60), "Five marks at most. Take one away first.", 24, Ui.PALE, Ui.f_bold)
	if aimed and menu.ctl.pad: var m := view.size * .5 + cross; for k in 4: var d := Vector2.RIGHT.rotated(k * PI * .5); D.draw_line(m + d * 8.0, m + d * 18.0, Color(1, 1, 1, .8), 2.0, true)
	# the frame, north, and how long two hundred metres are
	D.draw_rect(Rect2(Vector2.ONE, view.size - Vector2.ONE * 2), Color(Ui.PALE, .28), false, 2.0); var n := Vector2(view.size.x - 44, 52); D.draw_colored_polygon([n + Vector2(0, -26), n + Vector2(9, 6), n + Vector2(0, 0)], Ui.PALE); D.draw_colored_polygon([n + Vector2(0, -26), n + Vector2(-9, 6), n + Vector2(0, 0)], Color(Ui.PALE, .45)); _text(n + Vector2(0, 30), "N", 20, Ui.PALE, Ui.f_bold)
	var L := 200.0 * _scale(zoom); var b := view.size - Vector2(40 + L, 30); D.draw_line(b, b + Vector2(L, 0), Color(.03, .03, .04, .7), 7.0); D.draw_line(b, b + Vector2(L, 0), Ui.PALE, 3.0); _text(b + Vector2(L * .5, -10), "200 m", 18, Ui.PALE, Ui.f_ui)

func _goal() -> Variant:
	var S: Dictionary = Game.S; if S.awake.size() >= 5: return null
	var best: Variant = null; var near := 1e9
	for id in Game.ORDER:
		if not main.giants.has(id) or Game.is_awake(id) or S.awake.is_empty() and id != "marrow" or id == "widow" and S.awake.size() < 4: continue
		var p: Vector3 = main.giants[id].pos; var d := p.distance_to(Game.player.global_position) * (.5 if id in S.met else 1.0); if d < near: near = d; best = p
	return best

func _gem(c: Vector2, r: float, col: Color) -> void:
	for k in [[r + 2.5, Color(.05, .06, .07, .75)], [r, col]]: marks.draw_colored_polygon([c + Vector2(0, -k[0]), c + Vector2(k[0] * .72, 0), c + Vector2(0, k[0]), c + Vector2(-k[0] * .72, 0)], k[1])
	marks.draw_colored_polygon([c + Vector2(0, -r), c + Vector2(0, 0), c + Vector2(-r * .72, 0)], Color(1, 1, 1, .35))
func _stone(c: Vector2, r: float) -> PackedVector2Array:
	var o := PackedVector2Array([c + Vector2(-r * .72, r), c + Vector2(-r * .66, -r * .3)]); for k in 7: o.append(c + Vector2(cos(PI + k * PI / 6.0) * r * .66, -r * .3 + sin(PI + k * PI / 6.0) * r * .7))
	o.append(c + Vector2(r * .72, r)); return o
func _medal(i: int) -> Color:
	var k := "run%d" % i; if not Game.S.times.has(k): return Color(.62, .86, 1.0)
	var t: float = Game.S.times[k]; var p: Array = main.runs.held_par(i); return Color(1.0, .80, .30) if t <= p[0] else Color(.86, .89, .93) if t <= p[1] else Color(.86, .56, .34) if t <= p[2] else Color(.62, .86, 1.0)

## a giant from above, with every leg where it stands. Drawn a little too large while the map is far off, or it would be a speck
func _giant(q: Dictionary, c: Vector2, on: bool) -> void:
	var D := marks; var awake := Game.is_awake(q.id); var col: Color = Ui.AMBER if awake else Color(.93, .91, .86)
	if q.kind == "unmet":
		D.draw_circle(c, 19.0, Color(.05, .055, .06, .75)); _text(c + Vector2(0, 13), "?", 36, Ui.AMBER, Ui.f_bold)
		if on: D.draw_arc(c, 25.0 + sin(clock * 4.0) * 1.5, 0, TAU, 40, Ui.AMBER, 2.5, true); _text(c + Vector2(0, -36), q.name, 22, Ui.PALE, Ui.f_bold)
		return
	if awake: D.draw_circle(c, 34.0 + sin(clock * 2.2) * 3.0, Color(Ui.AMBER, .20))
	var s := maxf(_scale(zoom), .62); var bodies: Array = main.levels[q.id].bodies if main.levels.has(q.id) else [main.giants[q.id]]
	for pass_ in 2:
		var ink := Color(.05, .055, .06, .85) if pass_ == 0 else col; var more := 5.0 if pass_ == 0 else 0.0
		for g: Giant in bodies:
			var o := c + (_flat(g.pos) - _flat(q.at)) * s; var hull: Transform3D = g.hull.now; var ax := _flat(-hull.basis.z).normalized(); var sd := Vector2(-ax.y, ax.x); var reach := 8.0
			for l in g.legs:
				var hp := o + (_flat(hull * l.hip) - _flat(g.pos)) * s; var ft := o + (_flat((l.parts[4][0] as MovingPart).now.origin) - _flat(g.pos)) * s; var kn := (hp + ft) * .5 + (ft - hp).orthogonal() * .10 * (1.0 if (ft - hp).dot(ax) > 0 else -1.0)
				D.draw_polyline([hp, kn, ft], ink, maxf(2.6, 3.2 * s) + more, true); D.draw_circle(ft, maxf(3.0, 4.2 * s) + more * .5, ink); reach = maxf(reach, absf((hp - o).dot(ax)))
			var pts := PackedVector2Array(); var ln := reach + 7.0 * s + 4.0; var wd := maxf(7.0, 13.0 * s); for k in 20: var a := k * TAU / 20.0; pts.append(o + ax * cos(a) * (ln + more * .5) + sd * sin(a) * (wd + more * .5))
			D.draw_colored_polygon(pts, ink)
			if pass_ == 1: D.draw_circle(o + ax * ln * .55, maxf(2.4, 2.6 * s), Color(.12, .12, .13) if not awake else Color(1, .97, .85))
	_text(c + Vector2(0, -42.0 * maxf(1.0, s * 1.1)), q.name, 31, Ui.AMBER if on else Ui.PALE, Ui.f_title)
	if on: var r := 40.0 * maxf(1.0, s2()) + sin(clock * 4.0) * 2.0; D.draw_arc(c, r, 0, TAU, 56, Color(.05, .05, .06, .6), 6.0, true); D.draw_arc(c, r, 0, TAU, 56, Ui.AMBER, 2.5, true)
func s2() -> float: return maxf(_scale(zoom), .62) * 1.1
