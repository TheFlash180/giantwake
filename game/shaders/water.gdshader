shader_type spatial;
render_mode depth_draw_opaque, cull_disabled, specular_schlick_ggx, shadows_disabled;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D screen : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D depth : hint_depth_texture, filter_nearest, repeat_disable;
uniform float rain = 0.0;
varying vec3 wp;
uniform int mirror = 16;      // steps of the look along the mirrored ray; 0: the sky alone is mirrored
// the slope of the waves, and in z what of it is too small for a dot this wide: that part is not drawn but makes the water duller (drawn, it was blue grit)
vec3 slope_at(vec2 p, float dot_w) {
	vec2 e = vec2(.12, 0.0); vec3 s = vec3(0.0); float t = TIME;
	for (int i = 0; i < 4; i++) {
		float f = .123 * pow(2.6, float(i)), a = .595 / pow(1.75, float(i)); vec2 d = vec2(cos(float(i) * 1.9 - 1.9), sin(float(i) * 1.9 - 1.9)) * t * (.35 + g_wind);
		float seen = 1.0 - smoothstep(.22, .75, dot_w * f), w = a * f * .55; s.z += w * (1.0 - seen); if (seen <= 0.0) continue;
		vec2 q = p * f + d; float c = noise2(q); s.xy += vec2(noise2(q + e.xy) - c, noise2(q + e.yx) - c) / e.x * w * seen;
	}
	float gust = smoothstep(.25, .75, noise2(p * vec2(.011, .027) + t * .02 * (.5 + g_wind)) * .65 + noise2(p * vec2(.05, .09) - t * .03) * .35);      // lanes of calm between the gusts
	return s * (.35 + g_wind * 1.1) * mix(.35, 1.25, gust);
}
// beside the picture it goes on as its own mirror: wrong, but mountains beside mountains, where the bare sky made a pale strip
float inside(float x) { return 1.0 - abs(1.0 - abs(x)); }
vec2 drops(vec2 p) {
	vec2 s = vec2(0.0);
	for (int i = 0; i < 2; i++) { vec2 q = p * 1.7 + float(i) * 13.7; vec2 id = floor(q); float h = hash12(id); float t = fract(TIME * .9 + h * 7.0); vec2 c = fract(q) - vec2(.3 + .4 * h, .3 + .4 * fract(h * 17.0)); float l = length(c); float w = sin((l - t * .45) * 60.0) * smoothstep(.09, .0, abs(l - t * .45)) * (1.0 - t); s += c / max(l, .01) * w; }
	return s;
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d0 = length(wp - g_cam);
	float dot_w = max(length(dFdx(wp.xz)), length(dFdy(wp.xz)));
	vec3 s3 = slope_at(wp.xz, dot_w); vec2 s = s3.xy + drops(wp.xz) * rain * .35 * smoothstep(60.0, 10.0, d0);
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
	ROUGHNESS = clamp(.06 + s3.z * .55, .06, .34); SPECULAR = .5; METALLIC = 0.0;
	if (mirror > 0 && fres > .01) {      // the shore, the trees and the giants stand on their heads in it, as far as they are in the picture
		vec3 mn = normalize((VIEW_MATRIX * vec4(normalize(vec3(-s.x * .5, 1.0, -s.y * .5)), 0.0)).xyz), r = reflect(-VIEW, mn); r = normalize(r + VIEW_MATRIX[1].xyz * max(0.0, .01 - dot(r, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz)));
		float far = 3200.0, grow = pow(far / .8, 1.0 / float(mirror)), t0 = 0.0, t1 = .8 * mix(1.0, grow, fract(52.9829 * fract(dot(floor(FRAGCOORD.xy), vec2(.06711, .00584))))); float hit = 0.0; vec2 at = vec2(0.0);
		for (int i = 0; i < mirror; i++) {
			vec3 v = VERTEX + r * t1; vec4 c = PROJECTION_MATRIX * vec4(v, 1.0); if (c.w <= 0.0) break;
			vec2 u = c.xy / c.w * .5 + .5; if (u.y < 0.0 || u.y > 1.0 || abs(u.x - .5) > .95) break; u.x = inside(u.x);
			vec4 k = INV_PROJECTION_MATRIX * vec4(u * 2.0 - 1.0, textureLod(depth, u, 0.0).r, 1.0); float over = k.z / k.w - v.z;
			if (over > 0.0 && over < (t1 - t0) * 1.5 + 2.0) {
				float lo = t0, hi = t1; for (int j = 0; j < 5; j++) { float m = (lo + hi) * .5; vec3 v2 = VERTEX + r * m; vec4 c2 = PROJECTION_MATRIX * vec4(v2, 1.0); vec2 u2 = c2.xy / c2.w * .5 + .5; u2.x = inside(u2.x); vec4 k2 = INV_PROJECTION_MATRIX * vec4(u2 * 2.0 - 1.0, textureLod(depth, u2, 0.0).r, 1.0); if (k2.z / k2.w > v2.z) { hi = m; at = u2; } else lo = m; }
				if (at == vec2(0.0)) at = u;
				hit = smoothstep(0.0, .08, min(at.y, 1.0 - at.y)); break;
			}
			t0 = t1; t1 *= grow;
		}
		vec3 there = textureLod(screen, at, ROUGHNESS * 9.0).rgb; float part = .02 + .98 * fres * (1.0 - ROUGHNESS);
		EMISSION += there * hit * part; SPECULAR *= 1.0 - hit;
	}
	NORMAL = vn;
	{ vec4 q9 = air(wp); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; EMISSION = (EMISSION + wave_light(wp.xz) * .6) * (1.0 - q9.a) + q9.rgb * q9.a; }
}
