extends "res://tests/base.gd"
## The first screen with Marrow awake: wherever it walks, the camera is over ground and water, out of the trees, and sees its head. Needs the trees: godot --headless --path game --fixed-fps 60 -- --test=title --awake=marrow --giants=marrow
func run() -> void:
	var g: Giant = m.giants.marrow; var w := Game.world; m.menu.open("title"); m.cam.held = m._title_cam; var low := 1e9; var hid := 0; var worst := 0; var at := Vector3.ZERO; var n := 0; var row := 0; var q := PhysicsRayQueryParameters3D.new(); q.collision_mask = 1 | 2 | 32
	get_tree().paused = false; var step := float(Game.opt("step", "90"))
	for i in int(2400.0 / step):
		g.place(i * step); m.title_y = -1e4; row = 0
		for j in 360:
			await get_tree().process_frame; var c: Vector3 = m.cam.cam.global_position; low = minf(low, c.y - maxf(w.height(c.x, c.z), w.surface(c)))
			if j % 30: continue
			n += 1; q.from = c; q.to = g.hull.now * Vector3(0, 8, -46); var h := get_viewport().world_3d.direct_space_state.intersect_ray(q)
			if h and not h.collider is MovingPart: hid += 1; row += 1; if row > worst: worst = row; at = c
			elif not h or h.collider is MovingPart: row = 0
	check(low > .9, "never under the ground or the lake: %.1f m over it" % low); check(hid < n * .1, "its head is in sight: hidden in %d of %d looks, longest %.1f s at %.0v" % [hid, n, worst * .5, at])
