shader_type spatial;
render_mode world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
uniform float height = 18.0;
uniform sampler2D bark_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D bark_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2DArray ground_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 band = vec4(-2.0, -1.0, 1e7, 2e7);
varying flat vec2 there;
varying float gr;
varying vec3 wp;
varying flat vec3 root;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; root = o;
	there = handover(o + vec3(0.0, height * .5, 0.0), band); if (there.x <= 0.0 || there.y >= 1.0) VERTEX = o; else {
	float k = clamp((VERTEX.y - o.y) / height, 0.0, 1.2);
	VERTEX += wind_at(o.xz, TIME) * k * k * 1.1; wp = VERTEX; if (!IN_SHADOW_PASS) gr = green_at(o.xz); }
}
void fragment() {
	if (IN_SHADOW_PASS ? there.x < .5 || there.y >= .5 : gone(there, FRAGCOORD.xy)) discard;
	if (!IN_SHADOW_PASS && veil(wp, FRAGCOORD.xy) < .5) discard;
	vec2 u = vec2(UV.x, -UV.y / 2.3);      // once round the tree; UV.y is in metres
	vec3 c = texture(bark_a, u).rgb; vec3 n = texture(bark_n, u).xyz * 2.0 - 1.0;
	float moss = smoothstep(.45, .95, noise2(UV * vec2(5.0, 1.1)) + (1.4 - UV.y) * .25) * mix(.3, 1.0, gr);
	ALBEDO = mix(c * .62, c.g * vec3(.55, .78, .22), moss * .7) * mix(1.0, .6, g_wet);
	ROUGHNESS = .92; SPECULAR = .05;
	vec3 round_ = NORMAL; NORMAL = normalize(NORMAL * max(n.z, .2) + (TANGENT * n.x + BINORMAL * n.y) * 1.2);
	float ds = distance(wp, g_cam), near = smoothstep(90.0, 55.0, ds);
	vec3 wn = mat3(INV_VIEW_MATRIX) * NORMAL; float snows = snow_line(wp, .95);
	if (UV.y < 3.0 && near > 0.0) {      // the earth and its moss, or the snow, climb a little way up the foot: no ruled line where tree and ground meet
		float gh = wp.y - textureLod(height_map, map_uv(wp.xz), 0.0).r, rag = noise2(normalize(wp.xz - root.xz + 1e-4) * 3.0 + vec2(root.x, wp.y * 1.3)) * .6 + noise2(wp.xz * 5.0 + wp.y * 4.0) * .4;
		float foot = smoothstep(mix(.10, .62, rag) + snows * mix(-.05, .5, smoothstep(.3, .75, noise2(normalize(wp.xz - root.xz + 1e-4) * 1.5 + root.xz * .7))) + .02, 0.0, gh) * near, on = smoothstep(.15, mix(.7, .4, snows), foot);
		vec3 g = texture(ground_a, vec3((wp.xz + wn.xz * gh) / 4.0, 2.0)).rgb * mix(vec3(1.0, .86, .62), vec3(.75, 1.0, .6), gr) * 1.1 * mix(1.0, .62, g_wet);
		vec2 su = (wp.xz + wn.xz * gh) / 7.0; g = mix(g, vec3(.74, .78, .84) * (.72 + texture(ground_a, vec3(su, 5.0)).a * .16), snows); ALBEDO = mix(ALBEDO, g, on);
		vec3 level = (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz; NORMAL = normalize(mix(mix(NORMAL, normalize(round_ + level * .6), on * snows), level, mix(foot * .75, smoothstep(.45, .0, gh / (.5 + rag * .3)), snows)));      // snow is smooth, and level where it meets the ground
		ALBEDO *= mix(1.0, .72, smoothstep(.9, .0, gh) * (1.0 - foot) * near * (1.0 - snows * .6));      // little light comes between the roots
	}
	if (snows > .01) {      // and the wind drives it against one side
		float drift = smoothstep(.35, .95, dot(wn, normalize(vec3(.8, .1, .5))) + (noise2(UV * vec2(14.0, 1.6)) - .5) * .9 + (n.z - .9) * .8);
		ALBEDO = mix(ALBEDO, vec3(.64, .68, .74), drift * snows * .85);
	}
	{ vec4 q9 = air((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; EMISSION = q9.rgb * q9.a; }
}
