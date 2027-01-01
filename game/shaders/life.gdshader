shader_type spatial;
render_mode skip_vertex_transform, cull_disabled, diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
// Small tin creatures and plants. All they do happens here, from the clock, the ground and where Burr is:
// the game only says how much of it has come back (alive). Written by tools/make_life.py: UV.x which piece, UV.y where its joint sits.
uniform int kind = 0;          // 0 duck, 1 frog, 2 reed, 3 beetle, 4 flower, 5 bird, 6 sheep, 7 butterfly, 8 mushrooms
uniform float alive = 1.0;
uniform float water = 30.0;
uniform float night = 0.0;
uniform float reach = 90.0;    // where they have shrunk away
uniform float lit = 0.0;       // the glass: eyes
uniform vec3 paints[8] : source_color;
uniform sampler2D height_map : filter_linear, repeat_disable;
varying vec3 lp;
varying flat float pick;        // which of four colours this one has
float ht(vec2 p) { return textureLod(height_map, map_uv(p), 0.0).r; }
mat3 rx(float a) { float c = cos(a), s = sin(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }
mat3 rz(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }
void turn(inout vec3 v, inout vec3 n, vec3 at, mat3 m) { v = at + m * (v - at); n = m * n; }
// looking along f, standing on up
mat3 stand(vec3 f, vec3 up) { vec3 x = normalize(cross(f, up)); return mat3(x, up, -normalize(cross(up, x))); }
void vertex() {
	vec3 v = VERTEX, n = NORMAL; lp = VERTEX; vec4 q = INSTANCE_CUSTOM; pick = q.w; float t = TIME, ph = q.x * 6.283; int part = int(floor(UV.x + .01)); float at = UV.y;
	vec3 o = MODEL_MATRIX[3].xyz; mat3 B = mat3(MODEL_MATRIX); float big = length(B[0]); B /= big;
	float come = smoothstep(0.0, .25, alive * 1.25 - q.x);          // one after another
	vec2 away = o.xz; float side = part == 1 ? 1.0 : -1.0;
	if (kind == 0) {
		float a = ph + t * (.10 + q.y * .07) * (q.z > .5 ? 1.0 : -1.0), r = 2.5 + q.y * 4.0, w = q.z > .5 ? 1.0 : -1.0;
		vec2 p = o.xz + vec2(cos(a), sin(a) * .7) * r + vec2(sin(a * 2.3 + ph), cos(a * 1.7)) * .8; vec2 f = normalize(vec2(-sin(a), cos(a) * .7) * w);
		vec2 d = p - g_player.xz; float dl = length(d); float fl = smoothstep(7.0, 1.5, dl) * step(abs(g_player.y - water), 5.0); p += d / max(dl, .1) * fl * 3.5; f = normalize(mix(f, d / max(dl, .1), fl * .8));
		come *= smoothstep(.12, .4, water - ht(p));
		if (part == 5) { float dip = smoothstep(.86, .93, sin(t * .31 + ph * 3.0)) * (1.0 - fl); turn(v, n, vec3(0, .3, -.24), rx(-dip * 1.9 + sin(t * 1.3 + ph) * .06)); }
		if (part == 1 || part == 2) turn(v, n, vec3(side * at, .28, 0), rz(side * (fl * (.5 + .5 * sin(t * 24.0 + ph)) + .06 + smoothstep(.97, 1.0, sin(t * .53 + ph * 5.0)) * (.5 + .5 * sin(t * 22.0)))));
		mat3 tilt = rz(sin(t * 1.7 + ph) * .05) * rx(sin(t * 1.2 + ph * 2.0) * .045); v = tilt * v; n = tilt * n;
		B = stand(vec3(f.x, 0, f.y), vec3(0, 1, 0)); o = vec3(p.x, water - .05 + sin(t * 1.4 + ph) * .025, p.y);
	} else if (kind == 1) {
		vec3 f0 = -B[2]; float T = t / (2.6 + q.y * 3.0) + q.x * 9.0, i = floor(T), k = smoothstep(.86, 1.0, fract(T));
		vec2 a = vec2(hash12(vec2(i, ph)), hash12(vec2(i + 7.0, ph))) - .5, b = vec2(hash12(vec2(i + 1.0, ph)), hash12(vec2(i + 8.0, ph))) - .5;
		vec2 p = o.xz + mix(a, b, k) * 1.7, f = normalize(b - a + .001); float up = sin(k * 3.1416);
		float w = smoothstep(6.5, 3.6, distance(o.xz + a * 1.7, g_player.xz)); w = smoothstep(q.y * .3, .7 + q.y * .3, w);     // Burr comes: into the water with it
		vec2 in_ = o.xz + f0.xz * (3.2 + q.y); p = mix(p, in_, w); f = normalize(mix(f, f0.xz, min(w * 4.0, 1.0)));
		float g = ht(p), air = max(up * .32, sin(w * 3.1416) * .9), leg = max(up, sin(w * 3.1416));
		if (part == 3) turn(v, n, vec3(0, .12, .04), rx(leg * 1.5)); if (part == 4) turn(v, n, vec3(0, .15, at), rx(-leg * .8));
		if (part == 0) v.y *= 1.0 + sin(t * 5.0 + ph) * .025 * (1.0 - leg);
		mat3 m = rx(cos(max(k, w) * 3.1416) * .5 * step(.02, leg)); v = m * v; n = m * n;
		B = stand(vec3(f.x, 0, f.y), vec3(0, 1, 0)); o = vec3(p.x, max(g, water - .19) + air, p.y); come *= smoothstep(1.5, .5, abs(water - ht(MODEL_MATRIX[3].xz)));
	} else if (kind == 2 || kind == 4) {
		if (kind == 4) {
			float open = come * (1.0 - night * .85) * (.86 + .14 * sin(t * .4 + ph));
			if (UV.x >= .99) { float a = (UV.x - 1.0) / .99 * 6.2832, up = .22 + (1.0 - open) * 1.12; vec3 d = vec3(cos(a), 0, sin(a)); v += (d * (cos(up) - 1.0) + vec3(0, 1, 0) * sin(up)) * at; n = normalize(mix(n, vec3(0, 1, 0) - d * (1.0 - open), .7)); }
			come = smoothstep(0.0, .5, alive * 1.5 - q.x);
		}
		vec3 w = wind_at(o.xz, t); float h = max(v.y, 0.0), tall = kind == 2 ? .16 : .3; vec3 d = o - g_player.xyz; float l = length(d); vec3 push = vec3(d.x, 0, d.z) / max(l, .1) * smoothstep(1.9, .3, l) * .8;
		vec3 bend = (w * .55 + vec3(sin(t * 1.9 + ph), 0, cos(t * 1.6 + ph)) * .04 + push) * h * h * tall / (kind == 2 ? 1.0 : .5);
		v += transpose(B) * bend; v.y -= dot(bend, bend) * .3;
	} else if (kind == 3) {
		float dir = q.z > .5 ? 1.0 : -1.0, go = t * (.055 + q.y * .03), s = go + sin(go * 5.0 + ph) * .16, r = 4.0 + q.y * 5.0, a = ph + s * dir;      // now quick, now slow
		vec2 p = o.xz + vec2(cos(a), sin(a)) * r, f = vec2(-sin(a), cos(a)) * dir; vec2 d = p - g_player.xz; float dl = length(d), fl = smoothstep(4.5, 1.0, dl); p += d / max(dl, .1) * fl * 2.2; f = normalize(mix(f, d / max(dl, .1), fl * .6));
		float step_ = s * r * 15.0 + fl * 14.0; if (part == 3 || part == 4) { float k = step_ + (part == 3 ? 0.0 : 3.1416); turn(v, n, vec3(v.x, .32, at), rx(sin(k) * .45)); v.y += max(cos(k), 0.0) * .06; }
		if (part == 5) turn(v, n, vec3(0, .3, -.2), rx(sin(t * 2.3 + ph) * .12)); else v.y += abs(sin(step_)) * .014;
		float h = ht(p); vec3 up = normalize(vec3(ht(p - vec2(1, 0)) - ht(p + vec2(1, 0)), 2.0, ht(p - vec2(0, 1)) - ht(p + vec2(0, 1))));
		B = stand(normalize(vec3(f.x, 0, f.y)), up); o = vec3(p.x, h + .01, p.y);
	} else if (kind == 5) {
		float sp = .16 + q.w * .05, a = ph * .16 + t * sp + q.z * 6.283 * .06, r = 26.0 + q.y * 16.0 + sin(t * .11 + q.z * 5.0) * 7.0;
		vec2 c = vec2(sin(t * .043), cos(t * .037)) * 26.0; vec3 p = o + vec3(c.x + cos(a) * r, sin(a * 2.0 + q.z * 3.0) * 4.0 + sin(t * .5 + ph) * 1.3, c.y + sin(a) * r * .8);
		vec3 f = normalize(vec3(-sin(a), cos(a * 2.0 + q.z * 3.0) * .16, cos(a) * .8)); float beat = smoothstep(-.35, .5, sin(t * .63 + ph * 2.0)), fl = sin(t * (8.5 + q.w * 2.0) + ph) * beat * .72 + .12;
		if (part == 1 || part == 2) { float outer = step(.2, fract(UV.x)); if (outer > .5) turn(v, n, vec3(side * .5, .05, 0), rz(side * (sin(t * (8.5 + q.w * 2.0) + ph - .9) * beat * .5 - .06))); turn(v, n, vec3(side * .05, .03, 0), rz(side * fl)); }
		else v.y -= fl * .07;
		B = stand(f, normalize(vec3(-cos(a) * .55, 1.0, -sin(a) * .55))); o = p; away = p.xz;
	} else if (kind == 6) {
		float g = q.y, amp = q.w;           // q: which, how far walked, head down 0..1 (above 1: ears up), stride
		if (part == 3 || part == 4) turn(v, n, vec3(v.x, .66, at), rx(sin(g + (part == 3 ? 0.0 : 3.1416)) * .62 * amp));
		else v.y += abs(sin(g)) * .07 * amp;
		if (part == 5) { float down = min(q.z, 1.0), munch = down * sin(t * 5.0 + ph) * .05; turn(v, n, vec3(0, .98, -.46), rx(-down * 1.05 + munch + sin(g * 2.0) * .06 * amp)); v.y -= down * .1; }
	}
	else if (kind == 7) {      // from one resting place to another, resting with slow wings; up and away from Burr; gone at night and in the wet
		float T = t / (5.0 + q.y * 5.0) + q.x * 9.0, i = floor(T), k = smoothstep(.42, 1.0, fract(T));
		vec2 a = vec2(hash12(vec2(i, ph)), hash12(vec2(i + 7.0, ph))) - .5, b = vec2(hash12(vec2(i + 1.0, ph)), hash12(vec2(i + 8.0, ph))) - .5; float go = sin(k * 3.1416);
		vec2 p = o.xz + mix(a, b, k) * 6.5 + vec2(sin(t * 2.3 + ph), cos(t * 1.9 + ph * 2.0)) * .45 * go, f = normalize(b - a + .001); vec2 d = p - g_player.xz; float dl = length(d), fl = smoothstep(3.6, 1.2, dl);
		p += d / max(dl, .1) * fl * 1.8; f = normalize(mix(f, d / max(dl, .1), fl * .7)); float air = max(go, fl), beat = mix(.75 + .55 * sin(t * 1.3 + ph), sin(t * 21.0 + ph) * 1.05 + .2, smoothstep(0.0, .15, air));
		if (part == 1 || part == 2) turn(v, n, vec3(0), rz(side * beat));
		B = stand(vec3(f.x, 0, f.y), vec3(0, 1, 0)); o = vec3(p.x, ht(p) + .34 + go * (.5 + q.y * .7) + fl * 1.3 + sin(t * 3.1 + ph) * .12 * air, p.y); away = p; come *= (1.0 - smoothstep(.2, .6, night)) * (1.0 - smoothstep(.45, .8, g_wet)) * smoothstep(.8, 1.9, distance(o, g_cam));      // never across the lens
	} else if (kind == 8) { float l = distance(o, g_player.xyz), duck = smoothstep(2.1, .9, l); v.y *= 1.0 - duck * .45; v.xz *= 1.0 + duck * .12; }
	float far = kind == 5 ? 1.0 : smoothstep(reach, reach * .82, distance(away, g_cam.xz)); come *= far;
	if (come < .004) { VERTEX = vec3(0.0); } else { v = o + B * (v * big * (kind == 2 || kind == 4 || kind == 8 ? come : min(come * 1.4, 1.0))); VERTEX = (VIEW_MATRIX * vec4(v, 1.0)).xyz; }
	NORMAL = normalize((VIEW_MATRIX * vec4(B * n, 0.0)).xyz);
}
void fragment() {
	int layer = int(floor(COLOR.b * 8.0)), paint = int(floor(COLOR.a * 16.0)) & 7; float ao = COLOR.r, fine = noise2(lp.xy * 34.0 + lp.z * 27.0), wide = noise2(lp.zx * 7.0 + lp.y * 9.0);
	if (kind > 6 && paint == 1) paint = pick < .25 ? 1 : pick < .5 ? 2 : pick < .75 ? 4 : 5;
	vec3 c = paints[paint]; float m = .1, r = .5;
	if (layer == 2) { c = vec3(.085, .08, .078); m = .7; r = .5; } else if (layer == 3) { c = vec3(.42, .41, .39); m = .85; r = .34; } else if (layer == 5) { c = vec3(.17, .105, .055); m = 0.0; r = .8; } else if (layer == 6) { c = vec3(.58, .33, .15); m = .85; r = .33; }
	c *= .82 + fine * .3;
	if (kind != 2 && kind != 4 && kind != 5 && kind != 7) { float rust = smoothstep(.62, .86, wide * .75 + fine * .35 + (1.0 - ao) * .25); c = mix(c, vec3(.17, .07, .028), rust * .75); r = mix(r, .85, rust); m *= 1.0 - rust * .6; float bare = COLOR.g * smoothstep(.3, .6, fine); c = mix(c, vec3(.5, .47, .43), bare * .7); m = mix(m, .8, bare); }
	if (kind == 2 || kind == 4) { c *= mix(.6, 1.1, smoothstep(0.0, .5, lp.y)); if (layer == 6) c *= vec3(.42, .36, .34); BACKLIGHT = c * .5; r = layer == 6 ? .45 : .72; m = layer == 6 ? .8 : 0.0; }
	if (kind == 5 || kind == 7) BACKLIGHT = c * .5;
	if (kind == 8) {      // dull skin with pale flecks on the cap, earth at the foot, snow on top where there is snow
		vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz, wn = mat3(INV_VIEW_MATRIX) * normalize(FRONT_FACING ? NORMAL : -NORMAL); m = 0.0; r = .78;
		if (paint != 0 && paint != 3) { float fleck = smoothstep(.70, .78, noise2(vec2(atan(lp.z, lp.x) * 7.0 + pick * 30.0, lp.y * 62.0) + lp.xz * 26.0)); c = mix(c * mix(.72, 1.08, wide), vec3(.72, .66, .52), fleck * .8); BACKLIGHT = c * .25; }
		else c *= mix(vec3(.38, .30, .20), vec3(.86, .80, .68), smoothstep(0.0, .1, lp.y)) * (.75 + fine * .35);
		c = mix(c, vec3(.74, .78, .84), snow_line(wp, abs(wn.y)) * step(ao, 1.01) * smoothstep(.45, .7, wn.y));
	}
	c *= mix(.45, 1.0, smoothstep(0.0, .8, ao)); r = mix(r, .2, g_wet * .6);
	if (lit > 0.0) { ALBEDO = vec3(.05, .03, .01); EMISSION = vec3(1.0, .56, .16) * lit * (1.0 + night); ROUGHNESS = .1; }
	else { ALBEDO = c; ROUGHNESS = r; METALLIC = m; SPECULAR = kind == 2 || kind == 4 || kind == 8 ? .16 : .45; AO = ao; AO_LIGHT_AFFECT = .25; if (kind == 8 && paint == 3) EMISSION = vec3(.25, .85, .62) * smoothstep(.3, .9, night) * .55; }
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
	{ vec4 q9 = air((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; EMISSION = EMISSION * (1.0 - q9.a * .5) + q9.rgb * q9.a; }
}
