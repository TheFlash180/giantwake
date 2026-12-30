class_name Menu
extends CanvasLayer
## Title, pause, map, journal, paint, options, credits. Every page works with a controller, keys or a mouse.

var main: Node
var ctl: Controls
var root: Control
var shade: ColorRect
var body: Control
var foot: HBoxContainer
var page := ""
var stack: Array[String] = []
var tab := 0
var remember := {}
var tw: Tween
var paint_a := 0.0
var tip: Label                 # what the chosen option does
var keys_: Array[String] = []  # the options on this page
var rep := 0.0
const TABS := {"options": ["Picture", "Sound", "Play", "Comfort", "Controls"], "journal": ["Journey", "Words", "Runs"]}

func _init(m: Node) -> void: main = m; ctl = m.ctl; layer = 10; process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	root = Control.new(); root.set_anchors_preset(Control.PRESET_FULL_RECT); root.theme = Ui.theme(); add_child(root); root.visible = false
	shade = ColorRect.new(); shade.set_anchors_preset(Control.PRESET_FULL_RECT); shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new(); sh.code = "shader_type canvas_item; uniform float full = 0.0; void fragment(){ float a = mix(smoothstep(.62, .0, UV.x) * .80, .86, full); COLOR = vec4(.022, .028, .034, a + .10); }"
	var m := ShaderMaterial.new(); m.shader = sh; shade.material = m; root.add_child(shade)
	body = Control.new(); body.set_anchors_preset(Control.PRESET_FULL_RECT); body.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(body)
	foot = HBoxContainer.new(); foot.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); foot.offset_top = -92; foot.offset_left = 110; foot.add_theme_constant_override("separation", 12); root.add_child(foot)
	tip = Ui.label("", 24, Ui.DIM); tip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT); tip.offset_left = 132; tip.offset_top = -142; tip.offset_bottom = -108; root.add_child(tip)
	ctl.device_changed.connect(func(): if page != "": _foot(); _mouse(); if page == "options" and tab == 4 and ctl.catching == "": _again.call_deferred())
	ctl.caught.connect(func(_c, _p): if page == "options": _build())
	Updates.turned.connect(func(): if page in ["title", "pause", "update"]: _again.call_deferred())
	root.resized.connect(func(): if page != "": _again.call_deferred())

func _again() -> void: if page != "": _keep(); _build()

func is_open() -> bool: return page != ""

## away from the game: stop it, and be quiet if that is wanted
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and not Game.testing and main:
		if not Game.set_.back_sound: AudioServer.set_bus_mute(0, true)
	elif w == NOTIFICATION_APPLICATION_FOCUS_IN: AudioServer.set_bus_mute(0, false)

## a held stick or cross keeps going, as a held key does
func _process(dt: float) -> void:
	if page == "" or not ctl.pad or ctl.catching != "" or main.photo_on: return
	for a in ["ui_down", "ui_up", "ui_left", "ui_right"]:
		if Input.is_action_pressed(a):
			rep += dt
			if rep > .45: rep -= .09; var e := InputEventAction.new(); e.action = a; e.pressed = true; get_viewport().push_input(e)
			return
	rep = 0.0

func _mouse() -> void:
	if Game.testing: return
	Input.mouse_mode = (Input.MOUSE_MODE_HIDDEN if ctl.pad else Input.MOUSE_MODE_VISIBLE) if page != "" else Input.MOUSE_MODE_CAPTURED

func open(p: String, forget := false) -> void:
	if page != "": _keep(); if forget: stack.clear()
	else: stack.clear()
	if page != "" and not forget: stack.append(page)
	if page == "" and p != "title": Sound.play("ui_open"); Sound.muffle(true)
	page = p; tab = remember.get(p + "_tab", 0); main.pause_world(main.phase != "title"); main.hud.root.visible = main.phase == "title"; root.visible = true; _build(); _mouse()

func _keep() -> void:
	var f := get_viewport().gui_get_focus_owner(); if f and body.is_ancestor_of(f): remember[page + str(tab)] = f.get_meta("n", 0)

func back() -> void:
	if page == "title": return
	if main.bench: main.bench.stop = true
	Sound.play("ui_back"); _keep()
	if stack.is_empty(): close()
	else: page = stack.pop_back(); tab = remember.get(page + "_tab", 0); _build(); _mouse()

func close() -> void:
	page = ""; stack.clear(); root.visible = false; main.hud.root.visible = true; Sound.muffle(false); main.pause_world(false); _mouse(); Game.save_options()
	for a in ["jump", "kick", "recall", "use"]: Input.action_release(a)
	ctl.deafen()

