shader_type spatial;
// Burr's visor: dark glass with two lit eyes behind it. All its moods are these few numbers.
uniform vec3 colour : source_color = vec3(.30, .86, 1.0);
uniform float power = 1.0;
uniform vec2 gaze = vec2(0.0);      // where the eyes look, -1 to 1
uniform vec2 open = vec2(1.0);      // each eye: 0 shut, 1 open
uniform float glad = 0.0;           // the lower edge curves up: a smile
uniform float slant = 0.0;          // above 0 determined, below 0 worried
uniform float big = 1.0;
varying vec2 q;
void vertex() { q = VERTEX.xy; }
float eye(vec2 p, float side, float o) {
	float curve = p.x * p.x * 9.0;
	p.y -= -curve * glad * .75 + p.x * side * slant * -.38;
	vec2 h = vec2(.036, max(.043 * o, .0045)) * big; float r = min(.016 * big, min(h.x, h.y));
	float d = length(max(abs(p) - h + r, 0.0)) + min(max(abs(p.x) - h.x, abs(p.y) - h.y) + r, 0.0) - r;
	// glad: a rounded bite out of the lower half
	float bite = length((p + vec2(0.0, .050 * big)) * vec2(.82, 1.0)) - .046 * big * glad; return max(d, -bite * step(.02, glad));
}
void fragment() {
	vec2 c = q - vec2(gaze.x * .042, -.032 + gaze.y * .026); float w = .058 * mix(1.0, .97, abs(gaze.x));
	float a = eye(c + vec2(w, 0.0), -1.0, open.x), b = eye(c - vec2(w, 0.0), 1.0, open.y), d = min(a, b), px = max(fwidth(d), .0004);
	float on = 1.0 - smoothstep(-px, px, d), halo = exp(-max(d, 0.0) * 95.0) * .16 + exp(-max(d, 0.0) * 30.0) * .025;
	float line = mix(1.0, .84 + .16 * sin(q.y * 2100.0), smoothstep(.0016, .0006, fwidth(q.y)));
	float core = smoothstep(.0, -.020, d);
	ALBEDO = vec3(.006, .008, .011); ROUGHNESS = .10; SPECULAR = .6; METALLIC = 0.0;
	EMISSION = (mix(colour * colour, mix(colour, vec3(1.0), .18), core) * on * line * 2.3 + colour * colour * halo) * power;
}
