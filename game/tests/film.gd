extends Node
## Plays the real game with a window and takes pictures on the way. tools/film.sh <sheet> "step" ...
## steps: title, begin, wait:s, snap:name, page:name, tab:n, key:action, near:giant, put:x,z,dx,dz, on:giant/mark, solve:giant, wake:giant, wt:s, close, roll:0/1, wish:x,z, pad:kind, run:i, awake:a+b, warm:n
## The 3D picture is off while it waits (disable_3d): switching the whole render loop off made the software driver stall. Particles only move while drawing, so `warm` draws some frames first.
var m: Node
var shots: Array = []
var clamp_: Clamp
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; m = Game.main; var steps: Array = JSON.parse_string(FileAccess.get_file_as_string(Game.opt("film"))); get_viewport().disable_3d = true
	if Game.has("sharp"): _sharp()
	for s: String in steps:
		var t0 := Time.get_ticks_msec(); await _do(s.get_slice(":", 0), s.substr(s.find(":") + 1) if ":" in s else ""); if Game.has("times"): print(s, "  ", Time.get_ticks_msec() - t0)
	get_tree().quit()
## The software driver here doesn't sharpen textures seen at a shallow angle when they are read with textureGrad; graphics cards do. So the ground looks smeared in the pictures made here, and is not. ARGS=--sharp shows it as a card does, but takes many minutes a picture: small RES, little warm.
func _sharp() -> void:
	for n in ["terrain", "crag", "rock", "hull"]:
		var sh: Shader = load("res://shaders/%s.gdshader" % n); var at := sh.code.find(";", sh.code.find("render_mode") if "render_mode" in sh.code else 0) + 1
		sh.code = sh.code.insert(at, "\n#define textureGrad(s, u, x, y) texture(s, u)\n")
func _t(s: float) -> void:
	# six steps of the game to every frame: a frame costs time here even when it is not drawn
	Engine.time_scale = 6.0
	for i in int(ceil(s * 10.0)): await get_tree().process_frame
	Engine.time_scale = 1.0