func _input(e: InputEvent) -> void:
	if page == "" or ctl.catching != "" or main.photo_on: return
	if e.is_action_pressed("ui_cancel") or (e.is_action_pressed("pause") and page != "title") or (page == "map" and e.is_action_pressed("map")):
		get_viewport().set_input_as_handled(); back()
	elif TABS.has(page) and (e.is_action_pressed("tab_l") or e.is_action_pressed("tab_r")):
		get_viewport().set_input_as_handled(); _tab(posmod(tab + (1 if e.is_action_pressed("tab_r") else -1), TABS[page].size()))
	elif page == "map" and (e.is_action_pressed("tab_l") or e.is_action_pressed("tab_r")):   # every place in turn
		get_viewport().set_input_as_handled(); var bs := body.get_children().filter(func(c): return c is Button)
		if bs.size(): bs[posmod(bs.find(get_viewport().gui_get_focus_owner()) + (1 if e.is_action_pressed("tab_r") else -1), bs.size())].grab_focus()
	elif get_viewport().gui_get_focus_owner() == null and (e.is_action_pressed("ui_down") or e.is_action_pressed("ui_up") or e.is_action_pressed("ui_accept")): _focus()

func _tab(i: int) -> void: _keep(); tab = i; remember[page + "_tab"] = i; Sound.play("ui_move"); _build()

# --- building a page ----------------------------------------------------------------
var n_ := 0
func _build() -> void:
	for c in body.get_children(): body.remove_child(c); c.queue_free()
	n_ = 0; tip.text = ""; tip.label_settings.font_size = Ui.size(24); keys_.clear(); (shade.material as ShaderMaterial).set_shader_parameter("full", 1.0 if page in ["map", "credits"] else (.62 if page in ["options", "journal"] else 0.0))
	main.paint_view(page == "paint"); call("_p_" + page); _foot(); _focus()
	body.modulate.a = 0.0; body.position.x = -16; if tw: tw.kill()
	tw = create_tween().set_parallel().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS); tw.tween_property(body, "modulate:a", 1.0, .16); tw.tween_property(body, "position:x", 0.0, .2).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _focus() -> void:
	var want: int = remember.get(page + str(tab), 0); var firstb: Control = null
	for c in body.find_children("*", "Button", true, false):
		if c.disabled or c.focus_mode == Control.FOCUS_NONE: continue
		if firstb == null: firstb = c
		if c.get_meta("n", -1) == want: firstb = c; break
	if firstb: (func(): if is_instance_valid(firstb) and firstb.is_inside_tree(): firstb.grab_focus()).call_deferred()

func _foot() -> void:
	for c in foot.get_children(): foot.remove_child(c); c.queue_free()
	var l := [["ok_", {"options": "Change", "map": "Travel"}.get(page, "Select")]]
	if page == "journal": l.clear()
	if page != "title": l.append(["back_", "Back"])
	if TABS.has(page) or page == "map": l.append(["tab_l", ""]); l.append(["tab_r", "Next place" if page == "map" else "Page"])
	for k in l:
		foot.add_child(Ui.Glyph.new(k[0], ctl, 32)); if k[1] != "": foot.add_child(Ui.label(k[1], 22, Ui.DIM)); foot.add_child(_wide(18))

func _wide(w: float) -> Control: var c := Control.new(); c.custom_minimum_size.x = w; return c
func _col(x := 110.0, y := 130.0, w := 620.0) -> VBoxContainer:
	var v := VBoxContainer.new(); v.position = Vector2(x, y); v.custom_minimum_size.x = w; v.size.x = w; v.add_theme_constant_override("separation", 4); body.add_child(v); return v
func _head(v: Container, text: String) -> void: v.add_child(Ui.label(text, 60, Ui.PALE, 1)); v.add_child(Ui.gap(4)); var h := HBoxContainer.new(); h.add_child(Ui.line(70)); v.add_child(h); v.add_child(Ui.gap(22))
func _b(v: Container, text: String, act: Callable, px := 32.0) -> Button: var b := Ui.button(text, act, px); b.set_meta("n", n_); n_ += 1; v.add_child(b); return b
func _tabs(v: Container) -> void:
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 26); v.add_child(h)
	for i in TABS[page].size():
		var b := Button.new(); b.text = TABS[page][i]; b.flat = true; b.focus_mode = Control.FOCUS_NONE; b.add_theme_font_size_override("font_size", Ui.size(28)); b.add_theme_color_override("font_color", Ui.AMBER if i == tab else Color(Ui.PALE, .5)); b.pressed.connect(_tab.bind(i)); h.add_child(b)
	v.add_child(Ui.gap(14))
func _scroll(v: Container, h: float) -> VBoxContainer:
	var s := ScrollContainer.new(); s.custom_minimum_size = Vector2(v.custom_minimum_size.x, h); s.follow_focus = true; s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; v.add_child(s)
	var q := VBoxContainer.new(); q.size_flags_horizontal = Control.SIZE_EXPAND_FILL; q.add_theme_constant_override("separation", 2); s.add_child(q); return q
func _hh() -> float: return root.size.y

