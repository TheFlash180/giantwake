extends Node
## Giantwake.exe -- --proof=C:\some\folder   the finished game starts, plays a little by itself, writes what it saw and quits.
## Used to try the installed game on a computer nobody is sitting at.
var m: Node
func _init(main: Node) -> void: m = main; process_mode = Node.PROCESS_MODE_ALWAYS
func _ready() -> void:
	var dir := Game.opt("proof"); var out := PackedStringArray(); var t0 := Time.get_ticks_msec()
	out.append("ready after %.1f s, %s, %s, %s" % [t0 / 1000.0, OS.get_name(), RenderingServer.get_current_rendering_driver_name(), RenderingServer.get_video_adapter_name()])
	out.append("warm-up behind the loading picture %.1f s of it" % (Warm.took / 1000.0))
	out.append("screen %s, window %s, quality %d" % [DisplayServer.screen_get_size(), DisplayServer.window_get_size(), m.gfx.level])
	if Game.has("update"): await _update(dir, out); return
	await _snap(dir, "title", 4.0); Game.S.played = maxf(Game.S.played, 60.0); m.begin()
	while m.phase != "play": await get_tree().process_frame
	await _snap(dir, "play", 4.0); var a: Vector3 = m.pl.global_position; var f0 := Engine.get_frames_drawn(); var t1 := Time.get_ticks_msec()
	m.ctl.fake = {"wish": -m.cam.cam.global_transform.basis.z.slide(Vector3.UP).normalized(), "roll": 1.0}; await get_tree().create_timer(6.0).timeout; m.ctl.fake = {}
	out.append("rolled %.1f m in 6 s, %.1f pictures a second" % [a.distance_to(m.pl.global_position), (Engine.get_frames_drawn() - f0) * 1000.0 / (Time.get_ticks_msec() - t1)])
	await _snap(dir, "after", .5); m.menu.open("pause"); await _snap(dir, "pause", 1.0); m.menu.close(); Game.dirty = true; Game.save_game()
	out.append("memory %d MB, video %d MB, pads %s" % [OS.get_static_memory_usage() / 1048576, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576, Input.get_connected_joypads()])
	out.append("video memory: textures %d MB, meshes and other buffers %d MB" % [Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576, Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576])
	out.append("save written: %s" % FileAccess.file_exists(Game.SAVE)); out.append("done")
	if m.gauge: m.gauge.write(); out.append("speed report written: %s" % FileAccess.file_exists(Gauge.FILE)); out.append(m.gauge.text())
	var f := FileAccess.open(dir.path_join("proof.txt"), FileAccess.WRITE); f.store_string("\n".join(out) + "\n"); f.close(); get_tree().quit()
func _snap(dir: String, n: String, after: float) -> void:
	await get_tree().create_timer(after).timeout; await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(dir.path_join(n + ".png"))

## --update=now or --update=close, with --feed= a pretend page on this computer: the installed game replaces itself
func _update(dir: String, out: PackedStringArray) -> void:
	var how := Game.opt("update"); var u := Updates; var t := Time.get_ticks_msec()
	while u.state != u.FOUND and Time.get_ticks_msec() - t < 240000: await get_tree().process_frame
	out.append("version %s, found %s, state %d" % [u.mine(), u.new_.get("version", "nothing"), u.state]); await _snap(dir, how + "_toast", 3.0)
	m.menu.open("update"); await _snap(dir, how + "_page", 1.0); get_viewport().disable_3d = true; u.begin(how); t = Time.get_ticks_msec()      # without the picture: that machine needs five seconds for each
	if how == "close":      # leave halfway: the rest has to come after the game is gone
		m.menu.back(); while u._have() == 0 and Time.get_ticks_msec() - t < 240000: await get_tree().process_frame
		out.append("closing with %d of %d MB here" % [u._have() / 1048576, u.new_.size / 1048576])
	var f := FileAccess.open(dir.path_join(how + ".txt"), FileAccess.WRITE); f.store_string("\n".join(out) + "\n"); f.close()
	if how == "close": m.quit()
	else: await get_tree().create_timer(400.0).timeout; f = FileAccess.open(dir.path_join("now_late.txt"), FileAccess.WRITE); f.store_string("still here: state %d, %s" % [u.state, u.last_fail]); f.close(); get_tree().quit()
