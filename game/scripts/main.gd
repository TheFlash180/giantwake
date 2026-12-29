extends Node3D

func _ready() -> void:
	var t := Time.get_ticks_msec()
	var w := World.new(); w.name = "World"; add_child(w)
	print("world ms ", Time.get_ticks_msec() - t)
	w.set_mood(World.MOODS[Game.opt("mood", "still")])
	for k in ["grow", "wet", "wind", "snow"]:
		if Game.has(k): RenderingServer.global_shader_parameter_set("g_" + k, float(Game.opt(k)))
	if Game.has("bake"): _bake()
	elif Game.has("shot"): _shot()

func _shot() -> void:
	var c := Camera3D.new(); add_child(c); c.far = 6000; c.fov = 62
	c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var v := Game.opt("cam", "-40,3,760,0,10,0").split_floats(",")
	var g: float = Game.world.height(v[0], v[2])
	c.look_at_from_position(Vector3(v[0], g + v[1], v[2]), Vector3(v[3], v[4], v[5]))
	c.current = true
	for i in int(Game.opt("frames", "6")): await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(Game.opt("shot"))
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