func _p_title() -> void:
	var v := _col(110, _hh() * .24)
	v.add_child(Ui.label("GIANTWAKE", 128, Ui.PALE, 1)); var h := HBoxContainer.new(); h.add_child(Ui.line(120)); v.add_child(h); v.add_child(Ui.gap(44))
	if Game.started(): _b(v, "Continue", main.begin.bind(false), 38); _b(v, "New journey", _fresh)
	else: _b(v, "Begin", main.begin.bind(false), 38)
	if range(1, Game.SLOTS + 1).any(func(i): return i != Game.set_.slot and Game.used(i)): _b(v, "Journeys", open.bind("journeys"))
	_b(v, "Options", open.bind("options")); _b(v, "Credits", open.bind("credits")); _b(v, "Quit", main.quit); _update_line(v)
	if Trouble.found: v.add_child(Ui.gap(10)); var tb := Ui.button("The game stopped by itself last time", open.bind("trouble"), 26); tb.set_meta("n", 91); v.add_child(tb)
	var ver := Ui.label("Version " + str(ProjectSettings.get_setting("application/config/version")), 20, Color(Ui.PALE, .7)); ver.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT); ver.position += Vector2(-40, -30); ver.grow_horizontal = Control.GROW_DIRECTION_BEGIN; body.add_child(ver)

## a new journey goes where nothing is lost; only when all three are in use must one make room
func _fresh() -> void:
	for i in range(1, Game.SLOTS + 1): if not Game.used(i): _go(i); return
	open("room")
func _go(i: int) -> void:
	if i == Game.set_.slot: main.begin()
	else: Game.choose(i); main.restart()
func _slots(v: Container, act: Callable) -> void:
	for i in range(1, Game.SLOTS + 1):
		var t := Game.tell(i); var b := _b(v, "Journey %d" % i, act.bind(i), 36); b.set_meta("slot", i); _say(b, ("The one you played last." if i == Game.set_.slot else "") if t != "" else "Nobody has set out here yet.")
		var m := MarginContainer.new(); m.add_theme_constant_override("margin_left", 22); m.add_child(Ui.label(t if t != "" else "New", 26, Ui.AMBER if i == Game.set_.slot else Ui.DIM)); v.add_child(m); v.add_child(Ui.gap(12))
func _p_journeys() -> void: var v := _col(110, _hh() * .2, 760); _head(v, "Journeys"); _slots(v, _go); _b(v, "Back", back, 28)
func _p_room() -> void:
	var v := _col(110, _hh() * .16, 760); _head(v, "All three are in use"); v.add_child(Ui.label("Which one should begin again?", 28, Ui.DIM)); v.add_child(Ui.gap(14)); _slots(v, func(i): again_ = i; open("sure")); _b(v, "None, go back", back, 28)
var again_ := 1

func _p_sure() -> void:
	var v := _col(110, _hh() * .3); _head(v, "Begin journey %d again?" % again_); var l := Ui.label("The giants go back to sleep. Your run times and paints stay.", 28, Ui.DIM); v.add_child(l); v.add_child(Ui.gap(24))
	_b(v, "No, go back", back); _b(v, "Yes, begin again", func(): Game.choose(again_); Game.new_game(); main.restart())

func _p_pause() -> void:
	var v := _col(110, _hh() * (.13 if Updates.state in [Updates.NONE, Updates.LOOKING] or Game.set_.text < 1.1 else .03)); _head(v, "Resting"); v.add_child(Ui.label(main.goal_text(), 26, Ui.AMBER)); v.add_child(Ui.gap(14)); _b(v, "Carry on", close, 38); _b(v, "Map", open.bind("map")); _b(v, "Journal", open.bind("journal")); _b(v, "Paint", open.bind("paint")); _b(v, "Take a photo", main.photo.bind(true))
	_b(v, "Options", open.bind("options")); _b(v, "Leave to title", func(): Game.save_game(); main.restart()); _b(v, "Quit the game", main.quit); _update_line(v)

## one more line under the others, only while there is something new
func _update_line(v: Container) -> void:
	var u := Updates; if not u.state in [u.FOUND, u.LOADING, u.READY, u.STUCK]: return
	v.add_child(Ui.gap(10)); var b := Ui.button("Update to %s" % u.new_.version, open.bind("update"), 30); b.add_theme_color_override("font_color", Ui.AMBER); b.set_meta("n", 90); v.add_child(b)

func _p_trouble() -> void:
	var v := _col(110, _hh() * .2, 860); _head(v, "Sorry about last time")
	v.add_child(Ui.label("The game did not close in the usual way. Your journey is kept.\n\nA small file, trouble.txt, says what it was doing.\nSend it to whoever gave you the game, and it can be repaired.\nYour name is not in it, and it never goes anywhere by itself.", 27, Color(Ui.PALE, .88))); v.add_child(Ui.gap(22))
	if Trouble.early >= 2: v.add_child(Ui.label("It had trouble starting, so it now uses the lightest picture.\nOptions, Picture has the others.", 26, Ui.AMBER)); v.add_child(Ui.gap(14))
	_b(v, "Open the folder", func(): Trouble.found = false; if main.trouble: main.trouble.show_folder(), 34); _b(v, "Not now", func(): Trouble.found = false; back())

