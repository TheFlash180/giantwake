// Shared by everything that stands on the ground, so grass and earth always agree.
global uniform float g_grow;
global uniform float g_was;        // how green it was before the wave of a waking giant came by
global uniform vec4 g_wave;        // that wave: x, z, how far it has come, how strong
global uniform vec3 g_wave_c;
global uniform float g_wet;
global uniform float g_wind;
global uniform float g_snow;
global uniform vec3 g_cam;
global uniform vec4 g_player;
global uniform vec4 g_foot;
global uniform vec3 g_air_low;
global uniform vec3 g_air_blue;
global uniform vec3 g_air_sun;
global uniform float g_air_k;
global uniform vec3 g_sun;
const float MAP = 4098.0; // 2049 samples, 2 m apart
const float HALF = 2049.0;
vec2 map_uv(vec2 p) { return (p + HALF) / MAP; }
// past the edge of the map the mountains go on as a mirror of themselves
vec2 map_mir(vec2 p) { vec2 u = map_uv(p); return 1.0 - abs(1.0 - mod(u, 2.0)); }
float hash12(vec2 p) { vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
// leaves between the camera and Burr, or right before the lens, thin out (0 gone, 1 there)
float veil(vec3 p, vec2 px) {
	vec3 a = g_cam, b = g_player.xyz; vec3 ab = b - a; float k = clamp(dot(p - a, ab) / max(dot(ab, ab), .01), 0.0, 1.0);
	float d = distance(p, a + ab * k); float f = min(smoothstep(.75, 1.5, d), smoothstep(1.3, 2.6, distance(p, a)));
	return step(fract(52.9829 * fract(dot(floor(px), vec2(.06711, .00584)))), f * 1.001);      // an even pattern: loose dots look like dirt
}
// one tree hands over to its coarser self dot by dot, by its own distance: x how much of it is there, y how much of it has gone again
vec2 handover(vec3 o, vec4 band) { float d = distance(o, g_cam); return vec2(smoothstep(band.x, band.y, d), smoothstep(band.z, band.w, d)); }
bool gone(vec2 h, vec2 px) { float n = fract(52.9829 * fract(dot(floor(px), vec2(.00584, .06711)))); return n >= h.x * 1.001 || n < h.y; }
float noise2(vec2 p) {
	vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1, 0)), f.x), mix(hash12(i + vec2(0, 1)), hash12(i + vec2(1, 1)), f.x), f.y);
}
float fbm2(vec2 p) { return noise2(p) * .53 + noise2(p * 2.03 + 7.1) * .27 + noise2(p * 4.1 + 3.7) * .2; }
// how green a place has become: the green spreads in patches as g_grow rises
float green_at(vec2 p) { float g = g_wave.w > 0.0 ? mix(g_was, g_grow, smoothstep(0.0, 70.0, g_wave.z - distance(p, g_wave.xy))) : g_grow; return smoothstep(-.12, .22, g * 1.35 - fbm2(p * .011) ); }
// the front of the wave: steep before, long behind
float wave_at(vec2 p) {
	if (g_wave.w <= 0.0) return 0.0;
	float d = g_wave.z - distance(p, g_wave.xy); return g_wave.w * smoothstep(-7.0, 0.0, d) * smoothstep(20.0 + g_wave.z * .07, 0.0, d);
}
vec3 wave_light(vec2 p) { float k = wave_at(p); return k > 0.0 ? g_wave_c * k * k * (.45 + .9 * noise2(p * .35)) : vec3(0.0); }
vec3 turf(vec2 p, float dryness) {
	float m = fbm2(p * .021 + 4.0), k = noise2(p * .13);
	vec3 dead = mix(vec3(.235, .185, .098), vec3(.30, .245, .145), m) * mix(.82, 1.12, k);
	vec3 live = mix(vec3(.040, .078, .018), vec3(.092, .112, .030), m) * mix(.85, 1.15, k);
	return mix(dead, live, green_at(p) * (1.0 - dryness * .55));
}
// where the meadow is in flower once it is green, 0 to 1, and in which colour: whole drifts of one kind, with a few of the others between
float bloom_at(vec2 p) { return smoothstep(.45, .60, fbm2(p * .019 + 31.0)) * smoothstep(.45, .95, green_at(p)); }
vec3 bloom_c(vec2 p, float one) {
	float k = fract(noise2(p * .0085 + 77.0) * 2.6 + (one - .5) * .34);
	return k < .30 ? vec3(.74, .72, .64) : k < .55 ? vec3(.66, .36, .012) : k < .80 ? vec3(.20, .105, .52) : vec3(.50, .07, .30);
}
// the keepers' village (life.gd, VILLAGE): ways trodden from the well to every door, and out where the fence is open
float lane(vec2 q, vec2 a, vec2 b, float w) { vec2 e = b - a; float t = clamp(dot(q - a, e) / dot(e, e), 0.0, 1.0); return (1.0 - smoothstep(w * .55, w * 1.7, distance(q, a + e * t))) * (1.0 - smoothstep(.55, 1.0, t) * step(30.0, length(b))); }
float trodden(vec2 p) {
	vec2 q = p - vec2(-240.0, 888.0); if (dot(q, q) > 2704.0) return 0.0;
	q += (vec2(noise2(q * .17 + 3.0), noise2(q * .17 + 31.0)) - .5) * 2.6 * smoothstep(2.0, 7.0, length(q)); float r = 1.0 - smoothstep(2.4, 4.4, length(q));
	r = max(r, lane(q, vec2(-1.4, -0.5), vec2(-10.5, -3.6), 1.05));
	r = max(r, lane(q, vec2(0.2, -1.5), vec2(1.5, -11.8), 1.05));
	r = max(r, lane(q, vec2(1.5, -0.3), vec2(10.4, -2.1), 1.05));
	r = max(r, lane(q, vec2(0.8, 1.3), vec2(6.3, 10.4), 1.05));
	r = max(r, lane(q, vec2(-1.0, 1.1), vec2(-8.2, 9.3), 1.05));
	r = max(r, lane(q, vec2(2.0, 0.2), vec2(49.8, 4.4), 0.85));
	r = max(r, lane(q, vec2(-0.4, 2.0), vec2(-8.8, 45.2), 0.85));
	r = max(r, lane(q, vec2(-1.9, -0.6), vec2(-45.9, -14.0), 0.85));
	r = max(r, lane(q, vec2(0.7, -1.9), vec2(15.8, -41.1), 0.85));
	return r;
}
// how bare the ground is where giants and wheels go (r from the control map): grass holds on in islands, more of it once the land is green
float worn(vec2 p, float r) {
	r = max(r, trodden(p) * .86);
	if (r < .04) return r;
	float i = fbm2(p * .061 + 11.0) * .72 + noise2(p * .31 + 4.0) * .28;
	return r * (1.0 - smoothstep(.53, .69, i + (noise2(p * 1.3) - .5) * .12 + (noise2(p * 3.7 + 9.0) - .5) * .09 + (1.0 - r) * .12 + green_at(p) * .05) * .97);
}
// how far the ground's own cover climbs the foot of what stands on it, 0 to 1: x in turf, y in snow. None on a cliff, none far away
vec2 footing(sampler2D hm, vec3 p, float high) {
	float near = smoothstep(90.0, 55.0, distance(p, g_cam)); if (near <= 0.0) return vec2(0.0);
	float h = textureLod(hm, map_uv(p.xz), 0.0).r, gh = p.y - h; if (gh > high * 1.5) return vec2(0.0);
	vec2 s = vec2(textureLod(hm, map_uv(p.xz + vec2(1.5, 0.0)), 0.0).r, textureLod(hm, map_uv(p.xz + vec2(0.0, 1.5)), 0.0).r) - h;
	float rag = noise2(p.xz * 1.1 + p.y * .5) * .6 + noise2(p.xz * 5.0 + p.y * 3.0) * .4;
	return vec2(smoothstep(mix(.06, high, rag), 0.0, gh), smoothstep(mix(.1, high * 1.5, rag), 0.0, gh)) * near * smoothstep(.8, .5, length(s) / 1.5);
}
float snow_line(vec3 p, float up) {
	float line = mix(285.0, 175.0, g_snow); if (p.y + 39.0 <= line) return 0.0;      // the valley floor: nothing to work out
	float n = fbm2(p.xz * .03) * 60.0 + noise2(p.xz * .4) * 9.0;
	return smoothstep(line, line + 26.0, p.y + n - 30.0) * smoothstep(mix(.5, .36, smoothstep(300.0, 430.0, p.y)), mix(.84, .64, smoothstep(300.0, 430.0, p.y)), up + (noise2(p.xz * .06) - .5) * .16);
}
vec3 wind_at(vec2 p, float t) {
	vec2 d = vec2(.86, .5);
	float a = noise2(p * .018 - d * t * .55), b = noise2(p * .11 - d * t * 1.7);
	float s = g_wind * (.25 + a * 1.3) + g_wind * (b - .5) * .7;
	vec2 o = vec2(d * s); float k = wave_at(p); if (k > 0.0) o += normalize(p - g_wave.xy + 1e-4) * k * 1.9;
	return vec3(o.x, 0.0, o.y);
}
// past the reach of the shadow maps the light on a far thing is worked out from the shape of the land: a mountain throws its shadow, clouds drift over
vec3 far_light(sampler2D hm, vec2 p, float y, int steps, float t) {
	vec2 cp = p * .00125 - vec2(.86, .5) * t * .0045; float cloud = mix(.58, 1.12, smoothstep(.34, .66, noise2(cp) * .7 + noise2(cp * 2.7 + 4.0) * .3));
	vec2 l = normalize(g_sun.xz + 1e-5); float rise = g_sun.y / max(length(g_sun.xz), .05), dark = 0.0, st = 26.0;
	for (int i = 0; i < steps; i++) { dark = max(dark, smoothstep(0.0, 16.0 + st * .06, textureLod(hm, map_mir(p + l * st), 0.0).r - y - rise * st)); st *= 1.75; }
	return cloud * mix(vec3(1.0), vec3(.40, .46, .60), dark);
}
// the air between the eye and a far thing: thick in the valley, thin over the peaks, blue at first, the colour of the horizon in the end, bright towards the sun
vec4 air(vec3 p) {
	vec3 v = p - g_cam; float d = length(v), dy = v.y; const float H = 135.0;
	float a = exp(-max(g_cam.y - 40.0, 0.0) / H), x = dy / H; float k = abs(x) > .01 ? (1.0 - exp(-clamp(x, -4.0, 40.0))) / x : 1.0 - x * .5;
	float t = g_air_k * max(d - 40.0, 0.0) * (.20 + .50 * a * min(k, 2.2)); float f = 1.0 - exp(-t);
	float mu = max(dot(v / max(d, .01), g_sun), 0.0); vec3 c = mix(g_air_blue, g_air_low, smoothstep(.45, 1.0, f));
	c += g_air_sun * (pow(mu, 7.0) * .035 + pow(mu, 40.0) * .10) * f; return vec4(c, f);
}
