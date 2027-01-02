shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, diffuse_lambert, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D control_map : filter_linear, repeat_disable;
uniform float tile = 40.0;
uniform float near = 0.0;
uniform float reach = 20.0;
uniform float tall = .55;
uniform float wide = 1.0;
varying vec3 col;
varying float tip;
varying vec3 glow;
float ht(vec2 p) { return textureLod(height_map, map_uv(p), 0.0).r; }
void vertex() {
	vec2 o = MODEL_MATRIX[3].xz;
	vec2 w = g_cam.xz + mod(o - g_cam.xz + tile * .5, tile) - tile * .5;
	float r = hash12(o * 3.1), r2 = hash12(o * 7.7 + 2.0);
	float d = distance(w, g_cam.xz);
	float fade = smoothstep(reach, reach * .8, d) * (near > 0.0 ? smoothstep(near * .78, near, d) : 1.0);
	vec3 at = vec3(0.0); if (fade > 0.0) {      // otherwise it is too far, or the other kind of blade stands here
	vec4 c = textureLod(control_map, map_uv(w), 0.0);
	c.r = worn(w, c.r); float h = ht(w);
	float hx = ht(w + vec2(1.5, 0)), hz = ht(w + vec2(0, 1.5));
	vec3 n = normalize(vec3(h - hx, 1.5, h - hz));
	float gr = green_at(w);
	float ok = (1.0 - smoothstep(.12, .5, c.r)) * (1.0 - c.b * .72) * smoothstep(.80, .88, n.y) * smoothstep(31.5, 34.0, h) * (1.0 - snow_line(vec3(w.x, h, w.y), n.y) * 1.3);
	float patchy = smoothstep(.25, .62, fbm2(w * .045 + 2.0));
	ok *= mix(.45 + patchy * .6, .75 + patchy * .5, gr);
	float size = step(r2, ok * 1.05) * smoothstep(0.0, .3, ok) * fade;
	if (size > 0.0) {      // otherwise nothing grows here
	float hgt = tall * (.55 + r * .9) * mix(.8, 1.12, patchy) * mix(.86, 1.12, gr) * size;
	hgt *= mix(.12, 1.0, smoothstep(.8, 3.2, d));      // never a blade across the lens
	bool petal = UV.x > 1.5; float fl = bloom_at(w) * (1.0 - c.b) * size, r3 = hash12(o * 5.3 + 9.0); fl = r3 < fl * fl * .95 ? smoothstep(0.0, .25, fl) : 0.0; hgt *= 1.0 + .28 * step(.01, fl);
	float a = r * 6.283; mat2 rot = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec2 xz = rot * VERTEX.xz * wide * sqrt(max(size, 0.0));
	float k = VERTEX.y; // 0 at the root, 1 at the tip
	vec3 v = vec3(w.x + xz.x, 0.0, w.y + xz.y);
	v.y = h - (n.x * xz.x + n.z * xz.y) / max(n.y, .3) - .03;
	vec3 wi = wind_at(w, TIME);
	float bend = k * k;
	vec3 push = vec3(0.0);
	vec3 pd = vec3(w.x, h, w.y) - g_player.xyz; float pl = length(pd);
	push += vec3(pd.x, 0, pd.z) / max(pl, .1) * smoothstep(g_player.w * 1.7, 0.0, pl) * 1.1;
	v += (wi * .75 + push) * bend * hgt * 1.35 + vec3(0, hgt * k * (1.0 - .35 * min(dot(wi, wi) + dot(push, push), 1.4) * k), 0);
	if (petal) { vec3 op = NORMAL * UV.y; op.xz = rot * op.xz; v += op * fl * wide * (.036 + .018 * r2) * (1.0 + smoothstep(8.0, 120.0, d) * 4.0); }
	col = turf(w, c.a) * mix(.62, 1.35, k) * (.85 + r2 * .3);
	col = mix(col, col * vec3(1.25, 1.1, .75), step(.86, r) * k);
	if (petal) col = UV.y < .1 ? vec3(.60, .36, .04) : bloom_c(w, fract(r3 * 91.7)) * mix(.7, 1.0, UV.y);
	tip = k; glow = wave_light(w) * 1.3;
	at = (VIEW_MATRIX * vec4(v, 1.0)).xyz;
	vec3 bn = normalize(n * 1.4 + vec3(rot[0].x, 0.0, rot[0].y) * .35 * (petal ? 0.0 : sign(UV.x - .5)) + wi * .4);
	NORMAL = normalize((VIEW_MATRIX * vec4(bn, 0.0)).xyz);
	} }
	VERTEX = at;
}
void fragment() {
	ALBEDO = col;
	ROUGHNESS = mix(.8, .5, g_wet); SPECULAR = mix(.14, .105, g_wet);      // more, and a wet meadow against the sun shines white as frost
	AO = mix(.45, 1.0, tip); AO_LIGHT_AFFECT = .5;
	BACKLIGHT = col * 1.3 * tip;
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	{ vec4 q9 = air((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; BACKLIGHT *= 1.0 - q9.a; EMISSION = q9.rgb * q9.a + glow * tip * (1.0 - q9.a); }
}
