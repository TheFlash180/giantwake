shader_type spatial;
// A lit window: not a yellow plate but a room behind glass, which shifts as you pass. Dark glass by day.
#include "res://shaders/common.gdshaderinc"
uniform vec3 colour : source_color = vec3(1.0, .66, .30);
uniform float power = .02;
varying vec3 op;
varying vec3 on_;
void vertex() { op = VERTEX; on_ = NORMAL; }
void fragment() {
	vec3 n = normalize(on_), side = normalize(cross(vec3(0.0, 1.0, 0.0), n) + vec3(1e-4, 0.0, 0.0));
	vec3 eye = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz, d = normalize(op - eye); float into = max(-dot(d, n), .25);
	vec2 at = vec2(dot(op, side), op.y) + floor(dot(op, n) * 3.0) * 7.3, go = vec2(dot(d, side), d.y) / into;
	vec2 back = at + go * 1.5, mid = at + go * .55;      // the far wall, and what stands before it
	float lamp = smoothstep(.30, .72, noise2(back * vec2(1.0, .8) + 3.0)), thing = smoothstep(.50, .60, noise2(mid * vec2(2.3, 1.5) + 21.0)), cloth = noise2(vec2(at.x * 17.0, at.y * .7));
	float light = (.62 + .62 * lamp) * (1.0 - .42 * thing) * (.82 + .3 * cloth);
	vec3 c = mix(colour * colour * vec3(1.0, .72, .5), colour * mix(vec3(1.0), vec3(1.0, 1.28, 1.7), lamp), clamp(light, 0.0, 1.0));
	ALBEDO = vec3(.02, .025, .03); ROUGHNESS = .1; SPECULAR = .6; EMISSION = c * light * power * 1.15;
	vec4 q9 = air((MODEL_MATRIX * vec4(op, 1.0)).xyz); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; EMISSION = EMISSION * (1.0 - q9.a) + q9.rgb * q9.a;
}
