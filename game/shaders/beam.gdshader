shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A column of light over a place marked on the map. UV.y runs from the top (0) to the ground (1).
uniform vec3 colour : source_color = vec3(1.0, .46, .78);
uniform float power = 1.0;
void fragment() {
	float side = pow(abs(dot(normalize(NORMAL), VIEW)), 2.5), y = 1.0 - UV.y;
	float ring = pow(fract(y * 5.0 - TIME * .35), 7.0) * .5;
	ALBEDO = colour * (1.0 + side * .5); ALPHA = side * pow(1.0 - y, 1.6) * (.34 + ring) * power;
}
