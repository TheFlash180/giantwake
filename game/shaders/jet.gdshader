shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A small flame: UV.y runs from the nozzle (0) to the tip (1).
#include "res://shaders/common.gdshaderinc"
uniform float power = 0.0;
uniform float seed = 0.0;
void fragment() {
	float y = UV.y, t = TIME * 5.0 + seed;
	float n = noise2(vec2(UV.x * 7.0 + seed, y * 4.0 - t * 2.0)) * .6 + noise2(vec2(UV.x * 15.0, y * 9.0 - t * 4.0)) * .4;
	float body = smoothstep(1.0, .15, y + (n - .5) * .7) * smoothstep(0.0, .05, y);
	float rim = pow(abs(dot(normalize(NORMAL), VIEW)), 1.6);                        // soft at the sides, as a round flame is
	vec3 c = mix(vec3(.30, .62, 1.0) * 2.2, vec3(1.0, .50, .14) * 2.6, smoothstep(.05, .55, y + (n - .5) * .25));
	c = mix(c, vec3(1.0, .93, .8) * 3.4, smoothstep(.35, .0, y) * rim * .7);
	ALBEDO = c; ALPHA = body * rim * power;
}