func _p_update() -> void:
	if is_instance_valid(Updates.toast): Updates.toast.queue_free()
	var u := Updates; var nw: String = u.new_.get("version", ""); var mb := " (%d MB)" % roundi(u.new_.get("size", 0) / 1048576.0)
	var v := _col(110, _hh() * .13, 900); _head(v, "Giantwake %s" % nw if nw != "" else "Up to date")
	if nw == "" or u.state == u.NONE: _b(v, "Back", back); return
	if u.missed(): v.add_child(Ui.label("The last try did not go in. Nothing is lost, and you can try again.", 26, Ui.AMBER)); v.add_child(Ui.gap(12))
	for s in u.new_.notes: v.add_child(Ui.label("·  " + s, 27, Color(Ui.PALE, .88)))
	v.add_child(Ui.gap(22))
	if u.by_hand: _b(v, "Open the download page", func(): OS.shell_open(u.HOME + "/latest"), 36); _b(v, "Back", back); return
	match u.state:
		u.FOUND:
			_say(_b(v, "Update now" + mb, u.begin.bind("now"), 36), "The game closes, updates and opens again. Your journey is kept.")
			_say(_b(v, "Update when I close the game" + mb, func(): u.begin("close"); back()), "It is fetched while you play and goes in after you leave. Your journey is kept.")
			_say(_b(v, "Not now", func(): u.later(); back()), "Your version goes on working. The choice stays in this menu.")
		u.LOADING:
			var l := Ui.label("", 27, Ui.PALE); var bar := ColorRect.new(); bar.color = Color(Ui.PALE, .14); bar.custom_minimum_size = Vector2(620, 6); bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; var k := ColorRect.new(); k.color = Ui.AMBER; k.size = Vector2(0, 6); bar.add_child(k)
			v.add_child(l); v.add_child(Ui.gap(8)); v.add_child(bar); v.add_child(Ui.gap(20))
			var show_ := func(): k.size.x = 620.0 * u.share(); l.text = "Fetching the update: %d%%" % int(u.share() * 100.0) + ("" if u.plan == "now" else ".  You can go on playing.")
			show_.call(); var t := Timer.new(); t.wait_time = .1; t.autostart = true; t.timeout.connect(show_); bar.add_child(t)
			if u.plan == "now": _say(_b(v, "Go on playing, update when I close the game", func(): u.begin("close"); back(), 32), "Going back does the same.")
			else: _say(_b(v, "Update now, as soon as it is here", u.begin.bind("now"), 32), "The game closes, updates and opens again. Your journey is kept."); _b(v, "Back", back)
			_b(v, "Stop", func(): u.later(); back())
		u.READY:
			v.add_child(Ui.label("It is here, and goes in when you close the game.", 27, Ui.PALE)); v.add_child(Ui.gap(10))
			_say(_b(v, "Back", back, 34), ""); _say(_b(v, "Update now", u.begin.bind("now")), "The game closes, updates and opens again. Your journey is kept.")
		u.STUCK:
			v.add_child(Ui.label(u.last_fail + " What has arrived is kept.", 27, Ui.PALE)); v.add_child(Ui.gap(10))
			_b(v, "Try again", func(): u.begin(u.plan if u.plan != "" else "now"), 36); _b(v, "Open the download page", func(): OS.shell_open(u.HOME + "/latest")); _b(v, "Not now", func(): u.later(); back())

## the speed test: what it is, then only a thin bar while it runs, then what came out
func _p_bench() -> void:
	if main.bench:
		var w := _col(110, _hh() - 210, 620); var l := Ui.label("Speed test", 27, Ui.PALE); var bar := ColorRect.new(); bar.color = Color(Ui.PALE, .14); bar.custom_minimum_size = Vector2(620, 6); bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN; var k := ColorRect.new(); k.color = Ui.AMBER; k.size = Vector2(0, 6); bar.add_child(k)
		w.add_child(l); w.add_child(Ui.gap(8)); w.add_child(bar); w.add_child(Ui.gap(8)); _b(w, "Stop", back, 26)
		var t := Timer.new(); t.wait_time = .5; t.autostart = true; t.timeout.connect(func(): if main.bench: k.size.x = 620.0 * main.bench.done); bar.add_child(t); return
	var v := _col(110, _hh() * .13, 900); _head(v, "Speed test"); var go := func(): main.speed_test()
	if main.benched.is_empty():
		v.add_child(Ui.label("Four views in all four qualities, then one view again and again with one thing left out. It takes about a minute and a half. Leave the game alone meanwhile.", 27, Color(Ui.PALE, .88))); v.add_child(Ui.gap(22)); _b(v, "Start", go, 36); _b(v, "Back", back); return
	for r in main.benched: _info(v, r[0] + (" (chosen now)" if r[0] == Gfx.NAMES[main.gfx.level] else ""), "%d pictures a second, slowest 1 in 100: %d" % [r[1], roundi(1000.0 / maxf(r[2], .01))], true)
	v.add_child(Ui.gap(16)); _say(_b(v, "Open the folder with the report", main.gauge.show_folder, 32), "The file speed_test.txt says it all in full. Send it along with what you think of the game: it is never sent by itself."); _b(v, "Once more", go, 28); _b(v, "Back", back, 28)

