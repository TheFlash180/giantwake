shader_type canvas_item;
// The painted valley. Where a giant sleeps the colour is out of it, as in an old brown drawing; it comes back with each one that wakes.
uniform vec4 homes[5];            // where each giant lives: x, y (0..1 on the picture), how far it reaches, how awake 0..1
uniform float zoom = 1.0;
float n2(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); vec4 h = fract(sin(vec4(dot(i, vec2(127.1, 311.7)), dot(i + vec2(1, 0), vec2(127.1, 311.7)), dot(i + vec2(0, 1), vec2(127.1, 311.7)), dot(i + 1.0, vec2(127.1, 311.7)))) * 43758.5453); return mix(mix(h.x, h.y, f.x), mix(h.z, h.w, f.x), f.y); }
void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	float k = 0.0, w = 0.0; float wob = (n2(UV * 26.0) - .5) * .05 + (n2(UV * 90.0) - .5) * .015;
	for (int i = 0; i < 5; i++) { float d = distance(UV, homes[i].xy) + wob; float g = pow(max(1.0 - d / (homes[i].z * 2.4), 0.0), 3.0) + 1e-5; k += g * homes[i].w; w += g; }
	k = smoothstep(.40, .60, k / w);
	float l = dot(c, vec3(.30, .56, .14)); vec3 old = mix(vec3(.10, .085, .07), vec3(.86, .78, .63), clamp(l * 1.02, 0.0, 1.0));
	c = mix(mix(old, c, .10), c, k);
	vec2 e = min(UV, 1.0 - UV); float edge = smoothstep(.0, .10, min(e.x, e.y) + wob * .8);      // the paper ends in shadow, not in a line
	COLOR = vec4(mix(vec3(.030, .036, .042), c * .93, edge), 1.0);
}
