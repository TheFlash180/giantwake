extends "res://tests/base.gd"
## Every word on every screen: does it pass through Words (nothing left in English), and does it fit?
## With the made-up language (--lang=xx, a third longer) or a real one: tools/test.sh lang --giants=marrow --lang=de     --keys writes the list of all keys
const NAMES_ := ["giantwake", "marrow", "thresher", "heron", "wether", "widow", "burr", "theflash180", "claude", "odile", "wasd", "space", "ctrl", "shift", "esc", "tab", "escape", "enter", "view", "menu", "up", "down", "left", "right", "share", "options", "cross", "circle", "square", "triangle", "english", "afrikaans", "deutsch", "français", "español", "português", "fps", "ms", "mb", "par", "min", "kiki", "godot", "version", "hz"]
var bad := {}
var wide := {}
var seen := 0
func look(where: String, from: Node) -> void:
	var W: float = get_viewport().get_visible_rect().size.x
	for c in from.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree(): continue
		var s := str(c.text) if c is Label or c is Button else ""
		if s == "": continue
		seen += 1; plain(where, s)
		if c is Ui.Row: var v: Variant = c.show_.call(); var q := Words.t(str(v[1] if v is Array else v)); plain(where, q); var nw: float = Ui.f_ui.get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x + 22; var lim: float = c.size.x - 24.0 - (Ui.size(220) + 48 + Ui.f_ui.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.size(26)).x if v is Array else maxf(Ui.size(300), Ui.size(150) + Ui.f_ui.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.size(26)).x * .5)); if nw > lim: wide["%s: “%s” by %d, next to “%s”" % [where, c.text, nw - lim, q]] = true
		var r: Rect2 = c.get_global_rect(); var need: float = c.get_minimum_size().x
		if c is Label and c.autowrap_mode == TextServer.AUTOWRAP_OFF and (r.position.x < 0.0 or r.position.x + maxf(need, 0.0) > W + 1.0): wide["%s: “%s” runs off the picture, %d to %d" % [where, s.left(70), r.position.x, r.position.x + need]] = true
		if c is Button and not c is Ui.Row: for l in c.get_children(): if l is Label and l.text != "" and c.text != "" and c.autowrap_mode == TextServer.AUTOWRAP_OFF: var a: float = Ui.f_ui.get_string_size(c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x + 30; var b: float = l.get_minimum_size().x + 24; if a + b > c.size.x: wide["%s: “%s” meets “%s” by %d" % [where, c.text, l.text, a + b - c.size.x]] = true
func plain(where: String, s: String) -> void:
	if Words.lang != "xx": return
	for w in s.replace("\n", " ").split(" ", false):
		var k := w.to_lower().strip_edges().trim_suffix(":").rstrip(".,:;)”!?'").lstrip("(“·")
		if k.length() < 2 or k in NAMES_ or "." in k or "/" in k or "\\" in k: continue
		if ["a", "e", "i", "o", "u"].any(func(v): return v in k): bad["%s: “%s” in “%s”" % [where, w, s.left(60)]] = true; return
func run() -> void:
	await secs(.5); var S: Dictionary = Game.S
	for size_ in [1.0, 1.2]:
		Game.set_.text = size_; m.menu.root.theme = Ui.theme()
		for full in [false, true]:
			if full:
				S.met = Game.ORDER.duplicate(); S.awake = ["marrow"]; S.sparks = range(30).map(func(i): return "v%d" % i)
				for i in 15: S.stones.append("stone%d" % i)
				for i in 10: S.times["run%d" % i] = 61.3
			for pg in ["title", "options", "journeys", "room", "sure", "credits", "trouble", "rivals", "bench", "pause", "map", "journal", "paint"]:
				for tb in (Menu.TABS[pg].size() if Menu.TABS.has(pg) else 1):
					m.menu.open(pg, true); if tb: m.menu._tab(tb)
					await secs(.25); var at_ := "%s %d" % [pg, tb]; look(at_, m.menu.root)
					if pg == "map": var mv: MapView = m.menu.body.get_child(0); for i in mv.spots.size(): mv._tell(i); await tick(); look("map, " + mv.spots[i].name, mv)
		var u := Updates; u.new_ = {"version": "9.9", "notes": [], "size": 99e6}
		for st in [u.FOUND, u.LOADING, u.READY, u.STUCK]: u.state = st; u.last_fail = "No connection."; m.menu.open("update", true); await secs(.2); look("update %d" % st, m.menu.root)
		u.state = u.NONE; u.new_ = {}; m.menu.open("title", true); await tick()
		m.menu.close(); m.menu.page = ""; m.menu.root.visible = false; m.hud.root.visible = true
		# what is said in play. Everything that goes through these goes through Words; here only the width counts
		for o in [false, true]:
			Game.set_.roll_toggle = o; Game.set_.taps = o
			for id in Story.HINTS: m.hud._show_hint(id); await tick(); await tick(); look("hint " + id, m.hud.hint)
		for id in Game.ORDER: m.hud.title(id, Story.TITLES[id]); await tick(); await tick(); look("title " + id, m.hud.big); m.hud.title(Story.GIFT[id][0], "", 5.5, Story.GIFT[id][1]); await tick(); await tick(); look("gift " + id, m.hud.big)
		for s in Story.STONES: m.hud.speak(s[2], s[3] if s.size() > 3 else ""); await tick(); await tick(); look("stone", m.hud.words)
		for s in Story.INTRO + [Story.INTRO_BURR] + Story.CHAIR + Story.ENDING: if s != "": m.hud.speak(s); await tick(); await tick(); look("story", m.hud.words)
		for id in Story.TRY: m.hud.note(Story.TRY[id][0], Story.TRY[id][1]); await tick(); await tick(); look("note", m.hud.note_box)
		for t_ in Story.TIPS.values(): m.menu.tip.text = Words.t(t_); m.menu.tip.label_settings.font_size = Ui.size(24); var w2: float = Ui.f_ui.get_string_size(m.menu.tip.text, HORIZONTAL_ALIGNMENT_LEFT, -1, Ui.size(24)).x; if w2 > get_viewport().get_visible_rect().size.x - 160.0: wide["tip: “%s…” %d wide" % [m.menu.tip.text.left(50), w2]] = true
		for g in Game.GIFTS: Words.t(g[2])
		for p_ in Story.PAINTS: Words.t(p_[0])
		for a in m.ctl.LABELS.values() + ["Walk, steer", "Look", "Page, in menus"] + Gfx.NAMES: Words.t(a)
	for b in bad: print("  not passed through Words  ", b)
	for b in wide: print("  too wide  ", b)
	check(seen > 400, "%d words looked at" % seen); check(bad.is_empty(), "%d left in English" % bad.size()); check(wide.is_empty(), "%d too wide" % wide.size())
	if Game.has("keys") and Words.lang == "xx": var f := FileAccess.open(Game.opt("keys"), FileAccess.WRITE); f.store_string(JSON.stringify(Words.asked.keys(), "\t"))