func _p_credits() -> void:
	var v := _col(110, 110, 1200); _head(v, "Credits")
	for l in Story.ENDING.slice(7): v.add_child(Ui.label(l, 28, Ui.PALE) if l != "" else Ui.gap(14))
	v.add_child(Ui.gap(20)); _b(v, "Back", back)

func _p_paint() -> void:
	var v := _col(110, 110, 560); _head(v, "Paint"); var s := _scroll(v, _hh() - 420)
	for i in Story.PAINTS.size():
		var p: Array = Story.PAINTS[i]; var ok: bool = main.has_paint(i); var b := _b(s, p[0] + ("" if ok else ("   everything" if i == Rest.paint() else "   %d sparks" % p[3] if p[3] else "   %d gold runs" % p[4])), func(): Game.S.paint = i; Game.dirty = true; main.apply_paint(); _build(), 28)
		b.disabled = not ok; b.focus_mode = Control.FOCUS_ALL if ok else Control.FOCUS_NONE; if Game.S.paint == i: b.add_theme_color_override("font_color", Ui.AMBER)
		b.focus_entered.connect(func(): main.try_paint(i))

func _p_journal() -> void:
	var v := _col(110, 100, 900); _head(v, "Journal"); _tabs(v); var s := _scroll(v, _hh() - 420)
	if tab == 0:
		var n: int = Game.S.sparks.size()
		for id in Game.ORDER: var on: bool = Game.is_awake(id); _info(s, id.capitalize() if on or id in Game.S.met else "?", (Story.TITLES[id] + "   gave you " + Story.GIFT[id][0].to_lower()) if on else ("asleep" if id in Game.S.met else "not yet found"), on)
		s.add_child(Ui.gap(16)); _info(s, "The whole journey", "%d%%" % Rest.percent(main), true); _info(s, "Sparks", "%d of %d" % [n, main.spark_total()], n > 0)
		for g in Game.GIFTS: _info(s, "   at %d sparks" % g[0], g[2] if n >= g[0] else g[2].get_slice(":", 0), n >= g[0])
		s.add_child(Ui.gap(16)); _info(s, "Mites knocked off", str(Game.S.mites), true); _info(s, "Time on the road", "%d h %02d min" % [int(Game.S.played) / 3600, (int(Game.S.played) / 60) % 60], true)
	elif tab == 1:
		for i in Story.STONES.size():
			var on: bool = ("stone%d" % i) in Game.S.stones; _info(s, Story.STONES[i][2].replace("\n", " ") if on else "A stone you have not read yet", "", on)
	else:
		for i in Story.RUNS.size():
			var k: String = "run%d" % i; var t: float = Game.S.times.get(k, 0.0); _info(s, Story.RUNS[i][0], _time(t, main.runs.medal(i, t) if t > 0.0 else 0, main.runs.par(i), "not yet run"), t > 0.0)
		for id in Game.ORDER: if Game.is_awake(id): var t2: float = Game.S.times.get("climb_" + id, 0.0); _info(s, "Up " + id.capitalize() + ", ground to heart", _time(t2, main.runs.climb_medal(id), Runs.CLIMBS[id], "not yet timed"), t2 > 0.0)

## a time, its medal, and what the next one needs
func _time(t: float, m: int, p: Array, none: String) -> String:
	return (Ui.clock(t) + "   " + ["finished", "bronze", "silver", "gold"][m] if t > 0.0 else none) + ("      %s %s" % [["bronze", "silver", "gold"][m], Ui.clock(p[2 - m])] if m < 3 else "")

func _info(v: Container, a: String, b: String, on: bool) -> void:
	var r := Button.new(); r.set_meta("n", n_); n_ += 1; r.custom_minimum_size.y = Ui.size(44); r.focus_mode = Control.FOCUS_ALL; r.alignment = HORIZONTAL_ALIGNMENT_LEFT; r.text = a; r.add_theme_font_size_override("font_size", Ui.size(24)); r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if b == "" else TextServer.AUTOWRAP_OFF
	if not on: r.add_theme_color_override("font_color", Color(Ui.PALE, .35)); r.add_theme_color_override("font_focus_color", Color(Ui.PALE, .5))
	r.mouse_entered.connect(r.grab_focus); v.add_child(r)
	if b != "": var l := Ui.label(b, 24, Color(Ui.AMBER if on else Ui.PALE, .9 if on else .4)); l.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); l.offset_right = -24; l.grow_horizontal = Control.GROW_DIRECTION_BEGIN; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; r.add_child(l)

