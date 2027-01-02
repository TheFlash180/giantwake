class_name Ui
## Letters, colours and the pieces every screen is made of.

const AMBER := Color(1.0, .68, .30)
const PALE := Color(.95, .92, .85)
const DIM := Color(.95, .92, .85, .58)
const MARKS := [AMBER, Color(.97, .97, .95), Color(.36, .74, 1.0), Color(.45, .93, .45), Color(1.0, .46, .78)]      # amber, white, blue, green, pink
const INK := Color(.035, .042, .05)
static var f_title: Font
static var f_ui: Font
static var f_bold: Font

static func _fonts() -> void:
	if f_title: return
	f_title = load("res://assets/fonts/title.woff2"); f_ui = load("res://assets/fonts/ui.woff2"); f_bold = load("res://assets/fonts/ui_bold.woff2")

static func size(px: float) -> int: return int(px * Game.set_.text)

static func label(text: String, px := 26.0, col := PALE, kind := 0) -> Label:
	_fonts(); var l := Label.new(); l.text = Words.t(text); var s := LabelSettings.new(); s.font = [f_ui, f_title, f_bold][kind]; s.font_size = size(px); s.font_color = col; s.shadow_color = Color(0, 0, 0, .55); s.shadow_size = 6; s.shadow_offset = Vector2(0, 1); s.line_spacing = 3
	s.outline_size = maxi(3, int(s.font_size * .2)); s.outline_color = Color(.03, .05, .07, .72)      # pale words over snow and bright sky
	l.label_settings = s; l.mouse_filter = Control.MOUSE_FILTER_IGNORE; return l

static func box(col: Color, pad := 0.0, radius := 3.0) -> StyleBoxFlat:
	var b := StyleBoxFlat.new(); b.bg_color = col; b.set_corner_radius_all(int(radius)); b.set_content_margin_all(pad); return b

static func theme() -> Theme:
	_fonts(); var t := Theme.new(); t.default_font = f_ui; t.default_font_size = size(28)
	var n := box(Color(0, 0, 0, 0), 10); n.content_margin_left = 22
	var h := box(Color(1.0, .68, .30, .13), 10); h.content_margin_left = 22; h.border_width_left = 4; h.border_color = AMBER
	for c in ["Button"]:
		t.set_stylebox("normal", c, n); t.set_stylebox("hover", c, h); t.set_stylebox("focus", c, h); t.set_stylebox("pressed", c, h); t.set_stylebox("disabled", c, n); t.set_stylebox("hover_pressed", c, h)
		t.set_color("font_color", c, Color(PALE, .74)); t.set_color("font_hover_color", c, PALE); t.set_color("font_focus_color", c, PALE); t.set_color("font_pressed_color", c, AMBER); t.set_color("font_disabled_color", c, Color(PALE, .25))
	var sb := box(Color(PALE, .10), 0, 2); sb.content_margin_left = 3; sb.content_margin_right = 3; var gb := box(Color(AMBER, .6), 0, 2)
	t.set_stylebox("scroll", "VScrollBar", sb); for k in ["grabber", "grabber_highlight", "grabber_pressed"]: t.set_stylebox(k, "VScrollBar", gb)
	return t

static func button(text: String, act: Callable, px := 30.0) -> Button:
	var b := Button.new(); b.text = Words.t(text); b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.add_theme_font_size_override("font_size", size(px)); b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(func(): Sound.play("ui_ok"); act.call()); b.focus_entered.connect(func(): Sound.play("ui_move", Vector3.INF, -6)); b.mouse_entered.connect(b.grab_focus); return b

static func gap(h: float) -> Control: var c := Control.new(); c.custom_minimum_size.y = h; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; return c

static func line(w := 0.0) -> ColorRect: var r := ColorRect.new(); r.color = Color(AMBER, .7); r.custom_minimum_size = Vector2(w, 2); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; return r

static func clock(t: float) -> String: return "%d:%05.2f" % [int(t) / 60, fmod(t, 60.0)]

## a line that is wider than there is room for is broken, never cut off: languages differ by a third in length
static func fit(l: Label, room: float) -> void: if l.autowrap_mode == TextServer.AUTOWRAP_OFF and l.get_minimum_size().x > room: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.custom_minimum_size.x = room

