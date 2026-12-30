shader_type spatial;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap_anisotropic, repeat_enable, hint_normal;
uniform sampler2D tex_r : filter_linear_mipmap, repeat_enable;
uniform vec3 tint = vec3(1.0);
uniform float grey = .6;
uniform float moss = .6;
varying vec3 wp; varying vec3 wn;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 c = texture(tex_a, UV).rgb;
	c = mix(c, vec3(dot(c, vec3(.33))), grey) * tint;
	vec3 r = texture(tex_r, UV).rgb;
	float m = smoothstep(.45, .85, wn.y + (fbm2(wp.xz * 1.6) - .5) * .9) * moss;
	c = mix(c, turf(wp.xz, .2) * (.7 + noise2(wp.xz * 14.0) * .6), m);
	float s = snow_line(wp, wn.y); c = mix(c, vec3(.74, .78, .84), s);
	ALBEDO = c * mix(1.0, .62, g_wet);
	ROUGHNESS = mix(mix(r.g, .92, m), .3, g_wet * .7); SPECULAR = .35;
	AO = r.r; AO_LIGHT_AFFECT = .3;
	NORMAL_MAP = texture(tex_n, UV).rgb; NORMAL_MAP_DEPTH = 1.0 - m * .6;
	{ vec4 q9 = air(wp); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; EMISSION = q9.rgb * q9.a; }
}
