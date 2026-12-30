shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
// A small flame: UV.y runs from the nozzle (0) to the tip (1).
#include "res://shaders/common.gdshaderinc"
uniform float power = 0.0;
uniform float seed = 0.0;
void fragment() {
	float y = UV.y, t = TIME * 5.0 + seed;
	float n = noise2(vec2(UV.x * 7.0 + seed, y * 4.0 - t * 2.0)) * .6 + noise2(vec2(UV.x * 15.0, y * 9.0 - t * 4.0)) * .4;
	float body = pow(clamp(1.0 - y - (n - .5) * .55, 0.0, 1.0), 1.9) * smoothstep(0.0, .04, y) * 1.5;
	float rim = pow(abs(dot(normalize(NORMAL), VIEW)), 2.2);                        // soft at the sides, as a round flame is
	vec3 c = mix(vec3(.16, .42, 1.0) * .8, vec3(1.0, .36, .06) * 1.7, smoothstep(.08, .5, y + (n - .5) * .3));
	c = mix(c, vec3(1.0, .82, .55) * 1.3, smoothstep(.3, .0, y) * rim * .6) * (.6 + n * .8);
	ALBEDO = c; ALPHA = body * rim * power * .8;
}