func _do(k: String, v: String) -> void:
	var p: Player = m.pl
	match k:
		"portrait":      # Burr from close by: portrait:<degrees round>,<metres>,<mood>,<camera height>
			var o := v.split_floats(","); m.cam.held = func(kam: Camera3D, _d: float) -> void:
				var b: Transform3D = m.burr.global_transform; var at: Vector3 = b.origin + (b.basis * Vector3(0, 0, -1).rotated(Vector3.UP, deg_to_rad(o[0]))) * o[1] + b.basis.y * (o[3] if o.size() > 3 else .3)
				kam.global_transform = Transform3D(Basis.IDENTITY, at).looking_at(b.origin + b.basis.y * .12, b.basis.y)
			m.burr.look_at_p = m.burr.to_global(Vector3(0, .5, -6)); if o[2] != 9.0: m.burr.mood = o[2]
			await _t(.35)
		"at": var o := v.split_floats(","); p.put(Vector3(o[0], o[1], o[2]), Vector3(o[3], 0, o[4])); m.cam.snap(); await _t(.6)      # the second world: at:x,y,z,dx,dz
		"hub": var o := v.split_floats(","); var hb: Hub = m.hubs[int(o[0])]; hb.k = o[1]; hb.turned.emit(hb.k); await _t(4.0)      # hub:<which>,<how far>
		"crate": var o := v.split_floats(","); var cr: Crate = m.crates[int(o[0])]; cr.fresh = true; cr.move_to(Transform3D(Basis.IDENTITY, Vector3(o[1], o[2], o[3]))); await _t(1.0)
		"titlecam": var o := v.split_floats(","); m.title_at = [o[0], o[1], o[2], o[3]]; m.clock = 0.0; m.title_y = -1e4; await _t(1.5)      # titlecam:round,far,high,looks
		"titlewalk": m.giants.marrow.place(float(v)); m.title_y = -1e4; await _t(5.0)      # the first screen with Marrow so many metres along its road
		"wait": await _t(float(v))
		"slope":      # the first ground about this steep (up part of its normal) near Burr, across it: slope:.8
			var c0 := p.global_position; for i in 4000:
				var q9 := c0 + Vector3(sqrt(float(i)) * 6.0, 0, 0).rotated(Vector3.UP, i * 2.4); var n9: Vector3 = Game.world.normal(q9.x, q9.z)
				if absf(n9.y - float(v)) < .02 and Game.world.height(q9.x, q9.z) > Game.world.lake_y + 1.0: p.put(m.ground(q9.x, q9.z, .7), n9.cross(Vector3.UP).normalized()); break
			m.hud.visible = false; m.weather.fast = true; await _t(1.2)
		"turn": p.put(p.global_position, p.face.rotated(Vector3.UP, deg_to_rad(float(v)))); m.hud.visible = false; await _t(.5)      # for a picture of its face, without words
		"bench":      # a view of the speed test: bench:giant,.5,2   or the whole of it, hurried, and its report: bench:all
			if v == "all":
				get_viewport().disable_3d = false; m.menu.open("bench"); m.speed_test(); m.bench.hurry = .4
				while m.bench: await get_tree().process_frame
				print(m.bench_text); get_viewport().disable_3d = true
			else:
				var o := v.split(","); var b := Bench.new(m); b._find_trees(); m.gfx.level = int(o[2]); m.gfx.apply(); m.weather.take({"mood": World.MOODS.fair, "rain": 0.0, "snow": 0.0}); m.weather.force_k = 1.0; m.weather.fast = true
				m.cam.held = func(_c, _d): b._view(o[0], float(o[1])); m.menu.close(); m.hud.black.modulate.a = 0.0; await _t(2.5)
		"update":      # a new version as the player meets it: update:<found|loading|ready|stuck>, then toast: or page:update
			var u := Updates; u.new_ = {"version": "1.3.0", "size": 259306207, "notes": ["Driving with a controller", "On the giants", "Burr has a face", "The mountains", "Gliding"]}
			u.state = {"found": u.FOUND, "loading": u.LOADING, "ready": u.READY, "stuck": u.STUCK}[v]; u.plan = "" if v == "found" else "close"; u.got = 111000000; u.last_fail = "No connection."; u.http = HTTPRequest.new(); u.set_process(false); u.gone = true; u.turned.emit()
		"mite":      # in front of one: mite:giant,<which>,<metres>   and then strike:<steps after the kick>
			var o := v.split(","); var mi: Mite = m.levels[o[0]].mites[int(o[1])]; var mt := mi.g.hull.now * mi.start; p.put(mt.origin + mt.basis.y * .8 + mt.basis.z * float(o[2]), -mt.basis.z, mi.g.hull); m.hud.visible = false; m.weather.fast = true; await _t(.5)
			var md := (mi.at() - p.global_position).slide(p.up).normalized(); p.put(mi.at() - md * (float(o[2]) + 1.5) + p.up * .2, md, mi.g.hull); m.cam.snap(); var cs9: Vector3 = md.cross(p.up)
			m.cam.held = func(kam: Camera3D, _d: float) -> void: var fo: Vector3 = p.global_position + md * 1.2; kam.global_transform = Transform3D(Basis.IDENTITY, fo + cs9 * 4.2 + p.up * 1.5).looking_at(fo + p.up * .5, p.up)
			p.vel = Vector3.ZERO; mi.hurt = 0.0; for i in 90: await get_tree().physics_frame; if mi.at().distance_to(p.global_position) < float(o[2]): break
		"strike": get_viewport().disable_3d = false; p.charge = p.charge_max; p.ctl.fake["kick!"] = true; for i in int(v): await get_tree().physics_frame; p.ctl.fake.erase("kick!")
		"more": get_viewport().disable_3d = false; for i in int(v): await get_tree().physics_frame
		"look":      # the map: look:x,z,zoom
			var o := v.split_floats(","); var mv: MapView = m.menu.body.get_child(0); mv.to_zoom = o[2]; mv.to_mid = mv._inside(Vector2(o[0], o[1]), o[2]); await _t(1.0)
		"act":       # one of Burr's gestures, <secs> in, seen from close by: act:dizzy,.4   act:sit,20 (left alone that long)   act:cold,3
			var o := v.split(","); m.hud.visible = false; var B: Burr = m.burr; m.cam.held = func(kam: Camera3D, _d: float) -> void: var fo: Vector3 = p.global_position + Vector3.UP * .1; var fr: Vector3 = -p.global_basis.z; kam.global_transform = Transform3D(Basis.IDENTITY, fo + fr * 2.3 + fr.cross(Vector3.UP) * 1.5 + Vector3.UP * .5).looking_at(fo, Vector3.UP)
			if o[0] == "sit": B.alone = float(o[1]); await _t(1.6)
			elif o[0] == "cold": Fx.it.snow_want = 1.0; await _t(float(o[1])); print("cold ", B.cold, " snow ", Fx.it.snow_want)
			else: B.act = o[0]; B.act_t = 0.0; B._drip = 0; await _t(float(o[1]))
		"drop":      # as a wheel from <metres>, then <steps> after it is down
			var dv := v.split_floats(","); p.ctl.fake["roll"] = .4; p.put(p.global_position + Vector3.UP * dv[0], p.face); while p.grounded: await get_tree().physics_frame
			while not p.grounded: await get_tree().physics_frame
			for i in int(dv[1]): await get_tree().physics_frame
			print("squash ", m.burr.squash, " dip ", m.cam.dip); get_tree().paused = true
		"trouble": Trouble.found = true; Trouble.early = int(v); m.menu.open("title", true); await _t(.5)      # after a crash
		"toast": Updates._tell(); await _t(.6)
		"warm": get_viewport().disable_3d = false; for i in int(v): await get_tree().process_frame
		"snap":
			get_viewport().disable_3d = false; for i in 4: await get_tree().process_frame
			await RenderingServer.frame_post_draw; if Game.has("stats"): print("%s: %.2f M triangles, %d draws, %d objects, %d MB video memory (textures %d, meshes %d)" % [v, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1e6, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576, Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576])
			get_viewport().get_texture().get_image().save_png("%s/%s.png" % [Game.opt("out"), v]); get_viewport().disable_3d = true
		"begin": m.begin(); await _t(2.0)
		"skipintro": Game.S.played = 60.0; m.begin(); await _t(3.0)
		"page": m.menu.open(v); await _t(.5)
		"spot":      # the map with a place chosen by its name, _ for a space: spot:Bell_round   with + it was ridden before
			if v.ends_with("+"): for i in 10: Game.S.times["run%d" % i] = 64.0
			m.menu.open("map"); await _t(.4); var mv: MapView = m.menu.body.get_child(0)
			for q in mv.spots: if q.name == v.trim_suffix("+").replace("_", " "): (q.b as Button).grab_focus()
			await _t(.6)
		"tab": m.menu._tab(int(v)); await _t(.5)
		"back": m.menu.back(); await _t(.5)
		"close": m.menu.close(); await _t(.2)
		"down": for i in int(v): var f := get_viewport().gui_get_focus_owner(); var n: Control = f.find_valid_focus_neighbor(SIDE_BOTTOM) if f else null; if n: n.grab_focus(); await _t(.05)
		"pad": m.ctl.pad = v != ""; m.ctl.kind = v; m.ctl.device_changed.emit()
		"put": var q := v.split_floats(","); p.put(m.ground(q[0], q[1], .7), Vector3(q[2], 0, q[3])); m.weather.fast = true; await _t(.6)
		"on": var g: Giant = m.giants[v.get_slice("/", 0)]; var t := g.mark(v.get_slice("/", 1)); p.put(t.origin + t.basis.y * .9, -t.basis.z, g.hull); m.weather.fast = true; await _t(.6)
		"lamp":      # beside the n-th lamp of a giant: lamp:marrow,3
			var pv: Level = m.levels[v.get_slice(",", 0)]; print("lamps ", pv.perches.size()); var pq: Dictionary = pv.perches[int(v.get_slice(",", 1)) % pv.perches.size()]; var pt := pv.world_at(pq.g, pq.t); p.put(pt.origin + pt.basis.y * .9 + pt.basis.z * .6, -pt.basis.z, pq.g.hull); m.weather.fast = true; await _t(.6)
		"near": var l: Level = m.levels[v]; var g2 := l.first; var a := g2.pos + Basis(Vector3.UP, g2.yaw) * Vector3(70, 0, -95); p.put(m.ground(a.x, a.z, .7), (g2.pos - a).slide(Vector3.UP)); m.weather.fast = true; await _t(.6)
		"sail": p.can_glide = true; var gf := p.face; p.put(p.global_position + Vector3.UP * float(v), gf); p.vel = gf * 8.0; p.ctl.fake = {"jump": 1.0, "wish": gf}; m.cam.snap(); await _t(1.6)
		"leg": var lq: Giant.Leg = m.giants[v.get_slice("/", 0)].legs[int(v.get_slice("/", 1))]; var fp: Vector3 = (lq.parts[4][0] as MovingPart).now.origin; var aw: Vector3 = -(lq.parts[0][0] as MovingPart).now.basis.z.slide(Vector3.UP).normalized(); var fb := lq.at + aw * 22.0; p.put(m.ground(fb.x, fb.z, .7), -aw); m.cam.snap(); p.ctl.fake = {"roll": 1.0, "wish": -aw}; for q3 in int(float(v.get_slice("/", 2)) * 60.0): p.ctl.fake.wish = ((p.ride.now.basis * Vector3(-(p.ride.now.affine_inverse() * p.global_position).x * .35, 0, 1)) if p.mag and p.ride else (fp - p.global_position).slide(Vector3.UP)).normalized(); await get_tree().physics_frame
		"foot": var lg: Giant.Leg = m.giants[v].legs[0]; var fo: Vector3 = (lg.parts[4][0] as MovingPart).now.origin; var away: Vector3 = (fo - m.giants[v].pos).slide(Vector3.UP).normalized(); var fa := fo + away * 14.0; p.put(m.ground(fa.x, fa.z, .7), -away); m.weather.fast = true; await _t(.3); m.cam.snap()
		"clamp": var cs := v.split(","); clamp_ = m.levels[cs[0]].clamps[int(cs[1])]; var ct: Transform3D = clamp_.at(); var off := ct.basis * Vector3(float(cs[2]), 0, float(cs[3])); p.put(ct.origin + off + ct.basis.y * (.62 if ct.basis.y.y < .3 else .8), -off, clamp_.on); m.hud.big.modulate.a = 0.0; Game.S.met = Game.ORDER.duplicate(); m.weather.fast = true; await _t(.5)
		"go": p.ctl.fake["wish"] = (clamp_.at().origin - p.global_position).slide(clamp_.at().basis.y).normalized() * float(v)
		"strain": while p.rope and p.strain < float(v): await get_tree().process_frame
		"toll": while absf(clamp_.clock - float(v)) > .12: await get_tree().process_frame
		"solve": for c in m.levels[v].clamps: if c.hits < 3: c.hits = 3; m.levels[v]._snap(c, p.global_position); await _t(1.0)
		"wake": m.levels[v].wake()
		"chair":      # everything done, and Burr in front of the keeper's chair
			Game.S.awake = Game.ORDER.duplicate(); Game.S.ended = true; Game.S.met = Game.ORDER.duplicate(); m.apply_gifts()
			for i in 40: Game.S.sparks.append("valley/%d" % i)
			for id in Game.ORDER: Game.S.times["climb_" + id] = 60.0; for i in 8: Game.S.sparks.append("%s/0/spark_%d" % [id, i])
			for i in 15: Game.S.stones.append("stone%d" % i)
			for i in 10: Game.S.times["run%d" % i] = m.runs.par(i)[2] - .1
			var ch: Vector3 = m.rest.chair.origin; var cq: Vector3 = ch + (ch - m.valley.stones[14].at).slide(Vector3.UP).normalized() * 1.8; p.put(m.ground(cq.x, cq.z, .7), ch - cq); await _t(2.0)
		"wt":
			while m.levels.values().any(func(l): return l.waking and l.wt < float(v)): await _t(.1)
		"awake":
			for id in v.split("+"):
				Game.S.awake.append(id); if not id in Game.S.met: Game.S.met.append(id)
				if m.levels.has(id):
					m.levels[id].first.rise = 1.0; m.levels[id].first.speed = m.levels[id].first.top_speed; m.levels[id]._open(false)
					for g3 in m.levels[id].bodies: g3.turning = 1.0; g3.kindle(1.0, Level.LAMPS); g3.place(g3.s)
			m.apply_gifts(); m.weather.fast = true
		"roll": p.ctl.fake["roll"] = float(v)
		"wish":
			var w := v.split_floats(",")
			if w.size() > 1: p.ctl.fake["wish"] = Vector3(w[0], 0, w[1])
			else: p.ctl.fake.erase("wish")
		"key": p.ctl.fake[v + "!"] = true; await _t(.05)
		"hold": p.ctl.fake[v] = 1.0
		"on_again": get_tree().paused = false
		"free": p.ctl.fake.erase(v)
		"run": m.runs.begin(int(v))
		"help": m.hud.queue.clear(); m.hud.hint_id = ""; m.hud.hint_t = 0.0; m.guide.help()
		"friend":      # a friend who rides every run: friend:Thabo
			var fr := {name = v, runs = {}}
			for i in m.runs.list.size():
				var c := Curve3D.new(); for q in m.runs.list[i].pts: c.add_point(q + Vector3.UP * .8)
				var tm: float = m.runs.par(i)[0]; var ln := PackedFloat32Array(); var n := int(tm * 10.0) + 1
				for z in n: var q := c.sample_baked(c.get_baked_length() * z / (n - 1)); ln.append_array([q.x, q.y, q.z])
				fr.runs[i] = [tm, ln]
			m.runs.rivals.friends.append(fr)
		"camturn": var y := v.split_floats(","); m.cam.yaw = y[0]; m.cam.pitch = y[1]; m.cam.idle = 0.0; m.cam._view()
		"eye":      # a free camera: from x,z,up to x,z,up (metres over the ground or the water), and how wide
			var y2 := v.split_floats(","); var w2 := Game.world; var a2 := Vector3(y2[0], maxf(w2.height(y2[0], y2[1]), w2.lake_y) + y2[2], y2[1]); var b2 := Vector3(y2[3], maxf(w2.height(y2[3], y2[4]), w2.lake_y) + y2[5], y2[4])
			m.hud.visible = false; m.cam.held = func(c: Camera3D, _d: float): c.fov = y2[6] if y2.size() > 6 else 50.0; c.look_at_from_position(a2, b2)
			await _t(.3)
		"round":
			if not m.finale.on: Game.S.ended = false; m.finale.begin(); await _t(3.0); while not m.finale.laid or m.pl.frozen: await get_tree().process_frame
			var f: Finale = m.finale; get_viewport().disable_3d = true
			while f.pd < float(v): var a: Transform3D = f.frame(f.pd + 7.0, f.lead); p.ctl.fake = {"roll": 1.0, "wish": (a.origin + a.basis.y * .5 - p.global_position).normalized()}; _gaps(f); await get_tree().physics_frame
		"way":      # marks on the map: way:x,z+marrow+x,z
			for w9 in v.split("+"): m.way.toggle(Array(w9.split_floats(",")) if "," in w9 else w9)
		"stuck": m.stuck = float(v)      # in the second world: how long in this room
		"env": Game.world.env.set(v.get_slice("=", 0), JSON.parse_string(v.get_slice("=", 1)))      # env:volumetric_fog_enabled=false
		"young", "bush":      # the n-th group of young trees or bushes, from 9 metres: young:40
			var ys: Array = Game.world.flora.young.filter(func(q): return (q.multimesh.mesh.get_surface_count() == 1) == (k == "bush")); var yn: MultiMeshInstance3D = ys[int(v)]; var ya := yn.position + yn.multimesh.get_instance_transform(0).origin; var yb := ya + Vector3(7, 0, 6); yb.y = Game.world.height(yb.x, yb.z) + 2.2; await _do("eye", "%f,%f,2.2,%f,%f,.6,60" % [yb.x, yb.z, ya.x, ya.z])
		"rock":       # the nth group of stones of this kind (spacing order in flora.gd), from so many metres: rock:<seen to>,<group>,<metres>
			var rv := v.split(","); var rl: Array = Game.world.flora.stone_nodes.filter(func(q): return int(q[1]) == int(rv[0]) and q[0].multimesh.instance_count > 0); var rn: MultiMeshInstance3D = rl[int(rv[1]) % rl.size()][0]; var ro: Vector3 = rn.global_transform * rn.multimesh.get_instance_transform(0).origin; var rd := float(rv[2])
			p.put(m.ground(ro.x + rd * 1.3, ro.z + 6.0, .7), Vector3.FORWARD); await _do("eye", "%f,%f,%f,%f,%f,.4,52" % [ro.x + rd * .8, ro.z + rd * .6, .7 + rd * .16, ro.x, ro.z]); await _t(3.0)
		"small":      # the n-th group of a kind of small life, from so many metres: small:caps,3,2
			var sv := v.split(","); var ms: MultiMesh; var so := Vector3.ZERO; var n9 := 0
			for c9 in m.life.cells:
				if c9.multimesh.mesh != Props.meshes[sv[0]]: continue
				if n9 == int(sv[1]): ms = c9.multimesh; so = c9.position + ms.get_instance_transform(0).origin; break
				n9 += 1
			for g9 in m.life.alive: if Game.is_awake(g9): m.life.alive[g9] = 1.0; m.life._come(g9)      # else it takes its 22 seconds to come back
			var sd := float(sv[2]); p.put(m.ground(so.x + sd * 1.5 + 4.0, so.z + 5.0, .7), Vector3.FORWARD); await _do("eye", "%f,%f,%f,%f,%f,.25,48" % [so.x + sd * .8, so.z + sd * .6, .35 + sd * .2, so.x, so.z]); await _t(3.0)
		"mist": m.weather.mist(v == "1")
		"rain": m.weather.rain_t = float(v); m.weather.fast = true
		"where": print("WHERE burr ", p.global_position, " ground ", Game.world.height(p.global_position.x, p.global_position.z), " cam ", m.cam.cam.global_position, " dist ", m.cam.dist, " near ", m.cam._near, " held ", m.cam.held.is_valid(), " state ", p.state if "state" in p else "")
		"pour": m.weather.force = {"mood": World.MOODS.rain, "rain": float(v), "snow": 0.0}; m.weather.force_k = 1.0; m.weather.fast = true      # rain wherever Burr is: pour:1
		"bite": for i in int(v): p.hearts.safe = 0.0; p.hearts.take()
		"settled": for id in m.life.alive: if Game.is_awake(id): m.life.alive[id] = 1.0; m.life._come(id); m.life.shown_night = -1.0      # all the small life has come, and the village is lit
		"day": m.weather.day = float(v); m.weather.fast = true
		"probe":
			for q in ["none", "hud", "cam", "burr", "weather", "fx", "runs", "valley", "levels", "pl", "main"]:
				var n: Node = m if q == "main" else m.get(q) if q != "none" and q != "levels" else null
				if q == "levels": n = m.levels.values()[0]
				if n: n.process_mode = Node.PROCESS_MODE_DISABLED
				if q == "hud": n.visible = false
				var a := Time.get_ticks_msec(); for i in 5: await get_tree().process_frame
				print("  without ", q, " ", Time.get_ticks_msec() - a)
		"set": Game.set_[v.get_slice("=", 0)] = JSON.parse_string(v.get_slice("=", 1)); m.apply_play(); m.menu.root.theme = Ui.theme()
		"title": m.title(); await _t(1.0)
		"end":
			Game.S.awake = Game.ORDER.duplicate(); m.weather.fast = true; m.finale.begin(); await _t(9.0); var e: Finale = m.finale; e.pd = (e.rows - 4) * Finale.STEP; var et: Transform3D = e.frame(e.pd, e.lead); p.put(et.origin + et.basis.y * .8, -et.basis.z); e._end(); await _t(2.0)
		"quality": m.gfx.level = int(v); m.gfx.apply()
		"count": await _count(v)
		"photo":
			if v == "1": m.photo(true)
			else: for c in m.get_children(): if c is Photo: c.leave()
			await _t(.6)
		"tail": var tr: Vector3 = m.yard.rungs[0].global_position; var tb: Vector3 = m.giants.marrow.hull.now.basis.z.slide(Vector3.UP).normalized(); p.put(m.ground(tr.x + tb.x * float(v), tr.z + tb.z * float(v), .7), -tb); m.cam.pitch = .25; m.weather.fast = true; await _t(.6)
		"lift":      # beside a giant's quick way up: lift:heron,18
			var lq := v.split(","); var ld: Dictionary = m.yard.lifts.on[lq[0]]; p.put(m.ground(ld.g.pos.x + 70, ld.g.pos.z, .7), Vector3.FORWARD); await _t(.3); var lo: Vector3 = ld.board.at if ld.has("board") else ld.solid.now.origin if ld.has("solid") else ld.g.hull.now * (Lifts.AIR if ld.has("air") else Lifts.ROPE); var la: Vector3 = (lo - (ld.g.pos as Vector3)).slide(Vector3.UP).normalized(); if lq.size() > 2: la = la.rotated(Vector3.UP, float(lq[2]))
			p.put(m.ground(lo.x + la.x * float(lq[1]), lo.z + la.z * float(lq[1]), .7), -la); m.cam.pitch = .3; m.weather.fast = true; await _t(.7); p.put(m.ground(lo.x + la.x * float(lq[1]), lo.z + la.z * float(lq[1]), .7), -la); m.cam.pitch = .3; await _t(.1)
		"mite":      # behind a rust-eater: mite:widow,0
			var mq := v.split(","); var mi: Mite = m.levels[mq[0]].mites[int(mq[1])]; var mt := mi.g.hull.now * mi.node.transform; p.put(mt.origin + mt.basis.y * .9 + mt.basis.z * 5.5, -mt.basis.z, mi.g.hull); await _t(.3)
		"post": var po: Vector3 = m.yard.posts[int(v)].at; p.put(m.ground(po.x + 6.0, po.z + 5.0, .7), Vector3(-6, 0, -5)); m.weather.fast = true; await _t(.8)
		"stone": var sv: Dictionary = m.valley.stones[int(v)]; var so: Vector3 = sv.at + (sv.f as Vector3) * 7.0; p.put(m.ground(so.x, so.z, .7), -sv.f); m.weather.fast = true; await _t(1.2)

