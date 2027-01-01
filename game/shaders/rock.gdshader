shader_type spatial;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : filter_linear_mipmap_anisotropic, repeat_enable, hint_normal;
uniform sampler2D tex_r : filter_linear_mipmap, repeat_enable;
uniform sampler2DArray grain : source_color, filter_linear_mipmap_anisotropic, repeat_enable;      // the cliffs' own stone, for close by: the scans are too coarse for a big boulder
uniform vec3 tint = vec3(1.0);
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform float grey = .6;
uniform float moss = .6;
varying vec3 wp; varying vec3 wn;
uniform float reach = 1e6;      // seen to here; smaller and smaller towards it, so none appears out of nothing
void vertex() { VERTEX *= smoothstep(reach, reach * .76, distance(MODEL_MATRIX[3].xyz, g_cam)); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 c = texture(tex_a, UV).rgb;
	c = mix(c, vec3(dot(c, vec3(.33))), grey) * tint;
	vec3 r = texture(tex_r, UV).rgb;
	float m = smoothstep(.45, .85, wn.y + (fbm2(wp.xz * 1.6) - .5) * .9) * moss;
	vec2 ft = footing(height_map, wp, .5); m = max(m, smoothstep(.1, .7, ft.x));
	c = mix(c, turf(wp.xz, .2) * (.7 + noise2(wp.xz * 14.0) * .6), m);
	float nd = smoothstep(45.0, 12.0, distance(wp, g_cam));
	if (nd > .0) {      // only its fine grain: what is broader than a hand would make blotches
		bool gt = abs(wn.y) > .6; bool gs = abs(wn.x) > abs(wn.z); vec3 wx = dFdx(wp) / 1.3; vec3 wy = dFdy(wp) / 1.3; vec3 gu = vec3((gt ? wp.xz : gs ? wp.zy : wp.xy) / 1.3, 3.0);
		vec2 gx = gt ? wx.xz : gs ? wx.zy : wx.xy; vec2 gy = gt ? wy.xz : gs ? wy.zy : wy.xy;
		float fine = dot(textureGrad(grain, gu, gx, gy).rgb, vec3(1.0)) / dot(textureLod(grain, gu, 7.0).rgb, vec3(1.0)); c *= mix(1.0, clamp(pow(fine, 1.6), .3, 1.8), nd * mix(.9, .6, m));
	}
	float s = max(snow_line(wp, wn.y), ft.y > .0 ? snow_line(wp, .95) * smoothstep(.1, .6, ft.y) : 0.0); c = mix(c, vec3(.74, .78, .84), s);
	ALBEDO = c * mix(1.0, .62, g_wet);
	ROUGHNESS = mix(mix(r.g, .92, m), .3, g_wet * .7); SPECULAR = .35;
	AO = r.r; AO_LIGHT_AFFECT = .3;
	NORMAL_MAP = texture(tex_n, UV).rgb; NORMAL_MAP_DEPTH = 1.0 - m * .6;
	{ vec4 q9 = air(wp); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; EMISSION = q9.rgb * q9.a; }
}
