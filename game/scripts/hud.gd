class_name Hud
extends CanvasLayer
## What is written over the picture while playing. As little as possible.

var main: Node
var ctl: Controls
var root: Control
var pr: HBoxContainer
var pr_a := ""
var pr_t := ""
var pr_seen := 0.0
var hint: HBoxContainer
var hint_id := ""
var hint_t := 0.0
var queue := []
var note_box: VBoxContainer
var note_tw: Tween
var big: VBoxContainer
var big_tw: Tween
var count: HBoxContainer
var count_l: Label
var count_t := 0.0
var bars: Array[ColorRect] = []
var cine := false
var cine_k := 0.0
var black: ColorRect
var time_l: Label
var split_l: Label
var marks: Marks
var words: VBoxContainer
var skip_l: HBoxContainer
var fps_l: Label
var hidden := false
var hearts: Beats

func _init(m: Node) -> void: main = m; ctl = m.ctl; layer = 5

func _ready() -> void:
	root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.theme = Ui.theme(); add_child(root)
	marks = Marks.new(); marks.hud = self; marks.set_anchors_preset(Control.PRESET_FULL_RECT); marks.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(marks)
	hearts = Beats.new(); hearts.hud = self; hearts.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); hearts.position = Vector2(84, -112); hearts.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(hearts)
	for i in 2: var b := ColorRect.new(); b.color = Color.BLACK; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.set_anchors_preset(Control.PRESET_TOP_WIDE if i == 0 else Control.PRESET_BOTTOM_WIDE); root.add_child(b); bars.append(b)
	pr = _row(root, .5, .80); hint = _row(root, .5, .90); skip_l = _row(root, .5, .955); reword(); skip_l.modulate.a = 0
	note_box = VBoxContainer.new(); note_box.position = Vector2(84, 74); note_box.modulate.a = 0; root.add_child(note_box)
	big = VBoxContainer.new(); big.set_anchors_preset(Control.PRESET_FULL_RECT); big.anchor_bottom = .44; big.alignment = BoxContainer.ALIGNMENT_CENTER; big.mouse_filter = Control.MOUSE_FILTER_IGNORE; big.modulate.a = 0; root.add_child(big)
	words = VBoxContainer.new(); words.set_anchors_preset(Control.PRESET_FULL_RECT); words.alignment = BoxContainer.ALIGNMENT_CENTER; words.mouse_filter = Control.MOUSE_FILTER_IGNORE; words.modulate.a = 0; root.add_child(words); _panel(words); _panel(note_box)
	count = HBoxContainer.new(); count.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT); count.position = Vector2(-240, 74); count.add_theme_constant_override("separation", 14); count.modulate.a = 0; root.add_child(count)
	var st := Star.new(); st.custom_minimum_size = Vector2(30, 40); count.add_child(st); count_l = Ui.label("0", 36, Ui.PALE, 2); count.add_child(count_l)
	time_l = Ui.label("", 58, Ui.PALE, 2); time_l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); time_l.position.y = 44; time_l.grow_horizontal = Control.GROW_DIRECTION_BOTH; time_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root.add_child(time_l)
	split_l = Ui.label("", 28, Ui.AMBER, 2); split_l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP); split_l.position.y = 116; split_l.grow_horizontal = Control.GROW_DIRECTION_BOTH; split_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; root.add_child(split_l)
	fps_l = Ui.label("", 20, Ui.DIM); fps_l.position = Vector2(20, 14); root.add_child(fps_l)
	black = ColorRect.new(); black.color = Color.BLACK; black.set_anchors_preset(Control.PRESET_FULL_RECT); black.mouse_filter = Control.MOUSE_FILTER_IGNORE; black.modulate.a = 0; root.add_child(black)
	ctl.device_changed.connect(func(): pr_a = ""; if hint_id != "": _show_hint(hint_id))

func _row(p: Control, x: float, y: float) -> HBoxContainer:
	var h := HBoxContainer.new(); h.anchor_left = x; h.anchor_right = x; h.anchor_top = y; h.anchor_bottom = y; h.grow_horizontal = Control.GROW_DIRECTION_BOTH; h.grow_vertical = Control.GROW_DIRECTION_BOTH; h.add_theme_constant_override("separation", 12); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.modulate.a = 0; p.add_child(h); _panel(h); return h

## a dark panel behind words, for who asks for it
func _panel(c: Container) -> void: c.draw.connect(func():
	if not Game.set_.contrast or c.get_child_count() == 0: return
	var r := Rect2(); for q in c.get_children(): if q is Control and q.size.x > 1.0 and not (q is Label and q.text == ""): var w: float = minf(q.size.x, q.get_minimum_size().x) if q is Label else q.size.x; var x: float = q.position.x + (q.size.x - w) * (.5 if q is Label and q.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else 0.0); var b := Rect2(x, q.position.y, w, q.size.y); r = b if r.size == Vector2.ZERO else r.merge(b)
	c.draw_style_box(Ui.box(Color(.02, .025, .03, .78), 0, 6), r.grow_individual(20, 10, 20, 10)))

