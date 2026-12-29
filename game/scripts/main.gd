extends Node3D

var ctl: Controls
var cam: CamRig
var burr: Burr

func _ready() -> void:
	var t := Time.get_ticks_msec()
	var w := World.new(); w.name = "World"; add_child(w)
	print("world ms ", Time.get_ticks_msec() - t)
	w.set_mood(World.MOODS[Game.opt("mood", "still")])
	for k in ["grow", "wet", "wind", "snow"]:
		if Game.has(k): RenderingServer.global_shader_parameter_set("g_" + k, float(Game.opt(k)))
	_giants()
	ctl = Controls.new(); add_child(ctl)
	var pl := Player.new(); pl.ctl = ctl; add_child(pl); cam = CamRig.new(pl, ctl); add_child(cam)
	burr = Burr.new(pl); pl.add_child(burr)
	pl.put(Vector3(w.start.x, w.height(w.start.x, w.start.y) + 1.0, w.start.y), Vector3(-.2, 0, -1))
	pl.set_perch(pl.global_transform, null)
	if Game.has("test"): add_child(load("res://tests/%s.gd" % Game.opt("test")).new()); return
	if Game.has("bake"): _bake()
	elif Game.has("shot"): _shot()

func _shot() -> void:
	# --shot=file.json : a list of pictures, all taken in one run
	var list: Array = JSON.parse_string(FileAccess.get_file_as_string(Game.opt("shot")))
	var c := Camera3D.new(); add_child(c); c.far = 7000; c.fov = 62
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for q: Dictionary in list:
		Game.world.set_mood(World.MOODS[q.get("mood", "fair")])
		for k in ["grow", "wet", "wind", "snow"]: RenderingServer.global_shader_parameter_set("g_" + k, float(q.get(k, {"grow": 1.0, "wind": .4}.get(k, 0.0))))
		if q.has("on"):
			var g: Giant = giants[q.on]
			for h: Giant in giants.values():
				if h == g or h.leader == g or (g.leader and h == g.leader) or (g.leader and h.leader == g.leader): h.rise = float(q.get("rise", 1)); h.place(float(q.get("s", 260)) - h.lag)
		c.current = not q.has("play")
		if q.has("put"):    # put=giant:mark or x,z
			var pl := Game.player as Player
			if ":" in String(q.put): var sp := String(q.put).split(":"); var mt: Transform3D = giants[sp[0]].mark(sp[1]); pl.put(mt.origin + Vector3.UP * .8, -mt.basis.z, giants[sp[0]].hull)
			else: var xz := String(q.put).split_floats(","); pl.put(Vector3(xz[0], Game.world.height(xz[0], xz[1]) + .6, xz[1]), Vector3(xz[2], 0, xz[3]) if xz.size() > 3 else Vector3.FORWARD)
		ctl.fake = {}
		for k in ["roll", "jump", "tether"]: if q.has(k): ctl.fake[k] = float(q[k])
		if q.has("move"): var mv := String(q.move).split_floats(","); ctl.fake.move = Vector2(mv[0], mv[1])
		for i in int(q.get("wait", 0)): await get_tree().physics_frame
		var v := String(q.cam).split_floats(","); c.fov = float(q.get("fov", 62))
		if q.has("on"):   # the numbers are measured from a giant
			var t: Transform3D = giants[q.on].hull.now
			c.look_at_from_position(t * Vector3(v[0], v[1], v[2]), t * Vector3(v[3], v[4], v[5]))
			c.position.y = maxf(c.position.y, Game.world.height(c.position.x, c.position.z) + 1.5)
		elif q.has("near"):   # measured from Burr
			var bt := (Game.player as Player).global_transform; c.look_at_from_position(bt * Vector3(v[0], v[1], v[2]), bt * Vector3(v[3], v[4], v[5]))
		else: c.look_at_from_position(Vector3(v[0], Game.world.height(v[0], v[2]) + v[1], v[2]), Vector3(v[3], v[4], v[5]))
		for i in int(q.get("frames", 5)): await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(q.out)
	get_tree().quit()

func _bake() -> void:
	# pictures of the three firs, for trees far away
	var vp := SubViewport.new(); vp.size = Vector2i(1536, 712); vp.transparent_bg = true; vp.own_world_3d = true
	vp.debug_draw = Viewport.DEBUG_DRAW_UNSHADED; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var f := Game.world.flora; var ms := f.tree_meshes(0); var x := 0.0
	for i in 3:
		var h: float = f.tree_h[i]; var k := 10.0 / h
		var mi := MeshInstance3D.new(); mi.mesh = ms[i]; mi.scale = Vector3.ONE * k; mi.position = Vector3(3.6 + i * 7.2, 0, -20 - i * 40); vp.add_child(mi)
		(ms[i].surface_get_material(0) as ShaderMaterial).set_shader_parameter("baking", 1.0)
	var c := Camera3D.new(); c.projection = Camera3D.PROJECTION_ORTHOGONAL; c.size = 10.2; c.far = 200; c.position = Vector3(10.8, 4.95, 0); vp.add_child(c); c.current = true
	var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.tonemap_mode = Environment.TONE_MAPPER_LINEAR; c.environment = e
	RenderingServer.global_shader_parameter_set("g_wind", 0.0)
	for i in 6: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png(Game.opt("bake")); get_tree().quit()

const BODIES := {  # one body, or several in a line: [model, metres behind the first]
	"marrow": [["marrow", 0.0]],
	"thresher": [["thresher_head", 0.0], ["thresher_mid", 34.0], ["thresher_mid", 68.0], ["thresher_tail", 102.0]],
	"heron": [["heron", 0.0]], "wether": [["wether", 0.0]], "widow": [["widow", 0.0]],
}
func _giants() -> void:
	var only := Game.opt("giants").split(",") if Game.has("giants") else PackedStringArray()
	for id in BODIES:
		if only.size() and not id in only: continue
		var first: Giant = null; var i := 0
		for b in BODIES[id]:
			if not ResourceLoader.exists("res://assets/models/%s.glb" % b[0]): continue
			var g := Giant.new(b[0]); add_child(g); g.set_route(Game.world.routes[id])
			g.rise = float(Game.opt("rise", "0")); g.speed = g.top_speed * float(Game.opt("walk", "0"))
			if first: g.leader = first; g.lag = b[1]
			else: first = g
			g.place(float(Game.opt("s", "260")) - b[1])
			var key: String = b[0] if not giants.has(b[0]) else "%s%d" % [b[0], i]
			giants[key] = g; i += 1
		if first: giants[id] = first
var giants := {}