# --- options --------------------------------------------------------------------------
func _pick(v: Container, name_: String, k: String, vals: Array, names: Array, done := Callable()) -> void:
	keys_.append(k); _row(v, name_, func(): var i := vals.find(Game.set_[k]); return names[i] if i >= 0 else str(Game.set_[k]), func(d): var i := maxi(0, vals.find(Game.set_[k])); Game.set_[k] = vals[posmod(i + d, vals.size())]; if done.is_valid(): done.call())
func _slide(v: Container, name_: String, k: String, lo: float, hi: float, st: float, done := Callable(), say := "%") -> void:
	keys_.append(k); _row(v, name_, func(): return [clampf((Game.set_[k] - lo) / (hi - lo), 0, 1), ("%d" % roundi(Game.set_[k] * (100.0 if say == "%" else 1.0))) + say], func(d): Game.set_[k] = clampf(snappedf(Game.set_[k] + d * st, st), lo, hi); if done.is_valid(): done.call())
func _row(v: Container, name_: String, show_: Callable, ch: Callable) -> void: var r := Ui.Row.new(name_, show_, ch); r.set_meta("n", n_); n_ += 1; r.custom_minimum_size.y = Ui.size(48); v.add_child(r); _say(r, Story.TIPS.get(keys_.back() if keys_.size() else "", ""))
func _say(b: Control, t: String) -> void: b.focus_entered.connect(func(): tip.text = t)
func _apply_all() -> void: root.theme = Ui.theme(); main.gfx.set_quality(Game.set_.quality); main.apply_play(); Sound.volumes()

func _p_options() -> void:
	var v := _col(110, 100, 860); _head(v, "Options"); _tabs(v); var s := _scroll(v, _hh() - 300 - Ui.size(160)); var on := [true, false]; var yn := ["On", "Off"]; var g: Gfx = main.gfx
	match tab:
		0:
			_pick(s, "Quality", "quality", [-1, 0, 1, 2, 3], ["Automatic", "Low", "Medium", "High", "Ultra"], func(): g.set_quality(Game.set_.quality))
			_pick(s, "3D resolution", "scale", [-1.0, .5, .6, .67, .77, .88, 1.0], ["Automatic", "50%", "60%", "67%", "77%", "88%", "100%"], g.apply)
			_pick(s, "Window", "window", [0, 2, 1], ["Borderless", "Exclusive", "Window"], g.apply); _pick(s, "V-Sync", "vsync", [1, 0], yn, g.apply); _pick(s, "Frame rate limit", "fps", [0, 30, 40, 60, 90, 120, 144, 165, 240], ["No limit", "30", "40", "60", "90", "120", "144", "165", "240"], g.apply)
			_slide(s, "Field of view", "fov", 56, 110, 2, main.apply_play, "°"); _slide(s, "Brightness", "bright", .7, 1.4, .05, main.apply_play); _pick(s, "Show the frame rate", "timer", on, yn)
			_say(_b(s, "Speed report", main.gauge.show_folder, 26), "Opens the folder with speed.txt: how smoothly the game ran here, and where it did not. It is never sent anywhere.")
			var bt := _b(s, "Speed test", open.bind("bench"), 26); bt.disabled = main.phase != "title"; _say(bt, "A minute and a half of the same views for everybody, in every quality. It shows what this computer can do.")
			if bt.disabled: bt.text = "Speed test (from the first screen)"
		1:
			for k in [["Everything", "master"], ["Music", "music"], ["Effects", "effects"], ["Giants", "voices"]]: _slide(s, k[0], k[1], 0, 1, .05, Sound.volumes)
			_pick(s, "Sound when the game is behind another window", "back_sound", on, yn)
		2:
			_slide(s, "Mouse speed", "sens", .2, 3, .1, main.apply_play); _slide(s, "Stick speed", "pad_sens", .3, 2.5, .1, main.apply_play); _pick(s, "Invert camera up and down", "invert", on, yn, main.apply_play); _pick(s, "Invert camera left and right", "invert_x", on, yn, main.apply_play)
			_slide(s, "Wheel steering", "steer", .5, 2, .1, main.apply_play); _slide(s, "Speed on the giants", "road_speed", .6, 1.4, .1, main.apply_play); _slide(s, "Keeps to the middle", "keep", 0, 1.5, .25, main.apply_play); _slide(s, "Camera follows the wheel", "assist", 0, 1.5, .25, main.apply_play); _pick(s, "Wheel button", "roll_toggle", [false, true], ["Hold", "Press once"]); _pick(s, "Tether and glide", "taps", [false, true], ["Hold", "Press once"]); _pick(s, "New versions", "updates", ["ask", "auto", "off"], ["Tell me", "Update by itself", "Do not look"]); _pick(s, "Hints and marks", "hints", on, yn)
		3:
			_pick(s, "Size of the letters", "text", [.85, 1.0, 1.2, 1.4], ["Small", "Normal", "Large", "Very large"], func(): root.theme = Ui.theme(); _keep(); _build.call_deferred()); _pick(s, "Dark panel behind words", "contrast", on, yn)
			_slide(s, "Camera shake", "shake", 0, 1, .1, main.apply_play); _pick(s, "Colour of the marks", "mark", [0, 1, 2, 3, 4], ["Amber", "White", "Blue", "Green", "Pink"]); _pick(s, "View leans on magnet roads", "tilt", [1.0, .5, 0.0], ["Full", "Half", "Level"], main.apply_play); _slide(s, "Speed widens the view", "rush", 0, 1, .1, main.apply_play); _slide(s, "Lightning flashes", "flashes", 0, 1, .1); _slide(s, "Rumble", "rumble", 0, 1, .1, func(): ctl.rumble(.6, .6, .15))
		4:
			var how := "Choose one, then press its new button. If another move had it, the two swap." if ctl.pad else "Choose one, then press its new key or mouse button. If another move had it, the two swap."
			if ctl.pad: var pv := PadView.new(ctl); body.add_child(pv); pv.position = Vector2(1030, 210); pv.size = Vector2(root.size.x - 1110, 560)
			for a in ctl.LABELS:
				var p := ctl.pad
				if p and ctl.code(a, 2) < 0: continue
				var b := _b(s, ctl.LABELS[a], func(): pass, 26); _say(b, how); var c: int = ctl.code(a, 2 if p else 0); var k2: int = 0 if p else ctl.code(a, 1); var l := Ui.label(ctl.pad_name(c) + (" press" if c in [JOY_BUTTON_LEFT_STICK, JOY_BUTTON_RIGHT_STICK] and ctl.kind != "ps" else "") if p else ctl.key_name(c) + ("  or  " + ctl.key_name(k2) if k2 else ""), 24, Ui.AMBER); l.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE); l.offset_right = -24; l.grow_horizontal = Control.GROW_DIRECTION_BEGIN; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; b.add_child(l)
				b.pressed.connect(func(): l.text = ("press a button   (%s: leave it)" % ctl.pad_name(JOY_BUTTON_START)) if p else "press a key   (Esc: leave it)"; _wait_catch(a, p))
			_b(s, "Reset all keys and buttons", func(): ctl.reset_binds(); _build(), 26)
	if tab < 4: _say(_b(s, "Reset this page", _reset.bind(keys_.duplicate()), 26), "")