## after another language was chosen: what is written once and stays
func reword() -> void: _fill(skip_l, "{jump} hold to skip", 20); pr_a = ""; if hint_id != "": _show_hint(hint_id)

## "{jump} jump" becomes a button picture and a word
func _fill(h: Container, text: String, px := 28.0) -> void:
	for c in h.get_children(): h.remove_child(c); c.queue_free()
	for part in Words.t(text).split("{"):
		if "}" in part:
			var s := part.split("}"); h.add_child(Ui.Glyph.new(s[0], ctl, px * 1.42))
			if s[1].strip_edges() != "": h.add_child(Ui.label(s[1].strip_edges(), px))
		elif part.strip_edges() != "": h.add_child(Ui.label(part.strip_edges(), px))

func prompt(act: String, text: String) -> void:
	pr_seen = .15; if hint_id == "heart": hint_age = 99.0; hint_t = minf(hint_t, 0.0)      # it is right here
	if act != pr_a or text != pr_t: pr_a = act; pr_t = text; _fill(pr, "{%s} %s" % [act, Words.t(text)], 32)

## a lesson stays until it has been tried (or 25 seconds); others wait their turn, but what is right in front of Burr goes first
const DO := {"move": "fwd", "jump": "jump", "roll": "roll", "climb": "roll", "kick": "kick", "pull": "tether", "drive": "roll", "toll": "kick", "force": "kick", "hook": "tether", "map": "map"}
const NOW := ["hurt", "climb", "mag", "clamps", "mite", "kick", "pull", "drive", "toll", "force", "hook", "heart"]
var hint_age := 0.0
func say_hint(id: String, secs := 7.0) -> void:
	if not Game.set_.hints or id == hint_id or not Story.HINTS.has(id): return
	if hint_t > 0.0 and not id in NOW: queue.append([id, secs]); return
	hint_t = secs; hint_age = 0.0; _show_hint(id)
func _lesson(dt: float) -> void:
	if cine or hidden or main.phase != "play" or main.menu.is_open(): return
	if titled(): return      # one thing at a time: a lesson waits for a name to go
	hint_t -= dt; hint_age += dt; if hint_id == "hook" and not main.pl.aim and not main.pl.rope: hint_age = 99.0
	if hint_t > 0.0 and DO.has(hint_id) and hint_age < 25.0:
		if ctl.held(DO[hint_id]) or (hint_id == "move" and ctl.move().length() > .3): hint_t = minf(hint_t, 1.6)
		else: hint_t = maxf(hint_t, 1.7)
	if hint_t <= -.6: hint_id = ""; if queue.size(): var q: Array = queue.pop_front(); say_hint(q[0], q[1])
func _show_hint(id: String) -> void: var t: String = Story.HINTS[id] if not (Game.set_.taps and Story.TAPS.has(id)) else Story.TAPS[id]; hint_id = id; _fill(hint, t if not Game.set_.roll_toggle else t.replace("Hold {roll}", "Press {roll}").replace("Keep {roll} held:", "Stay a wheel:"))

func note(title: String, sub := "") -> void:
	for c in note_box.get_children(): note_box.remove_child(c); c.queue_free()
	note_box.add_child(Ui.label(title, 40, Ui.PALE, 1)); note_box.add_child(Ui.line(64))
	if sub != "": var sl := Ui.label(sub, 26, Color(Ui.PALE, .88)); note_box.add_child(sl); Ui.fit(sl, root.size.x * .5)
	if hint_id in ["kick", "pull", "drive", "toll", "force"]: hint_age = 99.0
	if note_tw: note_tw.kill()
	note_tw = create_tween(); if titled(): note_box.modulate.a = 0.0; note_tw.tween_interval(maxf(.05, big_till - clock))
	note_tw.tween_property(note_box, "modulate:a", 1.0, .35); note_tw.tween_interval(3.6); note_tw.tween_property(note_box, "modulate:a", 0.0, 1.2)

## a name across the middle of the screen
func title(text: String, sub := "", secs := 4.0, act_text := "") -> void:
	for c in big.get_children(): c.queue_free()
	var l := Ui.label(_wide(Words.t(text).to_upper()), 92, Ui.PALE, 1); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; big.add_child(l)
	var ln := CenterContainer.new(); ln.add_child(Ui.line(120)); big.add_child(ln)
	if sub != "": var s := Ui.label(sub, 34, Color(Ui.PALE, .9)); s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; big.add_child(s)
	if act_text != "": big.add_child(Ui.gap(16)); var h := HBoxContainer.new(); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_theme_constant_override("separation", 12); big.add_child(h); _fill(h, act_text, 30)
	big_till = clock + secs + 2.0
	if big_tw: big_tw.kill()
	big_tw = create_tween(); big_tw.tween_property(big, "modulate:a", 1.0, .9); big_tw.tween_interval(secs); big_tw.tween_property(big, "modulate:a", 0.0, 1.4)
