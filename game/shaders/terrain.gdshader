shader_type spatial;
render_mode skip_vertex_transform, diffuse_burley;
#include "res://shaders/common.gdshaderinc"
uniform int far_shade = 6;       // steps towards the sun for the shadows of far mountains
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D control_map : filter_linear_mipmap, repeat_disable;
uniform sampler2DArray tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D wood_map : filter_linear_mipmap, repeat_disable, hint_default_black;      // how high the trees stand over every spot
uniform float wood_from = 300.0;  // where the real shadows end
uniform float net = 96.0;         // squares from the eye to the edge of a ring
instance uniform float cell = 1.0; // and how large they are in this one
varying vec3 wp;
float ht(vec2 p) { return textureLod(height_map, map_mir(p), 0.0).r; }
void vertex() {
	vec2 g = VERTEX.xz;
	vec2 c = floor(g_cam.xz / (cell * 2.0) + .5) * cell * 2.0;
	vec2 p = c + g * cell;
	vec2 d = abs(p - g_cam.xz) / cell;
	float m = clamp((max(d.x, d.y) - net * .7) / (net * .235), 0.0, 1.0);
	p -= mod(g, 2.0) * cell * m;
	wp = vec3(p.x, ht(p), p.y);
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
	NORMAL = (VIEW_MATRIX * vec4(0, 1, 0, 0)).xyz;
}
float wood(vec2 p, float lod) { return textureLod(wood_map, p / 3072.0 + .5, lod).r * 26.0; }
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
	if (far <= 0.0) return t;
	vec3 av = textureLod(tex_a, vec3(.5, .5, l), 12.0).rgb; float m = .62 + .5 * noise2(p * .045) + .26 * noise2(p * .21 + 8.0);
	t.c = mix(t.c, av * m, far * .88); t.h = mix(t.h, .25 + .5 * noise2(p * .33), far * .6); t.n = normalize(mix(t.n, vec3(0.0, 0.0, 1.0), far * .8)); return t;
}
void fragment() {
	vec2 p = wp.xz; float dim = 1.0;
	float e = mix(2.0, 5.0, smoothstep(500.0, 1800.0, length(wp - g_cam)));
	vec3 N = normalize(vec3(ht(p - vec2(e, 0)) - ht(p + vec2(e, 0)), 2.0 * e, ht(p - vec2(0, e)) - ht(p + vec2(0, e))));
	vec4 ctl = texture(control_map, map_mir(p)); ctl.r = worn(p, ctl.r); float pool = 0.0;
	float dist = length(wp - g_cam);
	float far = smoothstep(60.0, 420.0, dist); float mid = max(far, smoothstep(12.0, 130.0, dist));
	float mac = fbm2(p * .035), mac2 = fbm2(p * .006 + 9.0);
	vec2 dx = dFdx(p), dy = dFdy(p);
	vec2 q = p + (vec2(noise2(p * .07), noise2(p * .07 + 31.0)) - .5) * 5.0;
	vec3 turfc = turf(p, ctl.a);
	{ float bl = smoothstep(60.0, 190.0, dist); if (bl > .0) turfc = mix(turfc, bloom_c(p, noise2(p * .5)) * .42, bl * bloom_at(p) * (1.0 - ctl.b) * (.10 + .22 * noise2(p * .22 + 5.0))); }      // drifts of flowers, past the last blade
	// turf: texture gives the detail, the palette gives the colour
	S s = rd(q / 5.0, 0.0, dx / 5.0, dy / 5.0);
	S s2 = rd(q.yx / 23.0, 0.0, dx.yx / 23.0, dy.yx / 23.0);
	s.c = turfc * (dot(mix(s.c, s2.c, .35 + far * .5), vec3(.4, .5, .1)) / .062) * .74;
	s.r = .95;
	// where the blades end the meadow goes on: tufts with dark between them, as deep in colour as the grass before it
	if (dist > 40.0) { float px = max(length(dx), length(dy)), tu = mix(noise2(p * vec2(.9, 1.0)), .5, smoothstep(.35, 1.1, px)), cl = mix(noise2(p * .31 + 3.0), .5, smoothstep(1.2, 3.5, px)), bd = noise2(p * .09 + 7.0);
	s.c *= mix(1.0, (.42 + .48 * tu + .34 * cl + .24 * bd) * .86, smoothstep(40.0, 150.0, dist)); }
	if (ctl.b > .02) { S t = melt(rd(q / 4.0, 2.0, dx / 4.0, dy / 4.0), 2.0, mid, p); t.c *= mix(vec3(1.0, .86, .62), vec3(.75, 1.0, .6), green_at(p)) * 1.45; over(s, t, ctl.b); }
	float up = N.y;
	float edge = (mac - .5) * .16; float rag = (noise2(p * .8) + noise2(p * 2.3) * .6 - .8) * .15 * (1.0 - far);      // a ragged line between turf, moss and rock, not a ruled one
	float mossy = smoothstep(.90, .82, up + edge + rag * .3);
	if (mossy > .01) { S t = melt(rd(q / 6.5, 7.0, dx / 6.5, dy / 6.5), 7.0, mid, p); t.c *= vec3(.62, .64, .6); over(s, t, mossy * .85); }
	if (ctl.r > .02) { S t = melt(rd(q / 4.0, 4.0, dx / 4.0, dy / 4.0), 4.0, mid, p);
		// stony here, trodden to smooth earth there, and hollows that hold the rain
		float trod = smoothstep(.40, .64, noise2(p * .09 + 21.0) * .6 + noise2(p * .037 + 5.0) * .4); vec3 av = textureLod(tex_a, vec3(.5, .5, 4.0), 12.0).rgb;
		t.c = mix(t.c, vec3(dot(av, vec3(.33))) * vec3(1.16, 1.0, .80) * (.55 + .8 * t.h), trod * .62) * mix(1.3, 1.02, trod); t.c = mix(t.c, vec3(dot(t.c, vec3(.33))), .22); t.n = normalize(mix(t.n, vec3(0.0, 0.0, 1.0), trod * .5));
		pool = smoothstep(.625, .68, noise2(p * .13 + 3.0) * .72 + noise2(p * .47) * .28 - t.h * .06) * smoothstep(.5, .8, ctl.r) * smoothstep(.45, .8, g_wet) * smoothstep(.975, .99, N.y) * smoothstep(260.0, 160.0, dist);
		over(s, t, min(ctl.r * 1.9, 1.0) * (.75 + mac * .5)); }      // begins where moss and blades end, or a pale strip of bare turf runs along the path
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
		float close = smoothstep(55.0, 18.0, dist);
		if (close > .01) {	// the grain of the stone, for who stands before it: each side of it seen straight on
			vec3 tw = pow(abs(N), vec3(6.0)); tw /= tw.x + tw.y + tw.z; vec3 dc = vec3(0.0), dn = vec3(0.0); const float y = 3.1; vec3 gx = dFdx(wp), gy = dFdy(wp);
			if (tw.x > .06) { S d = rd(wp.zy / y, 3.0, gx.zy / y, gy.zy / y); dc += d.c * tw.x; dn += d.n * tw.x; }
			if (tw.y > .06) { S d = rd(wp.xz / y, 3.0, gx.xz / y, gy.xz / y); dc += d.c * tw.y; dn += d.n * tw.y; }
			if (tw.z > .06) { S d = rd(wp.xy / y, 3.0, gx.xy / y, gy.xy / y); dc += d.c * tw.z; dn += d.n * tw.z; }
			float av = dot(textureLod(tex_a, vec3(.5, .5, 3.0), 12.0).rgb, vec3(.33)), lum = dot(dc, vec3(.33)) / max(av, .01);
			t.c *= mix(1.0, clamp(lum * lum, .35, 1.9), .8 * close); t.n = normalize(t.n + vec3(dn.xy * 1.1 * close, 0.0));
		}
		float al = mix(wp.x, wp.z, sx), strata = noise2(vec2(wp.y * .21 + mac2 * 6.0 + noise2(vec2(al * .03, wp.y * .02)) * 3.5, 3.0 + al * .022));      // bands that dip, thin out and break off
		t.c = mix(vec3(dot(t.c, vec3(.33))), t.c, .42) * mix(mix(.72, .84, far), mix(1.2, 1.1, far), strata) * vec3(.88, .9, .92);
		// a cliff is more than folds: ledges and broken faces, larger than any stone in the picture
		float fm = max(far, smoothstep(14.0, 90.0, dist));
		if (dist > 14.0) {
			float lg = noise2(vec2(al * .021 + 5.0, wp.y * .085 + mac2 * 5.0)), br = noise2(vec2(al * .055, wp.y * .034 + 17.0)), sm = noise2(vec2(al * .16, wp.y * .21));
			t.c *= mix(1.0, .55 + .5 * lg + .28 * br + .22 * sm, fm); N = normalize(N + vec3(br - .5, (lg - .5) * 1.5 + (sm - .5) * .5, br - .5) * .62 * fm * cliff);
			// steps a man high, dark under each edge, and cracks that run down between them
			float bend = noise2(vec2(al * .05, 9.0)) * 5.0 + noise2(vec2(al * .21, 4.0)) * 1.3, fl = (wp.y + bend) * .30, st = fract(fl), id = floor(fl), on = smoothstep(.35, .6, noise2(vec2(al * .045 + id * 7.3, id * 1.7)));
			float w = fwidth(fl), edge2 = smoothstep(.0, .10 + w, st) * smoothstep(1.0, .82 - w, st), ck = noise2(vec2(al * .30 + id * 3.1, wp.y * .07)), line = smoothstep(.055 + w * .2, .0, abs(ck - .5));
			float keep = smoothstep(.9, .25, w) * (1.0 - far * .6) * smoothstep(24.0, 75.0, dist);      // from close by the grain of the stone does this, and lines would look scratched in
			t.c *= mix(1.0, mix(.50, 1.08, edge2), on * keep) * mix(1.0, .62, line * keep * .8);
			N = normalize(N + vec3(0.0, (st - .55) * .9 * on * keep * cliff, 0.0));
			cliff *= 1.0 - .9 * smoothstep(.72, .9, st + (noise2(p * .9) - .5) * .35) * on * keep * smoothstep(.50, .66, up) * step(.01, 1.0 - far);      // turf holds on where a step is broad enough
		}
		over(s, t, cliff);
	}
	float sn = snow_line(wp, up);
	if (sn > .01) { S t = melt(rd(q / 7.0, 5.0, dx / 7.0, dy / 7.0), 5.0, mid, p); t.c = vec3(.74, .78, .84) * (.86 + t.h * .16); t.r = .72; over(s, t, sn); }
	float wet = g_wet * (.55 + .45 * smoothstep(.45, .7, mac)) * (1.0 - sn);
	wet = max(wet, smoothstep(31.4, 30.2, wp.y) * step(.5, g_wet) );
	pool *= 1.0 - sn; s.c *= mix(1.0, .62, wet) * mix(1.0, .5, pool); 
	if (pool > .01) {	// drops ring on the water while it rains
		vec2 sq = p * 2.2, id = floor(sq); float ph = fract(TIME * 1.3 + hash12(id)), rr = length(fract(sq) - .5 - (vec2(hash12(id + 7.0), hash12(id + 19.0)) - .5) * .4);
		float ring = sin((rr - ph * .42) * 46.0) * smoothstep(.09, .0, abs(rr - ph * .42)) * (1.0 - ph) * smoothstep(.75, .95, g_wet) * smoothstep(38.0, 12.0, dist);
		s.n = normalize(mix(s.n, normalize(vec3(normalize(fract(sq) - .5 + 1e-4) * ring * .22, 1.0)), smoothstep(.0, .5, pool)));
	}
	ALBEDO = s.c * mix(.82, 1.12, mac2);
	{	// the earth is dark under branches; and past the real shadows every tree still throws one
		float lod = log2(max(max(length(dx), length(dy)) / 1.5, 1.0)), k = smoothstep(wood_from * .78, wood_from, dist);
		ALBEDO *= mix(vec3(1.0), mix(vec3(.80, .78, .74), vec3(.50, .52, .54), max(k, smoothstep(60.0, 240.0, dist) * .6)), smoothstep(.5, 9.0, wood(p, lod)) * (1.0 - sn * .5));
		if (k > .0) {
			vec2 l = normalize(g_sun.xz + 1e-5); float rise = max(g_sun.y / max(length(g_sun.xz), .05), .28), dark = 0.0, st = 5.0;
			for (int i = 0; i < 4; i++) { dark = max(dark, smoothstep(-.5, 3.0, wood(p + l * st, lod) - rise * st)); st *= 1.75; }
			ALBEDO *= mix(vec3(1.0), vec3(.42, .47, .60), dark * k * smoothstep(.02, .16, g_sun.y));
		}
	}
	float away = smoothstep(230.0, 520.0, dist);
	if (dist > 700.0) {	// from far off the woods on the lower slopes are a dark coat with ragged edges
		float w = smoothstep(700.0, 1150.0, dist) * smoothstep(.36, .50, fbm2(p * .0052 + 9.0) + (noise2(p * .05) - .5) * .22) * smoothstep(.24, .44, N.y) * smoothstep(330.0, 250.0, wp.y + (noise2(p * .021) - .5) * 90.0) * smoothstep(48.0, 78.0, wp.y);
		ALBEDO = mix(ALBEDO, vec3(.030, .042, .022) * mix(.6, 1.5, noise2(p * .16)), w * .88); }
	if (away > .0) {
		// gullies are darker and ridges lighter, clouds drift over, and a mountain throws its shadow on the next
		float g1 = 13.0, hh = ht(p); float hollow = (ht(p + vec2(g1, 0)) + ht(p - vec2(g1, 0)) + ht(p + vec2(0, g1)) + ht(p - vec2(0, g1))) * .25 - hh;
		float shade = clamp(1.0 - hollow * .11, .45, 1.35);
		vec3 k = mix(vec3(1.0), shade * far_light(height_map, p, hh, far_shade, TIME), away); ALBEDO *= k;
	}
	{ vec4 q = air(wp); ALBEDO *= 1.0 - q.a; EMISSION = q.rgb * q.a + wave_light(p) * (1.0 - q.a); dim = 1.0 - q.a; }
	ROUGHNESS = mix(mix(max(s.r, .62), .44 + s.r * .22, wet), .17, smoothstep(.55, 1.0, pool));      // first flat, then smooth: or the edge shines in a white line
	SPECULAR = mix(mix(.14, .2, wet), .28, smoothstep(.55, 1.0, pool)) * dim;
	AO = mix(1.0, s.ao, .8); AO_LIGHT_AFFECT = .25;
	float str = mix(1.0, .35, far);
	vec3 n = normalize(N * s.n.z + ((vec3(1, 0, 0) - N * N.x) * s.n.x - (vec3(0, 0, 1) - N * N.z) * s.n.y) * str);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
}
