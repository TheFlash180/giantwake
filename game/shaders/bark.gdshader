shader_type spatial;
render_mode world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
uniform float height = 18.0;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float k = clamp((VERTEX.y - o.y) / height, 0.0, 1.2);
	VERTEX += wind_at(o.xz, TIME) * k * k * 1.1;
}
void fragment() {
	float n = noise2(UV * vec2(26.0, 9.0)) * .6 + noise2(UV * vec2(60.0, 40.0)) * .4;
	ALBEDO = mix(vec3(.022, .017, .013), vec3(.095, .072, .055), n) * mix(1.0, .6, g_wet);
	ROUGHNESS = .9; NORMAL = normalize(NORMAL + (n - .5) * .5);
}