var big_till := -1.0
var clock := 0.0
func titled() -> bool: return clock < big_till and not cine
static func _wide(t: String) -> String: return " ".join(t.split("")) if t.length() < 16 else t

## the words on a waystone, or a line of the story
func speak(text: String, by := "", secs := 0.0) -> void:
	for c in words.get_children(): words.remove_child(c); c.queue_free()
	words.alignment = BoxContainer.ALIGNMENT_END; words.offset_bottom = -root.size.y * (.125 if cine else .2)   # low down, clear of what it speaks of
	for ln in Words.t(text).split("\n"): var l := Ui.label(ln, 40, Ui.PALE, 1); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; words.add_child(l); Ui.fit(l, root.size.x * .86)
	if by != "": words.add_child(Ui.gap(12)); var b := Ui.label(by, 28, Ui.AMBER); b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; words.add_child(b)
	_words().tween_property(words, "modulate:a", 1.0, .5)
	if secs > 0.0: words_tw.tween_interval(secs - .5); words_tw.tween_property(words, "modulate:a", 0.0, .8)
var words_tw: Tween
func _words() -> Tween:
	if words_tw: words_tw.kill()
	words_tw = create_tween(); return words_tw
func hush() -> void: _words().tween_property(words, "modulate:a", 0.0, .4)

func sparks(n: int) -> void: count_l.text = str(n); count_t = 3.0

func cinema(on: bool) -> void:
	cine = on
	if not on: return
	hint_t = 0.0; hint_age = 99.0
	for q in queue: main.hinted.erase(q[0])      # what nobody saw may be said again
	queue.clear()
	if note_tw: note_tw.kill()                   # and nothing said a moment ago hangs over the scene
	if big_tw: big_tw.kill()
	note_box.modulate.a = 0.0; big.modulate.a = 0.0; big_till = -1.0

func fade(to: float, secs := .5) -> Tween:
	if clearing: clearing.kill()       # only a fade to clear is ever cut short: others are waited for
	var tw := create_tween(); tw.tween_property(black, "modulate:a", to, secs); clearing = tw if to == 0.0 else null; return tw
var clearing: Tween

func _process(dt: float) -> void:
	clock += dt; cine_k = move_toward(cine_k, 1.0 if cine else 0.0, dt * 1.6); var h := root.size.y * .095 * smoothstep(0, 1, cine_k)
	bars[0].custom_minimum_size.y = h; bars[0].size = Vector2(root.size.x, h); bars[0].position = Vector2.ZERO; bars[1].size = Vector2(root.size.x, h + 1); bars[1].position = Vector2(0, root.size.y - h)
	pr_seen -= dt; pr.modulate.a = move_toward(pr.modulate.a, 1.0 if pr_seen > 0.0 and not cine else 0.0, dt * 6.0)
	_lesson(dt); hint.modulate.a = move_toward(hint.modulate.a, 1.0 if hint_t > 0.0 and not cine and not titled() else 0.0, dt * 3.0)
	count_t -= dt; count.modulate.a = move_toward(count.modulate.a, 1.0 if count_t > 0.0 else 0.0, dt * 3.0)
	skip_l.modulate.a = move_toward(skip_l.modulate.a, .6 if cine and main.can_skip() else 0.0, dt)
	root.visible = not (main.menu and main.menu.is_open()) or main.phase == "title"
	marks.visible = not cine and not hidden; marks.queue_redraw()
	fps_l.visible = Game.set_.timer; if fps_l.visible: fps_l.text = Words.t("%d fps   %.1f ms graphics card   %s") % [Engine.get_frames_per_second(), main.gfx.gpu, Words.t(Gfx.NAMES[main.gfx.level])]

