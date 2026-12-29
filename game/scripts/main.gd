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
			var g: Giant = giants[q.on]; g.rise = float(q.get("rise", 1)); g.place(float(q.get("s", 260)))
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

func _giants() -> void:
	var g := Giant.new("marrow"); add_child(g)
	for i in g.legs.size(): g.legs[i].off = [0.0, .5, .5, 0.0, 0.0, .5][i] + (i / 2) * .04
	g.set_route(Game.world.routes.marrow)
	g.rise = float(Game.opt("rise", "0")); g.speed = 5.5 * float(Game.opt("walk", "0")); g.place(float(Game.opt("s", "260")))
	giants["marrow"] = g; print("marrow at ", g.pos)
var giants := {}
