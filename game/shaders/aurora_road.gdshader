shader_type spatial;
render_mode cull_disabled;
// The last road: aurora woven solid, dark glass with cold fire in it.
#include "res://shaders/common.gdshaderinc"
uniform float dawn = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float x = UV.x * 2.0 - 1.0, ax = abs(x), d = UV.y;
	float veil = noise2(vec2(x * 2.2 + sin(d * .05) * 1.5, d * .035 - TIME * .22)); float silk = noise2(vec2(x * 13.0, d * .06 - TIME * .4));
	vec3 cold = mix(vec3(.05, .95, .55), vec3(.45, .22, 1.0), smoothstep(.35, .75, veil + ax * .2)); vec3 warm = mix(vec3(1.0, .45, .16), vec3(1.0, .75, .35), veil);
	vec3 col = mix(cold, warm, dawn);
	float edge = smoothstep(.86, .93, ax) * smoothstep(1.0, .965, ax);
	float ch = fract(d / 7.0 + ax * .26 - TIME * .6); float v = smoothstep(.0, .04, ch) * smoothstep(.16, .11, ch) * step(ax, .34);
	float near = smoothstep(70.0, 4.0, distance(wp, g_player.xyz));
	ALBEDO = vec3(.012, .02, .03); ROUGHNESS = .25; METALLIC = .0; SPECULAR = .5;
	EMISSION = col * (.10 + silk * silk * .45 * (1.0 - ax * .4) + edge * 2.2 + v * (.35 + near));
}