## what the picture is made of: how much goes away when each kind of thing is hidden
func _count(title: String) -> void:
	var w := Game.world; var fl: Array = w.flora.get_children().filter(func(n): return n is MultiMeshInstance3D and not n in w.flora.grass); var trees: Array = w.flora.tree_nodes.map(func(q): return q[0]); var hulls := []; var props := []
	for g: Giant in m.giants.values(): for q in g.find_children("*", "GeometryInstance3D", true, false): (hulls if q.get_parent() is MovingPart and q == q.get_parent().get_meta("mesh", null) else props).append(q)
	Engine.time_scale = 0.0; var vp := get_viewport(); vp.disable_3d = false; vp.mesh_lod_threshold = Gfx.P[m.gfx.level].lod * vp.size.y / 1080.0      # counts as on a full screen, whatever the size of the window
	var all := await _sum(); print("%s, %s: %.2f M triangles, %d draws, %d objects" % [title, Gfx.NAMES[m.gfx.level], all.x / 1e6, all.y, all.z]); w.sun.shadow_enabled = false; var s := await _sum(); print("   shadows   %.2f M  %d" % [(all.x - s.x) / 1e6, all.y - s.y]); w.sun.shadow_enabled = true
	for q in [["ground", [w.eye]], ["grass", w.flora.grass], ["trees", trees], ["stones", fl.filter(func(n): return not n in trees)], ["giants", hulls], ["on giants", props], ["the rest", [m.yard, m.valley, m.life, m.runs, m.finale, m.burr]]]:
		var was: Array = q[1].filter(func(n): return n.visible); for n in was: n.visible = false
		var b := await _sum(); for n in was: n.visible = true
		if was.size(): print("   %-9s %.2f M  %d" % [q[0], (all.x - b.x) / 1e6, all.y - b.y])
	Engine.time_scale = 1.0; get_viewport().disable_3d = true
func _sum() -> Vector3:
	for i in 2: await get_tree().process_frame
	await RenderingServer.frame_post_draw; return Vector3(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))

func _gaps(f: Finale) -> void:
	for i in f.holes.size():
		var h: Array = f.holes[i]
		if f.pd > h[0] - 4.0 and f.pd < h[0] + 3.0 and Game.player.ride: Game.player.ctl.fake["jump"] = 1.0; Game.player.ctl.fake["jump!"] = true
		if h in f.swings and f.pd > h[0] - 1.0 and f.pd < h[1] and not Game.player.grounded:      # hook after hook, never back to the one behind
			if f.hooks.any(func(q): return q.node == Game.player.rope and f.pd < q.d - .5 or q.node == Game.player.aim and q.d > f.pd + 2.0): Game.player.ctl.fake["tether"] = 1.0