func _reset(ks: Array) -> void:
	for k in ks: Game.set_[k] = Game.first_[k]
	_apply_all(); _build()

func _wait_catch(a: String, p: bool) -> void:
	await get_tree().create_timer(.25, true).timeout
	if page == "options" and tab == 4 and ctl.catching == "": _keep(); ctl.catching_pad = p; ctl.catching = a   # still on this page?

# --- the map ---------------------------------------------------------------------------
func _p_map() -> void:
	var sz := _hh() - 150.0; var m := MapView.new(); m.menu = self; m.size = Vector2(sz, sz); m.position = Vector2((root.size.x - sz) * .5, 46); body.add_child(m)
	var spots: Array = main.travel_spots(); var info := Ui.label("", 28); info.position = Vector2((root.size.x + sz) * .5 + 40, _hh() * .4); body.add_child(info); var sub := Ui.label("", 22, Ui.DIM); sub.position = info.position + Vector2(0, 44); body.add_child(sub)
	var h := Ui.label("Map", 60, Ui.PALE, 1); h.position = Vector2(110, 100); body.add_child(h); var gl := Ui.label(main.goal_text(), 24, Ui.AMBER); gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; body.add_child(gl); gl.position = Vector2(110, 110 + Ui.size(82)); gl.size = Vector2(maxf(200.0, m.position.x - 140), 40); _key(Vector2(110, 160 + Ui.size(180))); var near := 1e9
	for q in spots:
		var b := Button.new(); b.flat = true; b.size = Vector2(34, 34); b.position = m.position + m.at(q.at) - b.size * .5; b.set_meta("n", n_); n_ += 1; b.mouse_entered.connect(b.grab_focus); var e := StyleBoxEmpty.new(); for st in ["normal", "hover", "pressed", "focus"]: b.add_theme_stylebox_override(st, e)
		b.draw.connect(func(): var c := b.size * .5; var f := b.has_focus(); b.draw_arc(c, 13 if f else 8, 0, TAU, 28, Ui.AMBER if f else Color(Ui.PALE, .9), 3 if f else 2, true); b.draw_circle(c, 3.5, Ui.AMBER if f else Ui.PALE))
		b.focus_entered.connect(func(): Sound.play("ui_move", Vector3.INF, -6); info.text = q.name; sub.text = "Select to go there"; b.queue_redraw()); b.focus_exited.connect(b.queue_redraw); b.pressed.connect(func(): Sound.play("ui_ok"); close(); main.travel(q)); body.add_child(b)
		var d: float = (Game.player.global_position - q.at).length(); if d < near: near = d; remember["map0"] = b.get_meta("n")
	if spots.is_empty() and not main.busy(): sub.text = "Read a waystone and you can\ntravel back to it from here"