## the hearts: seen only while one is missing, and for a moment after
class Beats extends Control:
	var hud: Hud
	var show_t := 0.0
	var beat := 0.0
	var n := 3.0
	func _process(dt: float) -> void:
		var h: Hearts = hud.main.pl.hearts; if h.n < h.most: show_t = maxf(show_t, 1.5)
		show_t -= dt; beat = maxf(0.0, beat - dt * 2.5); n = move_toward(n, h.n, dt * 4.0)
		modulate.a = move_toward(modulate.a, 1.0 if show_t > 0.0 and Hearts.count() and not hud.cine and not hud.hidden else 0.0, dt * 4.0); visible = modulate.a > .01
		if visible: queue_redraw()
	func _shape(at: Vector2, r: float) -> PackedVector2Array:
		var out := PackedVector2Array()
		for i in 32: var a := TAU * i / 32.0; out.append(at + Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * r / 16.0)
		return out
	func _draw() -> void:
		var k := Ui.size(100) / 100.0
		for i in (hud.main.pl.hearts as Hearts).most:
			var at := Vector2(18 + i * 46, 0) * k; var on := clampf(n - i, 0.0, 1.0); var r := 17.0 * k * (1.0 + beat * .18 * (1.0 if on > 0.0 else 0.0))
			draw_colored_polygon(_shape(at, r + 3.5 * k), Color(.03, .03, .04, .62)); draw_polyline(_shape(at, r) + PackedVector2Array([_shape(at, r)[0]]), Color(Ui.PALE, .55), 1.6 * k, true)
			if on > .02: draw_colored_polygon(_shape(at, r * on), Color(1.0, .42, .22))

class Star extends Control:
	func _draw() -> void:
		var c := size * .5; var p := PackedVector2Array()
		for i in 8: var r := 15.0 if i % 2 == 0 else 5.5; p.append(c + Vector2(sin(i * PI / 4) * r * (.72 if i % 4 == 2 else 1.0), -cos(i * PI / 4) * r))
		draw_colored_polygon(p, Ui.AMBER)

## small marks at the edge of sight that say where the next thing is
class Marks extends Control:
	var hud: Hud
	func _draw() -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null: return
		# the player's own pin first, then the nearest: two that lie the same way are one mark, and numbers never stand on each other
		var eye := cam.global_position; var all: Array = hud.main.goals() if Game.set_.hints else []; all.sort_custom(func(a1, b1): return eye.distance_squared_to(a1.at) < eye.distance_squared_to(b1.at)); var seen: Array[Vector2] = []
		for m: Dictionary in hud.main.way.goals() + all:
			var at: Vector3 = m.at; var d := cam.global_position.distance_to(at); var a := clampf((d - 9.0) / 12.0, 0, 1) * .85
			if a <= .01: continue
			var behind := cam.is_position_behind(at); var s := cam.unproject_position(at); var k := size.x / maxf(get_viewport_rect().size.x, 1.0); s *= k
			var c := size * .5; var e := size * .5 - Vector2(70, 80)
			if behind: s = c - (s - c); s = c + (s - c).normalized() * 9999.0 if (s - c).length() > 1.0 else c + Vector2(0, 9999)
			# kept above the line where the lessons are
			var o := s - c; var over := maxf(absf(o.x) / e.x, absf(o.y) / (e.y if o.y < 0.0 else size.y * .24)); if over > 1.0: o /= over; a *= .8
			s = c + o; var mk: int = Game.set_.mark; var col: Color = Color(m.get("col", Ui.AMBER) if mk == 0 or m.get("col") == Ui.PALE or m.has("way") else Ui.MARKS[mk], a); var q := 8.0
			if not m.has("way") and seen.any(func(v): return absf(v.x - s.x) < 15.0 and absf(v.y - s.y) < 18.0): continue
			var told := d > 30.0 and not seen.any(func(v): return absf(v.x - s.x) < 78.0 and absf(v.y - s.y) < 44.0); seen.append(s)
			if m.has("way"):      # a pin, not a diamond: this one is the player's own
				var pin := func(r: float, tip: float, cl: Color) -> void: draw_circle(s + Vector2(0, -7), r, cl); draw_colored_polygon([s + Vector2(-r * .82, -4.0), s + Vector2(r * .82, -4.0), s + Vector2(0, tip)], cl)
				pin.call(10.5, 13.5, Color(.03, .03, .04, a * .7)); pin.call(8.0, 10.0, col); draw_circle(s + Vector2(0, -7), 3.0, Color(.03, .03, .04, a))
				if told: draw_string(Ui.f_ui, s + Vector2(-40, 34), "%d m" % int(round(d / 10.0) * 10), HORIZONTAL_ALIGNMENT_CENTER, 80, Ui.size(19), Color(Ui.PALE, a * .9))
				continue
			draw_colored_polygon([s + Vector2(0, -q * 1.4), s + Vector2(q, 0), s + Vector2(0, q * 1.4), s + Vector2(-q, 0)], Color(0, 0, 0, a * .45)); draw_polyline([s + Vector2(0, -q * 1.4), s + Vector2(q, 0), s + Vector2(0, q * 1.4), s + Vector2(-q, 0), s + Vector2(0, -q * 1.4)], col, 2.0, true)
			if m.get("fill", false): draw_circle(s, 3.0, col)
			if told: var t := "%d m" % int(round(d / 10.0) * 10); draw_string(Ui.f_ui, s + Vector2(-40, 32), t, HORIZONTAL_ALIGNMENT_CENTER, 80, Ui.size(19), Color(Ui.PALE, a * .8))
