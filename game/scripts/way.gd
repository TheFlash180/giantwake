class_name Way
extends Node3D
## Places the player marked on the map, in the order they were marked. The next one stands in the valley as a column of light and at the edge of sight as a
## pin with its distance; when Burr is there it goes, and the one after it is next. A mark can also be put on a giant, and then it walks along.

const MOST := 5
const PINK := Color(1.0, .46, .78)
const HIGH := 150.0
var main: Node
var beams: Array[MeshInstance3D] = []

func _init(m: Node) -> void: main = m; name = "Way"

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	var c := CylinderMesh.new(); c.top_radius = 1.0; c.bottom_radius = 1.0; c.height = HIGH; c.radial_segments = 20; c.rings = 1; c.cap_top = false; c.cap_bottom = false
	for i in MOST: var b := MeshInstance3D.new(); b.mesh = c; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.visible = false; var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/beam.gdshader"); b.material_override = sm; add_child(b); beams.append(b)

func list() -> Array: return Game.S.way
## where a mark is now: [x, z] on the ground, or a giant by its name
func at(q: Variant) -> Vector3:
	if q is String: return main.giants[q].pos if main.giants.has(q) else Vector3.ZERO
	return Vector3(q[0], maxf(Game.world.height(q[0], q[1]), Game.world.lake_y), q[1])

## puts a mark there, or takes away the one that is: true when there is one afterwards
func toggle(q: Variant, room := 12.0) -> int:
	var l := list(); var i := find(q, room)
	if i >= 0: l.remove_at(i); Game.dirty = true; return 0
	if l.size() >= MOST: return -1
	l.append(q if q is String else [snappedf(q[0], .1), snappedf(q[1], .1)]); Game.dirty = true; return 1
func find(q: Variant, room := 12.0) -> int:
	var l := list()
	for i in l.size():
		if q is String or l[i] is String:
			if q is String and l[i] is String and q == l[i]: return i
		elif Vector2(l[i][0], l[i][1]).distance_to(Vector2(q[0], q[1])) < room: return i
	return -1

func shows() -> bool: return main.phase == "play" and not main.finale.on and main.runs.on < 0
func goals() -> Array:
	if not shows() or list().is_empty(): return []
	var q: Variant = list()[0]; return [{at = at(q) + Vector3.UP * (main.giants[q].stand * main.giants[q].rise + 34.0 if q is String else 6.0), col = PINK, way = true}]

func _process(_dt: float) -> void:
	var on := shows(); var l := list(); var cam := get_viewport().get_camera_3d(); var o: Vector3 = Game.player.global_position if Game.player else Vector3.ZERO
	for i in beams.size():
		var b := beams[i]; b.visible = on and cam != null and i < l.size()
		if not b.visible: continue
		var p := at(l[i]); var d := cam.global_position.distance_to(p); var w := clampf(d / 130.0, .7, 9.0); b.position = p + Vector3.UP * (HIGH * .5 - 2.0); b.scale = Vector3(w, 1.0, w)
		(b.material_override as ShaderMaterial).set_shader_parameter("power", (1.0 if i == 0 else .3) * smoothstep(5.0, 30.0, d))
	if not on or l.is_empty() or main.busy(): return
	var q: Variant = l[0]; var there: bool = main.pl.ride != null and main.pl.ride.giant == main.giants.get(q) if q is String else false
	if there or Vector2(at(q).x - o.x, at(q).z - o.z).length() < (30.0 if q is String else 11.0):
		l.pop_front(); Game.dirty = true; Sound.play("spark", Vector3.INF, -4, .85); main.ctl.rumble(.15, .3, .12)
		main.hud.note("You are there", Words.t("%d more on your way") % l.size() if l.size() else "")
