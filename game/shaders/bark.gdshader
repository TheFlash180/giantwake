shader_type spatial;
render_mode world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
uniform float height = 18.0;
uniform sampler2D bark_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 band = vec4(-2.0, -1.0, 1e7, 2e7);
varying flat vec2 there;
varying float gr;
varying vec3 wp;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float k = clamp((VERTEX.y - o.y) / height, 0.0, 1.2);
	VERTEX += wind_at(o.xz, TIME) * k * k * 1.1; gr = green_at(o.xz); wp = VERTEX;
	there = handover(o + vec3(0.0, height * .5, 0.0), band); if (there.x <= 0.0 || there.y >= 1.0) VERTEX = o;
}
void fragment() {
	if (IN_SHADOW_PASS ? there.x < .5 || there.y >= .5 : gone(there, FRAGCOORD.xy)) discard;
	if (!IN_SHADOW_PASS && veil(wp, FRAGCOORD.xy) < .5) discard;
	vec2 u = vec2(UV.x, -UV.y / 2.3);      // once round the tree; UV.y is in metres
	vec3 c = texture(bark_a, u).rgb; vec3 n = texture(bark_n, u).xyz * 2.0 - 1.0;
	float moss = smoothstep(.45, .95, noise2(UV * vec2(5.0, 1.1)) + (1.4 - UV.y) * .25) * mix(.3, 1.0, gr);
	ALBEDO = mix(c * .62, c.g * vec3(.55, .78, .22), moss * .7) * mix(1.0, .6, g_wet);
	ROUGHNESS = .92; SPECULAR = .25;
	NORMAL = normalize(NORMAL * max(n.z, .2) + (TANGENT * n.x + BINORMAL * n.y) * 1.2);
	{ vec4 q9 = air((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; EMISSION = q9.rgb * q9.a; }
}
