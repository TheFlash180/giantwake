shader_type spatial;
render_mode skip_vertex_transform, unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
#include "res://shaders/common.gdshaderinc"
// Tiny lanterns that drift about at night. They keep a little way from Burr.
uniform float on = 0.0;
uniform float reach = 90.0;
varying float glow;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; vec4 q = INSTANCE_CUSTOM; float t = TIME * (.22 + q.y * .2), h = q.x * 6.283;
	o += vec3(sin(t + h) * 1.9 + sin(t * 2.3 + h * 3.0) * .5, sin(t * 1.4 + h * 2.0) * .55, cos(t * .8 + h) * 1.9 + cos(t * 2.1 + h * 2.0) * .5);
	vec3 d = o - g_player.xyz; float l = length(d); o += d / max(l, .1) * smoothstep(3.0, .5, l) * 1.4;
	float beat = smoothstep(.0, .55, sin(TIME * (.7 + q.y * .8) + h * 4.0) + .35);
	glow = beat * smoothstep(q.x * .7, q.x * .7 + .3, on) * smoothstep(reach, reach * .7, distance(o, g_cam));
	float s = glow > .004 ? .13 + distance(o, g_cam) * .0022 : 0.0;
	VERTEX = (VIEW_MATRIX * vec4(o, 1.0)).xyz + vec3(VERTEX.xy * s, 0.0);
}
void fragment() { float r = length(UV - .5) * 2.0; float core = smoothstep(.22, .06, r), halo = pow(max(1.0 - r, 0.0), 2.6); ALBEDO = (vec3(1.0, .82, .38) * core * 3.2 + vec3(1.0, .62, .16) * halo * .55) * glow; }
