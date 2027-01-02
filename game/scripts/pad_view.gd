class_name PadView
extends Control
## A picture of the controller in the player's hands, with what every button does now.

const BODY := [[.17, .16], [.30, .11], [.42, .15], [.58, .15], [.70, .11], [.83, .16], [.91, .30], [.97, .58], [.985, .80], [.94, .93], [.86, .93], [.77, .80], [.68, .67], [.32, .67], [.23, .80], [.14, .93], [.06, .93], [.015, .80], [.03, .58], [.09, .30]]
var ctl: Controls
var at := {}                      # button or stick -> where it lies
func _init(c: Controls) -> void: ctl = c; mouse_filter = Control.MOUSE_FILTER_IGNORE; c.device_changed.connect(queue_redraw)

func does(c: int) -> String:
	for a in ctl.LABELS: if ctl.code(a, 2) == c: return ctl.LABELS[a]
	return {9: "Page, in menus", 10: "Page, in menus"}.get(c, "")

func _draw() -> void:
	Ui._fonts(); var w := minf(size.x * .52, 470.0); var h := w * .70; var o := Vector2((size.x - w) * .5, Ui.size(70)); var P := func(x: float, y: float) -> Vector2: return o + Vector2(x * w, y * h)
	var ps := ctl.kind == "ps"; var ls := Vector2(.345, .56) if ps else Vector2(.215, .345); var dp := Vector2(.215, .345) if ps else Vector2(.355, .555); var rs := Vector2(.655, .56) if ps else Vector2(.645, .555); var fc := Vector2(.785, .345); var r := w * .034
	at = {104: P.call(.20, .055), 105: P.call(.80, .055), 9: P.call(.21, .145), 10: P.call(.79, .145), 4: P.call(.40 if not ps else .315, .30), 6: P.call(.60 if not ps else .685, .30), "L": P.call(ls.x, ls.y), "R": P.call(rs.x, rs.y), "D": P.call(dp.x, dp.y)}
	for q in [[3, 0, -1], [1, 1, 0], [0, 0, 1], [2, -1, 0]]: at[q[0]] = P.call(fc.x, fc.y) + Vector2(q[1], q[2]) * w * .062
	var ink := Color(.10, .115, .13, .96); var line := Color(Ui.PALE, .55); var bump := func(c: Vector2, sz: Vector2) -> void: var b := Ui.box(ink, 0, 9); b.border_color = line; b.set_border_width_all(2); draw_style_box(b, Rect2(c - sz * .5, sz))
	for k in [104, 105]: bump.call(at[k], Vector2(w * .13, h * .13))
	for k in [9, 10]: bump.call(at[k], Vector2(w * .19, h * .075))
	var c2 := Curve2D.new(); var n := BODY.size()
	for i in n + 1: var a: Array = BODY[i % n]; var b: Array = BODY[(i + n - 1) % n]; var d: Array = BODY[(i + 1) % n]; var t := Vector2((d[0] - b[0]) * w, (d[1] - b[1]) * h) * .17; c2.add_point(P.call(a[0], a[1]), -t, t)
	var poly := c2.get_baked_points(); poly.remove_at(poly.size() - 1); draw_colored_polygon(poly, ink); poly.append(poly[0]); draw_polyline(poly, line, 2.0, true)
	if ps: var tp := Ui.box(Color(1, 1, 1, .05), 0, 8); tp.border_color = Color(Ui.PALE, .3); tp.set_border_width_all(2); draw_style_box(tp, Rect2(P.call(.36, .19), Vector2(w * .28, h * .22)))
	for k in ["L", "R"]: draw_circle(at[k], w * .062, Color(0, 0, 0, .5)); draw_arc(at[k], w * .062, 0, TAU, 40, line, 2, true); draw_arc(at[k], w * .042, 0, TAU, 36, Color(Ui.PALE, .8), 2, true)
	var u := w * .024; var d0: Vector2 = at.D; draw_polyline([d0 + Vector2(-u, -u * 2.7), d0 + Vector2(u, -u * 2.7), d0 + Vector2(u, -u), d0 + Vector2(u * 2.7, -u), d0 + Vector2(u * 2.7, u), d0 + Vector2(u, u), d0 + Vector2(u, u * 2.7), d0 + Vector2(-u, u * 2.7), d0 + Vector2(-u, u), d0 + Vector2(-u * 2.7, u), d0 + Vector2(-u * 2.7, -u), d0 + Vector2(-u, -u), d0 + Vector2(-u, -u * 2.7)], Color(Ui.PALE, .8), 2, true)
	for k in [4, 6]: draw_circle(at[k], r * .5, Color(Ui.PALE, .75))
	for k in [0, 1, 2, 3]: _face(at[k], r, ctl.pad_name(k))
	# the words, in two columns, each with a line to its button
	var l := []; var rt := []
	for k in [104, 9, 4]: l.append([at[k], ctl.pad_name(k), does(k)])
	l.append([at.L, ctl.name_of("move"), "Walk, steer"])
	if does(7) != "": l.append([at.L, ctl.pad_name(7) + (Words.t(" press") if ctl.kind != "ps" else ""), does(7)])
	for q in [[11, 0, -1], [13, -1, 0], [14, 1, 0], [12, 0, 1]]: if does(q[0]) != "": l.append([d0 + Vector2(q[1], q[2]) * u * 2.0, ctl.pad_name(q[0]), does(q[0])])
	for k in [105, 10, 6, 3, 1, 2, 0]: rt.append([at[k], ctl.pad_name(k), does(k)])
	rt.append([at.R, ctl.name_of("look"), "Look"]); if does(8) != "": rt.append([at.R, ctl.pad_name(8) + (Words.t(" press") if ctl.kind != "ps" else ""), does(8)])
	_words(l.filter(func(q): return q[2] != ""), 0.0, o.x - 10.0, false, h + o.y); _words(rt.filter(func(q): return q[2] != ""), size.x, o.x + w + 10.0, true, h + o.y)

