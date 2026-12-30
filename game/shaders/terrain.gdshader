shader_type spatial;
render_mode skip_vertex_transform, diffuse_burley;
#include "res://shaders/common.gdshaderinc"
uniform int far_shade = 6;       // steps towards the sun for the shadows of far mountains
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D control_map : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
float ht(vec2 p) { return textureLod(height_map, map_mir(p), 0.0).r; }
void vertex() {
	float cell = exp2(VERTEX.y);
	vec2 g = VERTEX.xz;
	vec2 c = floor(g_cam.xz / (cell * 2.0) + .5) * cell * 2.0;
	vec2 p = c + g * cell;
	vec2 d = abs(p - g_cam.xz) / cell;
	float m = clamp((max(d.x, d.y) - 68.0) / 22.0, 0.0, 1.0);
	p -= mod(g, 2.0) * cell * m;
	wp = vec3(p.x, ht(p), p.y);
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(0, 1, 0, 0)).xyz;
}
struct S { vec3 c; float h; vec3 n; float r; float ao; };
S rd(vec2 uv, float l, vec2 dx, vec2 dy) {
	vec4 a = textureGrad(tex_a, vec3(uv, l), dx, dy), b = textureGrad(tex_n, vec3(uv, l), dx, dy);
	vec2 n = b.xy * 2.0 - 1.0;
	return S(a.rgb, a.a, vec3(n, sqrt(max(0.0, 1.0 - dot(n, n)))), b.z, b.w);
}
void over(inout S s, S t, float w) {
	// the higher stones of the new layer show first
	float k = smoothstep(0.0, .35, w * 1.35 - (1.0 - t.h) * (1.0 - w) * .9 + (w - 1.0) * .2);
	s.c = mix(s.c, t.c, k); s.h = mix(s.h, t.h, k); s.n = mix(s.n, t.n, k); s.r = mix(s.r, t.r, k); s.ao = mix(s.ao, t.ao, k);
}
// from far away a repeated picture shows as a pattern: let it melt into its own average colour, with broad uneven patches
S melt(S t, float l, float far, vec2 p) {
	vec3 av = textureLod(tex_a, vec3(.5, .5, l), 12.0).rgb; float m = .62 + .5 * noise2(p * .045) + .26 * noise2(p * .21 + 8.0);
	t.c = mix(t.c, av * m, far * .88); t.h = mix(t.h, .25 + .5 * noise2(p * .33), far * .6); t.n = normalize(mix(t.n, vec3(0.0, 0.0, 1.0), far * .8)); return t;
}
void fragment() {
	vec2 p = wp.xz; float dim = 1.0;
	float e = mix(2.0, 5.0, smoothstep(500.0, 1800.0, length(wp - g_cam)));
	vec3 N = normalize(vec3(ht(p - vec2(e, 0)) - ht(p + vec2(e, 0)), 2.0 * e, ht(p - vec2(0, e)) - ht(p + vec2(0, e))));
	vec4 ctl = texture(control_map, map_mir(p));
	float dist = length(wp - g_cam);
	float far = smoothstep(60.0, 420.0, dist); float mid = max(far, smoothstep(12.0, 130.0, dist));
	float mac = fbm2(p * .035), mac2 = fbm2(p * .006 + 9.0);
	vec2 dx = dFdx(p), dy = dFdy(p);
	vec2 q = p + (vec2(noise2(p * .07), noise2(p * .07 + 31.0)) - .5) * 5.0;
	vec3 turfc = turf(p, ctl.a);
	// turf: texture gives the detail, the palette gives the colour
	S s = rd(q / 5.0, 0.0, dx / 5.0, dy / 5.0);
	S s2 = rd(q.yx / 23.0, 0.0, dx.yx / 23.0, dy.yx / 23.0);
	s.c = turfc * (dot(mix(s.c, s2.c, .35 + far * .5), vec3(.4, .5, .1)) / .062) * .74;
	s.r = .95;
	if (ctl.b > .02) { S t = melt(rd(q / 4.0, 2.0, dx / 4.0, dy / 4.0), 2.0, mid, p); t.c *= mix(vec3(1.0, .86, .62), vec3(.75, 1.0, .6), green_at(p)) * 1.45; over(s, t, ctl.b); }
	float up = N.y;
	float edge = (mac - .5) * .16; float rag = (noise2(p * .8) + noise2(p * 2.3) * .6 - .8) * .15 * (1.0 - far);      // a ragged line between turf, moss and rock, not a ruled one
	float mossy = smoothstep(.90, .82, up + edge + rag * .3);
	if (mossy > .01) { S t = melt(rd(q / 6.5, 7.0, dx / 6.5, dy / 6.5), 7.0, mid, p); t.c *= vec3(.62, .64, .6); over(s, t, mossy * .85); }
	if (ctl.r > .02) { S t = melt(rd(q / 4.0, 4.0, dx / 4.0, dy / 4.0), 4.0, mid, p); t.c *= 1.25; over(s, t, ctl.r * (.75 + mac * .5)); }
	float shore = smoothstep(36.0, 30.5, wp.y + mac * 4.0);
	if (shore > .01) { S t = melt(rd(q / 3.2, 6.0, dx / 3.2, dy / 3.2), 6.0, mid, p); t.c *= vec3(.36, .33, .28); over(s, t, shore); }
	float cliff = smoothstep(.80, .66, up + edge + rag);
	if (cliff > .005) {
		vec3 bw = pow(abs(N), vec3(4.0)); float sx = bw.x / (bw.x + bw.z);
		vec3 w3 = wp; w3.y *= .8;
		vec3 ddx = dFdx(w3), ddy = dFdy(w3);
		float z = 14.0;
		S a = rd(w3.zy / z, 3.0, ddx.zy / z, ddy.zy / z), b = rd(w3.xy / z, 3.0, ddx.xy / z, ddy.xy / z);
		S t; t.c = mix(b.c, a.c, sx); t.h = mix(b.h, a.h, sx); t.n = mix(b.n, a.n, sx); t.r = mix(b.r, a.r, sx); t.ao = mix(b.ao, a.ao, sx);
		if (up > .6) { float k = smoothstep(.6, .78, up); S g = rd(wp.xz / z, 3.0, ddx.xz / z, ddy.xz / z); t.c = mix(t.c, g.c, k); t.h = mix(t.h, g.h, k); t.n = mix(t.n, g.n, k); }      // seen from the side only, a level spot would be smeared
		S f = rd(w3.zy / 71.0 * step(.5, sx) + w3.xy / 71.0 * step(sx, .5), 3.0, ddx.xy / 71.0, ddy.xy / 71.0);
		t.c = mix(t.c, f.c, .3 + far * .45);
		float strata = noise2(vec2(wp.y * .21 + mac2 * 6.0, 3.0));
		t.c = mix(vec3(dot(t.c, vec3(.33))), t.c, .42) * mix(.72, 1.2, strata) * vec3(.88, .9, .92);
		over(s, t, cliff);
	}
	float sn = snow_line(wp, up);
	if (sn > .01) { S t = melt(rd(q / 7.0, 5.0, dx / 7.0, dy / 7.0), 5.0, mid, p); t.c = vec3(.74, .78, .84) * (.86 + t.h * .16); t.r = .72; over(s, t, sn); }
	float wet = g_wet * (.55 + .45 * smoothstep(.45, .7, mac)) * (1.0 - sn);
	wet = max(wet, smoothstep(31.4, 30.2, wp.y) * step(.5, g_wet) );
	s.c *= mix(1.0, .62, wet);
	ALBEDO = s.c * mix(.82, 1.12, mac2);
	float away = smoothstep(230.0, 520.0, dist);
	{	// from far off the woods on the lower slopes are a dark coat with ragged edges
		float w = smoothstep(700.0, 1150.0, dist) * smoothstep(.36, .50, fbm2(p * .0052 + 9.0) + (noise2(p * .05) - .5) * .22) * smoothstep(.24, .44, N.y) * smoothstep(330.0, 250.0, wp.y + (noise2(p * .021) - .5) * 90.0) * smoothstep(48.0, 78.0, wp.y);
		ALBEDO = mix(ALBEDO, vec3(.030, .042, .022) * mix(.6, 1.5, noise2(p * .16)), w * .88); }
	if (away > .0) {
		// gullies are darker and ridges lighter, clouds drift over, and a mountain throws its shadow on the next
		float g1 = 13.0, hh = ht(p); float hollow = (ht(p + vec2(g1, 0)) + ht(p - vec2(g1, 0)) + ht(p + vec2(0, g1)) + ht(p - vec2(0, g1))) * .25 - hh;
		float shade = clamp(1.0 - hollow * .11, .45, 1.35); vec2 cp = p * .00125 - vec2(.86, .5) * TIME * .0045;
		shade *= mix(.58, 1.12, smoothstep(.34, .66, noise2(cp) * .7 + noise2(cp * 2.7 + 4.0) * .3));
		vec2 l = normalize(g_sun.xz + 1e-5); float rise = g_sun.y / max(length(g_sun.xz), .05), dark = 0.0, st = 26.0;
		for (int i = 0; i < far_shade; i++) { dark = max(dark, smoothstep(0.0, 16.0 + st * .06, ht(p + l * st) - hh - rise * st)); st *= 1.75; }
		vec3 k = mix(vec3(1.0), shade * mix(vec3(1.0), vec3(.40, .46, .60), dark), away); ALBEDO *= k;
	}
	{ vec4 q = air(wp); ALBEDO *= 1.0 - q.a; EMISSION = q.rgb * q.a; dim = 1.0 - q.a; }
	ROUGHNESS = mix(max(s.r, .62), .44 + s.r * .22, wet);
	SPECULAR = mix(.14, .2, wet) * dim;
	AO = mix(1.0, s.ao, .8); AO_LIGHT_AFFECT = .25;
	float str = mix(1.0, .35, far);
	vec3 n = normalize(N * s.n.z + ((vec3(1, 0, 0) - N * N.x) * s.n.x - (vec3(0, 0, 1) - N * N.z) * s.n.y) * str);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