## what the marks on the map mean
func _key(at: Vector2) -> void:
	var c := Control.new(); c.position = at; c.mouse_filter = Control.MOUSE_FILTER_IGNORE; body.add_child(c); var names := ["Burr", "A giant, awake", "A giant, asleep", "Waystone, to travel", "Run against the clock", "Lost spark"]; if main.yard.known().any(func(q): return q[1] == 1): names.append("Springboard or warm air")
	for i in names.size(): var l := Ui.label(names[i], 22, Ui.DIM); l.position = Vector2(38, i * Ui.size(38)); c.add_child(l)
	c.draw.connect(_key_draw.bind(c, names.size()))
func _key_draw(c: Control, n: int) -> void:
	for i in n:
		var q := Vector2(12, (i + .4) * Ui.size(38))
		match i:
			0: c.draw_colored_polygon([q + Vector2(0, -11), q + Vector2(7, 7), q + Vector2(0, 3), q + Vector2(-7, 7)], Color(1, 1, 1))
			1: c.draw_circle(q, 11, Color(Ui.AMBER, .35)); c.draw_circle(q, 6, Ui.AMBER)
			2: c.draw_circle(q, 6, Color(.7, .7, .68))
			3: c.draw_arc(q, 8, 0, TAU, 24, Ui.PALE, 2, true); c.draw_circle(q, 3, Ui.PALE)
			4: c.draw_arc(q + Vector2(0, 4), 8, PI, TAU, 14, Color(.6, .85, 1.0), 3, true)
			5: c.draw_colored_polygon([q + Vector2(0, -8), q + Vector2(5, 0), q + Vector2(0, 8), q + Vector2(-5, 0)], Ui.AMBER)
			6: _lift(c, q)
static func _lift(c: CanvasItem, q: Vector2) -> void: for k in 2: c.draw_polyline([q + Vector2(-7, 2 + k * 6), q + Vector2(0, -5 + k * 6), q + Vector2(7, 2 + k * 6)], Color(.55, .9, .8), 2.5, true)

class MapView extends Control:
	var menu: Menu
	static var tex: Texture2D       # read once, behind the loading picture
	const SPAN := 3300.0
	func at(p: Vector3) -> Vector2: return Vector2(p.x / SPAN + .5, p.z / SPAN + .5) * size
	func _process(_d: float) -> void: queue_redraw()
	func _draw() -> void:
		var k := SPAN / 4096.0; var o := (1.0 - k) * .5 * 2048.0; draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), Rect2(o, o, 2048 * k, 2048 * k)); draw_rect(Rect2(Vector2.ZERO, size), Color(Ui.PALE, .25), false, 2)
		var main: Node = menu.main; var t := Time.get_ticks_msec() * .001
		for s in main.known_sparks(): var c := at(s); draw_colored_polygon([c + Vector2(0, -6), c + Vector2(4, 0), c + Vector2(0, 6), c + Vector2(-4, 0)], Color(Ui.AMBER, .9))
		for q in main.yard.known():
			if q[1] == 0: draw_circle(at(q[0]), 2.0, Color(.55, .85, 1.0, .7))
			else: Menu._lift(self, at(q[0]))
		for r in main.runs.starts(): var c2 := at(r); draw_arc(c2, 7, PI, TAU, 14, Color(.6, .85, 1.0, .9), 3, true)
		for id in main.giants:
			if not id in Game.ORDER: continue
			if not (id in Game.S.met or Game.is_awake(id)):   # not met yet, but the marks point there
				if Game.is_awake("marrow") and (id != "widow" or Game.S.awake.size() == 4): draw_string(Ui.f_bold, at(main.giants[id].pos) + Vector2(-20, 12), "?", HORIZONTAL_ALIGNMENT_CENTER, 40, Ui.size(34), Ui.AMBER)
				continue
			var g: Giant = main.giants[id]; var c3 := at(g.pos); var on: bool = Game.is_awake(id); draw_circle(c3, 15 + (sin(t * 3.0) * 2.0 if on else 0.0), Color(Ui.AMBER if on else Ui.DIM, .35)); draw_circle(c3, 7, Ui.AMBER if on else Color(.7, .7, .68)); draw_string(Ui.f_bold, c3 + Vector2(-60, -22), id.capitalize(), HORIZONTAL_ALIGNMENT_CENTER, 120, Ui.size(22), Ui.PALE)
		var p: Player = Game.player; var c4 := at(p.global_position); var f := Vector2(p.face.x, p.face.z).normalized(); var s2 := Vector2(-f.y, f.x); draw_circle(c4, 15, Color(0, 0, 0, .5)); draw_colored_polygon([c4 + f * 14, c4 - f * 8 + s2 * 9, c4 - f * 4, c4 - f * 8 - s2 * 9], Color(1, 1, 1))