func _words(q: Array, edge: float, inner: float, right: bool, bottom: float) -> void:
	var fs := mini(Ui.size(22), 26); var gap := maxf(fs * 2.35, bottom / maxf(q.size(), 1) * .98); var y := fs * 1.2
	for e in q:
		e[2] = Words.t(e[2])
		var wd := Ui.f_ui.get_string_size(e[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var wn := Ui.f_bold.get_string_size(e[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var x := edge - wd if right else edge; var xn := edge - wn if right else edge
		draw_string(Ui.f_bold, Vector2(xn, y), e[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Ui.AMBER); draw_string(Ui.f_ui, Vector2(x, y + fs * 1.05), e[2], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Ui.PALE)
		var a := Vector2(xn - 10.0 if right else edge + wn + 10.0, y - fs * .34); var k := Vector2(maxf(inner, a.x + 6.0) if not right else minf(inner, a.x - 6.0), a.y); draw_polyline([a, k, e[0]], Color(Ui.AMBER, .42), 1.5, true); draw_circle(e[0], 3.0, Color(Ui.AMBER, .8)); y += gap

func _face(c: Vector2, r: float, t: String) -> void:
	draw_circle(c, r, Color(0, 0, 0, .5)); draw_arc(c, r, 0, TAU, 32, Color(Ui.PALE, .8), 2, true); var q := r * .42
	match t:
		"Cross": draw_line(c - Vector2(q, q), c + Vector2(q, q), Ui.PALE, 2, true); draw_line(c + Vector2(-q, q), c + Vector2(q, -q), Ui.PALE, 2, true)
		"Square": draw_rect(Rect2(c - Vector2(q, q), Vector2(q, q) * 2), Ui.PALE, false, 2)
		"Circle": draw_arc(c, q * 1.1, 0, TAU, 28, Ui.PALE, 2, true)
		"Triangle": draw_polyline([c + Vector2(0, -q * 1.2), c + Vector2(q * 1.2, q * .85), c + Vector2(-q * 1.2, q * .85), c + Vector2(0, -q * 1.2)], Ui.PALE, 2, true)
		_: var fs := int(r * 1.15); var w := Ui.f_bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; draw_string(Ui.f_bold, c + Vector2(-w * .5, fs * .35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Ui.PALE)
