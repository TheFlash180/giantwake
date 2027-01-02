shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://shaders/common.gdshaderinc"
// Old machines. No unwrapping: textures are laid on from the sides in the part's own space.
uniform sampler2DArray tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 paints[8] : source_color;
uniform float moss = .5;
uniform float scale = 6.0;
uniform float valley = 0.0;    // stands on the ground: snow lies on it where it lies about it
uniform float clean = 0.0;     // small, well kept things
uniform float fan = 0.0;       // its floors are boards laid like the slats of a fan: the grain runs outward with them
uniform vec2 horn = vec2(0.0); // the Wether's horns curl about this height and depth
varying vec3 lp; varying vec3 ln; varying vec3 wn; varying vec3 wp;
void vertex() { lp = VERTEX; ln = NORMAL; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	float layer = floor(COLOR.b * 8.0); int paint = int(floor(COLOR.a * 16.0)) & 7;
	vec3 N = normalize(ln), P = lp / (layer == 5.0 ? scale * .5 : (layer == 4.0 ? scale * .6 : scale));
	vec3 bw = pow(abs(N), vec3(6.0)); bw /= bw.x + bw.y + bw.z;
	vec3 dx = dFdx(P), dy = dFdy(P);
	if (fan > .5 && layer == 5.0 && abs(N.y) > .8) {
		float k = 1.0 / (scale * .5), q = max(length(lp.xz), .1); vec3 ex = dFdx(lp), ey = dFdy(lp);
		P.xz = vec2(q, atan(lp.x, lp.z) * 12.0) * k; dx.xz = vec2(dot(lp.xz, ex.xz) / q, (ex.x * lp.z - ex.z * lp.x) / (q * q) * 12.0) * k; dy.xz = vec2(dot(lp.xz, ey.xz) / q, (ey.x * lp.z - ey.z * lp.x) / (q * q) * 12.0) * k;
	}
	vec4 a = vec4(0.0), b = vec4(0.0); vec3 tn = vec3(0.0);
	if (bw.x > .08) { vec4 s = textureGrad(tex_a, vec3(P.zy, layer), dx.zy, dy.zy), t = textureGrad(tex_n, vec3(P.zy, layer), dx.zy, dy.zy); a += s * bw.x; b += t * bw.x; tn += vec3(0.0, -(t.y * 2.0 - 1.0), t.x * 2.0 - 1.0) * bw.x; }
	if (bw.y > .08) { vec4 s = textureGrad(tex_a, vec3(P.xz, layer), dx.xz, dy.xz), t = textureGrad(tex_n, vec3(P.xz, layer), dx.xz, dy.xz); a += s * bw.y; b += t * bw.y; tn += vec3(t.x * 2.0 - 1.0, 0.0, -(t.y * 2.0 - 1.0)) * bw.y; }
	if (bw.z > .08) { vec4 s = textureGrad(tex_a, vec3(P.xy, layer), dx.xy, dy.xy), t = textureGrad(tex_n, vec3(P.xy, layer), dx.xy, dy.xy); a += s * bw.z; b += t * bw.z; tn += vec3(t.x * 2.0 - 1.0, -(t.y * 2.0 - 1.0), 0.0) * bw.z; }
	float ws = 1.0 / max(.001, dot(step(vec3(.08), bw), bw)); a *= ws; b *= ws;
	float ao = COLOR.r, wear = COLOR.g;
	float grime = fbm2(lp.xz * .33 + lp.y * .21), fine = noise2(lp.xy * 3.1 + lp.z * 2.3);
	vec3 c = a.rgb; float rough = b.z, metal = .15;
	float lum = dot(a.rgb, vec3(.33));
	vec3 rust = mix(vec3(.105, .042, .018), vec3(.24, .105, .04), fine);
	if (layer < 1.5) {
		// paint keeps the colour we choose; the picture says where it has gone
		float gone = layer < .5 ? smoothstep(.12, .045, a.r) : smoothstep(.055, .09, abs(a.g - .072) + fine * .02);
		gone = max(gone * (1.0 - clean), smoothstep(.62, .80, grime + (1.0 - ao) * .45) * (1.0 - clean * .8));
		c = paints[paint] * (layer < .5 ? lum / .10 : lum / .062); c = min(c, vec3(.85));
		c = mix(c, paints[paint] * .92, smoothstep(.92, .97, clean) * .85);
		c = mix(c, rust * mix(.7, 1.3, a.a), gone); rough = mix(mix(.62, .42, clean), .88, gone); metal = mix(.05, .35, gone);
	} else if (layer < 2.5) { c = mix(c, vec3(lum) * .8, .55) * .62; metal = .55; rough = clamp(rough * .85, .35, .9); }
	else if (layer < 3.5) { c = mix(vec3(lum), c, .6) * vec3(.72, .74, .76); metal = .5; }
	else if (layer < 4.5) { c = mix(vec3(lum), c, .5) * .72; metal = 0.0; rough = .9; }
	else if (layer < 5.5) { c = c * vec3(.42, .33, .25); metal = 0.0; }
	else if (layer < 6.5) { c = mix(c * vec3(1.35, .95, .75), vec3(.16, .34, .27) * (lum / .07), smoothstep(.56, .74, grime + (1.0 - ao) * .3) * .75 * (1.0 - clean)); metal = .75; rough = clamp(rough * .75, .28, .8); }
	else { c *= .6; metal = 0.0; }
	// paint numbers 8-15: bright metal (plate, copper) or coloured stone (masonry) in paint 0-7
	if (COLOR.a >= .5 && layer > 2.5 && layer < 6.5) {
		float l = lum / (layer < 3.5 ? .069 : (layer < 4.5 ? .224 : .063)), dull = smoothstep(.60, .84, grime + (1.0 - ao) * .4);
		c = min(paints[paint] * clamp(mix(1.0, l, .55), .35, 1.7), vec3(.85));
		if (layer < 3.5 || layer > 5.5) { c = mix(c, c * vec3(.42, .36, .30), dull * .85); metal = mix(.9, .45, dull); rough = mix(clamp(b.z * .62, .24, .55), .72, dull); }
	}
	bool horned = horn.y != 0.0 && layer == 4.0 && paint == 7 && COLOR.a >= .5; float filled = length(fwidth(lp));
	if (horned) {      // grown, not built: rings where it stood still each winter, fine threads along it, dark at the root and in the furrows, worn to a shine at the tip
		vec2 o = lp.yz - horn; float q = atan(o.y, o.x), far = max(length(o), .5); if (abs(lp.x) > 11.0 && q < .35) q += TAU;
		float t = q * 15.25 + (noise2(vec2(lp.x * .6, far * .6)) - .5) * .9, w = abs(fract(t / 3.0 + .17) - .5) * 2.0, grow_ = smoothstep(-.7, 6.4, q);
		float furrow = smoothstep(.72, 1.0, w), thread = noise2(vec2(q * 3.0, lp.x * 9.0 + far * 7.0)) * .6 + noise2(vec2(q * 7.0, lp.x * 21.0 - far * 17.0)) * .4; thread = mix(thread, .5, smoothstep(.02, .10, filled));
		float fine_ring = noise2(vec2(t * 4.0, 3.0)); fine_ring = mix(fine_ring, .5, smoothstep(.05, .25, filled));
		c = mix(vec3(.20, .125, .065), vec3(.50, .40, .26), smoothstep(.0, .55, grow_ + (thread - .5) * .5)); c = mix(c, vec3(.10, .065, .04), smoothstep(.86, 1.0, grow_) * .75);
		c *= (.72 + .56 * thread) * (1.0 - .62 * furrow) * (.84 + .32 * fine_ring); rough = mix(.40, .62, thread) + furrow * .25; metal = 0.0;
		vec3 along = vec3(0.0, -o.y, o.x) / far; tn = along * (fract(t / 3.0 + .17) < .5 ? 1.0 : -1.0) * smoothstep(.55, .9, w) * .55 + cross(N, along) * (thread - .5) * .5;
	}
	float bare = horned ? 0.0 : wear * smoothstep(.35, .6, fine * .7 + grime * .55) * (layer < 3.5 || layer > 5.5 ? 1.0 : .3);
	c = mix(c, vec3(.36, .33, .30), bare * .8); metal = mix(metal, .85, bare); rough = mix(rough, .38, bare);
	c *= mix(.42, 1.0, smoothstep(.0, .75, ao));
	// streaks below edges
	float st = noise2(vec2(lp.x * 2.3 + lp.z * 2.3, lp.y * .12)); c *= 1.0 - .28 * smoothstep(.55, .85, st) * (1.0 - abs(wn.y)) * (1.0 - clean);
	float m = 0.0, mw = wn.y * .72 + (1.0 - ao) * .42; if (mw > -.195 && moss > .0 && COLOR.r < .9990) m = smoothstep(.38, .78, mw + (fbm2(lp.xz * .55 + lp.y * .3) - .5) * 1.15) * moss;
	if (m > .01) {
		vec4 g = texture(tex_a, vec3(P.xz * 1.7 + P.yy * .4, 7.0));
		vec3 mc = mix(vec3(.13, .115, .055), vec3(.052, .088, .02), clamp(g_grow + g_wet * .4, 0.0, 1.0)) * (.55 + g.a * 1.1);
		c = mix(c, mc, m); rough = mix(rough, .95, m); metal *= 1.0 - m; tn *= 1.0 - m * .5;
	}
	// snow in drifts: thick in the corners and high up, swept off in between, and the grain of what it lies on shows through where it is thin
	float high = clamp((wp.y + g_snow * 140.0 - 300.0) / 150.0, 0.0, 1.0), s = 0.0;
	if (high > .0) { float drift = fbm2(lp.xz * .47 + lp.y * .2 + 5.0) * .8 + fine * .12 + (1.0 - ao) * .35 - (lum - .1) * .25;
	s = smoothstep(.55, .8, wn.y + (fine - .5) * .25) * smoothstep(.0, .07, high) * smoothstep(.46, .66, high * .58 + drift * .8 - .04) * (1.0 - clean); }
	if (valley > .0) s = max(s, snow_line(wp, wn.y + (fine - .5) * .2)); c = mix(c, vec3(.74, .78, .84), s); rough = mix(rough, .75, s); metal *= 1.0 - s;
	float wet = g_wet * (1.0 - m) * smoothstep(-.4, .6, wn.y + grime * .4); c *= 1.0 - wet * .28; rough = mix(rough, .16, wet * .75);
	ALBEDO = c; METALLIC = metal; ROUGHNESS = rough; SPECULAR = .45;
	AO = mix(ao, 1.0, .1) * mix(1.0, b.w, .7); AO_LIGHT_AFFECT = .3;
	NORMAL = normalize((VIEW_MATRIX * MODEL_MATRIX * vec4(normalize(N + tn * .85 * (1.0 - .9 * smoothstep(.92, .97, clean))), 0.0)).xyz);
	{ vec4 q9 = air(wp); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; METALLIC *= 1.0 - q9.a; EMISSION = q9.rgb * q9.a; }
}
