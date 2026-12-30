class_name Boot
extends CanvasLayer
## The first thing on the screen, while the valley is being laid out.
var bar: ColorRect
var want := 0.0
var c: Control
func _init() -> void: layer = 50; process_mode = Node.PROCESS_MODE_ALWAYS
func _ready() -> void:
	c = Control.new(); c.set_anchors_preset(Control.PRESET_FULL_RECT); add_child(c)
	var b := ColorRect.new(); b.color = Color(.03, .035, .04); b.set_anchors_preset(Control.PRESET_FULL_RECT); c.add_child(b)
	var l := Ui.label("G I A N T W A K E", 76, Ui.PALE, 1); l.set_anchors_and_offsets_preset(Control.PRESET_CENTER); l.grow_horizontal = Control.GROW_DIRECTION_BOTH; l.grow_vertical = Control.GROW_DIRECTION_BOTH; c.add_child(l)
	var back := ColorRect.new(); back.color = Color(Ui.PALE, .12); back.set_anchors_and_offsets_preset(Control.PRESET_CENTER); back.size = Vector2(360, 2); back.position += Vector2(-180, 80); c.add_child(back)
	bar = ColorRect.new(); bar.color = Ui.AMBER; bar.size = Vector2(0, 2); back.add_child(bar)
func to(k: float) -> void: want = maxf(want, k); k = want; if bar: bar.size.x = 360.0 * clampf(k, 0, 1)
func go() -> void: var tw := create_tween(); tw.tween_property(c, "modulate:a", 0.0, .8); tw.tween_callback(queue_free)
