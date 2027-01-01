shader_type spatial;
render_mode depth_draw_opaque, cull_disabled, specular_schlick_ggx, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float rain = 0.0;
varying vec3 wp;
vec2 slope_at(vec2 p) {
	vec2 e = vec2(.12, 0.0); vec2 s = vec2(0.0); float t = TIME;
	for (int i = 0; i < 3; i++) {
		float f = .32 * pow(2.6, float(i)), a = .34 / pow(1.75, float(i)); vec2 d = vec2(cos(float(i) * 1.9), sin(float(i) * 1.9)) * t * (.35 + g_wind);
		vec2 q = p * f + d;
		float c = noise2(q); s += vec2(noise2(q + e.xy) - c, noise2(q + e.yx) - c) / e.x * a * f * .55;
	}
	return s * (.35 + g_wind * 1.1);
}
vec2 drops(vec2 p) {
	vec2 s = vec2(0.0);
	for (int i = 0; i < 2; i++) { vec2 q = p * 1.7 + float(i) * 13.7; vec2 id = floor(q); float h = hash12(id); float t = fract(TIME * .9 + h * 7.0); vec2 c = fract(q) - vec2(.3 + .4 * h, .3 + .4 * fract(h * 17.0)); float l = length(c); float w = sin((l - t * .45) * 60.0) * smoothstep(.09, .0, abs(l - t * .45)) * (1.0 - t); s += c / max(l, .01) * w; }
	return s;
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d0 = length(wp - g_cam);
	vec2 s = slope_at(wp.xz) * mix(1.0, .25, smoothstep(60.0, 700.0, d0)) + drops(wp.xz) * rain * .35 * smoothstep(60.0, 10.0, d0);
	vec3 n = normalize(vec3(-s.x, 1.0, -s.y));
	vec3 vn = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec2 rim = smoothstep(vec2(0.0), vec2(.07), min(SCREEN_UV, 1.0 - SCREEN_UV));      // no smears at the edge of the picture
	vec2 still = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xy;      // only what the waves add: calm water does not shift what lies under it
	vec2 uv = SCREEN_UV + (vn.xy - still) * (.06 * rim.x * rim.y) / max(1.0, -VERTEX.z * .06);
	vec4 q = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, textureLod(depth, uv, 0.0).r, 1.0);
	float th = VERTEX.z - q.z / q.w;
	if (th < 0.0) { uv = SCREEN_UV; q = INV_PROJECTION_MATRIX * vec4(uv * 2.0 - 1.0, textureLod(depth, uv, 0.0).r, 1.0); th = max(VERTEX.z - q.z / q.w, 0.0); }
	vec3 bed = textureLod(screen, uv, 0.0).rgb;
	vec3 ab = exp(-th * vec3(.62, .26, .22) * .8);
	vec3 deep = vec3(.010, .034, .036);
	float foam = smoothstep(.5, .0, th) * smoothstep(.35, .75, noise2(wp.xz * 3.0 + TIME * .4)) * .5;
	ALBEDO = deep * (1.0 - ab.g) + foam * .5;
	EMISSION = bed * ab * (1.0 - foam) * smoothstep(-.1, .05, 1.0);
	float fres = pow(1.0 - clamp(dot(vn, VIEW), 0.0, 1.0), 5.0);
	EMISSION *= 1.0 - fres;
	ROUGHNESS = .06 + smoothstep(100.0, 1500.0, d0) * .14; SPECULAR = .5; METALLIC = 0.0;
	NORMAL = vn;
	{ vec4 q9 = air(wp); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; EMISSION = (EMISSION + wave_light(wp.xz) * .6) * (1.0 - q9.a) + q9.rgb * q9.a; }
}
