extends "res://tests/base.gd"
## No tree or big stone grows into a giant, asleep or walking.  (The tongues between the Thresher's bodies hang 40 m up and lag behind a giant that is put somewhere: not counted.) Needs the trees and all giants: godot --headless --path game --fixed-fps 60 -- --test=trees [--say]
## --fell writes the list of those to leave out (assets/world/felled.json); run it again after gen_world.py or a change of a giant's road or legs
var fat := 1.9
var seen := {}
var now_d := 0.0
var ground: Array[RID] = []
func touching(g: Giant, far: float) -> Dictionary:
	var out := {}; var q := PhysicsShapeQueryParameters3D.new(); var sh := CylinderShape3D.new(); q.shape = sh; q.collision_mask = 1 | 2; q.exclude = ground; var ss := p.get_world_3d().direct_space_state
	for i in Game.world.flora.tree_spots.size():
		var t: Vector3 = Game.world.flora.tree_spots[i]; if Vector2(t.x - g.pos.x, t.y - g.pos.z).length() > far: continue
		sh.radius = fat * t.z; sh.height = 11.0 * t.z; q.transform = Transform3D(Basis.IDENTITY, Vector3(t.x, Game.world.height(t.x, t.y) + 7.0 * t.z, t.y))
		for h in ss.intersect_shape(q, 256): if h.collider is MovingPart and h.collider.giant and not String(h.collider.name).begins_with("tongue"): out[i] = t; if Game.has("why") and not seen.has(i): seen[i] = 1; print("      at %.0f m: %s %s, tree %.0v" % [now_d, h.collider.giant.id, h.collider.name, Vector3(t.x, 0, t.y)])
	for i in rocks.size():      # the same for every stone taller than Burr
		var r: Array = rocks[i]; if Vector2(r[0].x - g.pos.x, r[0].z - g.pos.z).length() > far: continue
		var b := BoxShape3D.new(); b.size = r[1] * (.8 if fat < 2.5 else 1.0); q.shape = b; q.transform = r[2]
		for h in ss.intersect_shape(q, 256): if h.collider is MovingPart and h.collider.giant and not String(h.collider.name).begins_with("tongue"): out[-1 - i] = Vector3(r[0].x, r[0].z, r[1].y); if Game.has("why") and not seen.has(-1 - i): seen[-1 - i] = 1; print("      at %.0f m: %s %s, stone %.0v, %.1v big" % [now_d, h.collider.giant.id, h.collider.name, r[0], r[1]])
	return out
var rocks := []      # where its foot is, how big, where its box is
func find_rocks() -> void:
	for n in Game.world.flora.stone_nodes:
		var mi: MultiMeshInstance3D = n[0]; if float(n[1]) < 100.0: continue      # ferns and pebbles
		var bb := mi.multimesh.mesh.get_aabb()
		for i in mi.multimesh.instance_count:
			var t := Transform3D(Basis.IDENTITY, mi.position) * mi.multimesh.get_instance_transform(i); var sc := t.basis.get_scale(); var big := bb.size * sc
			if big.y > 2.5: rocks.append([t.origin, big, Transform3D(t.basis.orthonormalized(), t * bb.get_center())])
	print("    big stones: ", rocks.size())
func run() -> void:
	m.weather.set_process(false); await secs(.3)
	for b: StaticBody3D in m.find_children("*", "StaticBody3D", true, false): if not b is AnimatableBody3D: ground.append(b.get_rid())      # a hillside fills the answer and hides a foot
	find_rocks(); print("    left aside: ", ground.size()); var all := {}; var fell := Game.has("fell"); var list := Game.world.flora.felled.duplicate(); fat = float(Game.opt("fat", "2.5" if fell else "1.9"))
	for id in m.giants: var g: Giant = m.giants[id]; var a := touching(g, 110.0); print("    %s asleep: %d %s" % [id, a.size(), a.values()]); all[id] = a.size(); for t in a.values(): list.append(Vector2(t.x, t.y))
	check(all.values().all(func(n): return n == 0), "no tree or big stone in a sleeping giant %s" % all)
	for id in m.giants:
		var g: Giant = m.giants[id]; if not id in Game.ORDER or not id in Game.opt("only", id): continue
		var got := {}; var d := 0.0; g.rise = 1.0
		while d < g.route_len:
			now_d = d; g.place(d); for o: Giant in m.giants.values(): if o.leader == g: o.rise = 1.0; o.place(d - o.lag)
			await tick(); await tick()
			for o: Giant in m.giants.values(): if o == g or o.leader == g: got.merge(touching(o, 110.0))
			d += float(Game.opt("step", "3" if fell else "7"))
		for t in got.values(): list.append(Vector2(t.x, t.y))
		print("    %s on its road: %d" % [id, got.size()]); if Game.has("say"): print("      ", got.values())
		check(got.size() == 0, "%s walks clear of every tree and big stone (%d)" % [id, got.size()])
	if fell:
		var f := FileAccess.open("res://assets/world/felled.json", FileAccess.WRITE); f.store_string("[\n" + ",\n".join(Array(list).map(func(v): return "[%.1f, %.1f]" % [v.x, v.y])) + "\n]\n"); print("    left out: ", list.size())