## the picture of a button, drawn for whichever device is in use
class Glyph extends Control:
	var act := "": set = _set_act
	var ctl: Controls
	var s := 40.0
	func _init(a: String, c: Controls, px := 40.0) -> void: act = a; ctl = c; s = px * Game.set_.text; mouse_filter = Control.MOUSE_FILTER_IGNORE; size_flags_vertical = Control.SIZE_SHRINK_CENTER; c.device_changed.connect(_again)
	func _ready() -> void: _again()
	func _set_act(a: String) -> void:
		if a == act: return
		act = a; if is_inside_tree(): _again()
	func _again() -> void:
		var t := ctl.name_of(act); Ui._fonts(); var round_ := _round(t); custom_minimum_size = Vector2(s if round_ else maxf(s, Ui.f_bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, int(s * .56)).x + s * .5), s); queue_redraw()
	func _round(t: String) -> bool: return ctl.pad and (t in ["A", "B", "X", "Y", "Cross", "Square", "Triangle", "Circle"])
	func _draw() -> void:
		var t := ctl.name_of(act); var c := size * .5
		if _round(t):
			var col: Color = {"A": Color("7cc26a"), "B": Color("e2665b"), "X": Color("6ba6e6"), "Y": Color("eac154"), "Cross": Color("8fb4ea"), "Square": Color("e59ac4"), "Triangle": Color("7fd3b4"), "Circle": Color("ea7d74")}[t]
			if ctl.kind == "nintendo": col = Ui.PALE
			draw_circle(c, s * .5, Color(.05, .06, .07, .88)); draw_arc(c, s * .47, 0, TAU, 40, Color(col, .9), 2.0, true); var q := s * .19
			match t:
				"Cross": draw_line(c - Vector2(q, q), c + Vector2(q, q), col, 3, true); draw_line(c + Vector2(-q, q), c + Vector2(q, -q), col, 3, true)
				"Square": draw_rect(Rect2(c - Vector2(q, q), Vector2(q, q) * 2), col, false, 3)
				"Circle": draw_arc(c, q * 1.15, 0, TAU, 32, col, 3, true)
				"Triangle": draw_polyline([c + Vector2(0, -q * 1.2), c + Vector2(q * 1.2, q * .85), c + Vector2(-q * 1.2, q * .85), c + Vector2(0, -q * 1.2)], col, 3, true)
				_: _text(t, col)
		else:
			var sb := Ui.box(Color(.05, .06, .07, .88), 0, s * .2); sb.border_color = Color(Ui.PALE, .6); sb.set_border_width_all(2); draw_style_box(sb, Rect2(Vector2.ZERO, size)); _text(t, Ui.PALE)
	func _text(t: String, col: Color) -> void:
		var fs := int(s * .56); var w := Ui.f_bold.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; draw_string(Ui.f_bold, Vector2((size.x - w) * .5, size.y * .5 + fs * .35), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)

## one line of the options: left and right change it
class Row extends Button:
	var show_: Callable
	var step: Callable
	var drag := false
	func _init(name_: String, show: Callable, change: Callable) -> void:
		text = Words.t(name_); show_ = show; step = change; alignment = HORIZONTAL_ALIGNMENT_LEFT; add_theme_font_size_override("font_size", Ui.size(26)); size_flags_horizontal = Control.SIZE_EXPAND_FILL
		focus_entered.connect(func(): Sound.play("ui_move", Vector3.INF, -6)); mouse_entered.connect(grab_focus); resized.connect(_squeeze)
	## a long name beside a long choice is written a little smaller
	func _squeeze() -> void:
		var v: Variant = show_.call(); var fs := Ui.size(26); var w := func(t: String) -> float: return Ui.f_ui.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var room: float = size.x - 60.0 - (Ui.size(220) + 30.0 + w.call(Words.t(str(v[1]))) if v is Array else maxf(Ui.size(300), Ui.size(150) + w.call(Words.t(str(v))) * .5)); var k: float = clampf(room / maxf(w.call(text), 1.0), .6, 1.0)
		if absf(get_theme_font_size("font_size") - int(fs * k)) > 0: add_theme_font_size_override("font_size", int(fs * k))
	func _gui_input(e: InputEvent) -> void:
		var d := 0
		if e.is_action_pressed("ui_left", true): d = -1
		elif e.is_action_pressed("ui_right", true) or e.is_action_pressed("ui_accept"): d = 1
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT: d = -1 if e.position.x > size.x - Ui.size(330) and e.position.x < size.x - Ui.size(170) else 1
		var bar := size.x - 24.0 - Ui.size(220)
		if e is InputEventMouse and e.button_mask & MOUSE_BUTTON_MASK_LEFT and show_.call() is Array:   # a slider follows the mouse
			if e is InputEventMouseButton: drag = e.position.x > bar - 20.0
			if drag:
				accept_event(); var to := clampf((e.position.x - bar) / Ui.size(220), 0, 1)
				for i in 60:
					var v: float = show_.call()[0]; var s := signf(to - v); step.call(s); var v2: float = show_.call()[0]
					if absf(v2 - to) >= absf(v - to): step.call(-s) if v2 != v else null; break
				queue_redraw(); return
		if d: accept_event(); step.call(d); Sound.play("ui_move"); queue_redraw()
	func _draw() -> void:
		var v: Variant = show_.call(); var on := has_focus(); var col := Ui.PALE if on else Color(Ui.PALE, .74); var fs := Ui.size(26); var right := size.x - 24.0; var y := size.y * .5
		if v is Array:
			var w := float(Ui.size(220)); var tv := Words.t(str(v[1])); draw_string(Ui.f_ui, Vector2(right - w - 24 - Ui.f_ui.get_string_size(tv, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, y + fs * .34), tv, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col); v = v[0]; draw_rect(Rect2(right - w, y - 2, w, 4), Color(Ui.PALE, .2)); draw_rect(Rect2(right - w, y - 2, w * v, 4), Ui.AMBER); draw_circle(Vector2(right - w + w * v, y), 8 if on else 6, Ui.PALE)
		else:
			v = Words.t(str(v)); var tw := Ui.f_ui.get_string_size(v, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; var mid := right - Ui.size(150); draw_string(Ui.f_ui, Vector2(mid - tw * .5, y + fs * .34), v, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
			if on: for sg in [-1.0, 1.0]: var x: float = mid + sg * Ui.size(140); draw_colored_polygon([Vector2(x + sg * 9, y), Vector2(x, y - 8), Vector2(x, y + 8)], Ui.AMBER)
