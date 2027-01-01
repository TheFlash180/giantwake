shader_type spatial;
// Our own outcrops and stones: the valley's cliff rock laid on from three sides, so it carries on from the cliffs in the ground.
#include "res://shaders/common.gdshaderinc"
uniform sampler2DArray tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tex_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform float moss = .7;
uniform float grain = 6.0;      // metres to one picture
varying vec3 wp; varying vec3 wn;
uniform float reach = 1e6;      // seen to here; smaller and smaller towards it, so none appears out of nothing
void vertex() { VERTEX *= smoothstep(reach, reach * .76, distance(MODEL_MATRIX[3].xyz, g_cam)); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); }
void fragment() {
	vec3 N = normalize(wn), b = pow(abs(N), vec3(5.0)); b /= b.x + b.y + b.z; vec3 p = wp / grain; vec3 ddx = dFdx(p), ddy = dFdy(p);
	vec4 a = vec4(0.0), q = vec4(0.0); vec3 n = vec3(0.0);
	if (b.x > .02) { vec4 t = textureGrad(tex_n, vec3(p.zy, 3.0), ddx.zy, ddy.zy); a += textureGrad(tex_a, vec3(p.zy, 3.0), ddx.zy, ddy.zy) * b.x; q += t * b.x; vec2 m = t.xy * 2.0 - 1.0; n += vec3(0.0, -m.y, m.x) * b.x; }
	if (b.y > .02) { vec4 t = textureGrad(tex_n, vec3(p.xz, 3.0), ddx.xz, ddy.xz); a += textureGrad(tex_a, vec3(p.xz, 3.0), ddx.xz, ddy.xz) * b.y; q += t * b.y; vec2 m = t.xy * 2.0 - 1.0; n += vec3(m.x, 0.0, -m.y) * b.y; }
	if (b.z > .02) { vec4 t = textureGrad(tex_n, vec3(p.xy, 3.0), ddx.xy, ddy.xy); a += textureGrad(tex_a, vec3(p.xy, 3.0), ddx.xy, ddy.xy) * b.z; q += t * b.z; vec2 m = t.xy * 2.0 - 1.0; n += vec3(m.x, -m.y, 0.0) * b.z; }
	float deep = COLOR.r, broad = noise2(wp.xz * .31 + wp.y * .4), beds = noise2(vec2(wp.y * .9 + broad * 1.6, 3.0));
	vec3 c = mix(vec3(dot(a.rgb, vec3(.33))), a.rgb, .42) * vec3(.88, .9, .92) * mix(.74, 1.18, beds) * mix(.45, 1.08, smoothstep(.1, .85, deep));
	float m = smoothstep(.5, .86, N.y + (fbm2(wp.xz * 1.3) - .5) * .8 + (a.a - .5) * .25) * moss * smoothstep(.2, .6, deep);
	vec2 ft = footing(height_map, wp, .7); m = max(m, smoothstep(.1, .7, ft.x));
	c = mix(c, turf(wp.xz, .25) * (.62 + noise2(wp.xz * 12.0) * .55), m);
	c = mix(c, c * vec3(.86, .98, .72), smoothstep(.5, .8, broad) * .5 * (1.0 - m));      // lichen
	float s = max(snow_line(wp, N.y), ft.y > .0 ? snow_line(wp, .95) * smoothstep(.1, .6, ft.y) : 0.0); c = mix(c, vec3(.74, .78, .84), s);
	ALBEDO = c * mix(1.0, .62, g_wet); ROUGHNESS = mix(mix(max(q.z, .62), .95, m), .4, g_wet * .7 * (1.0 - s)); SPECULAR = .3;
	AO = q.w * mix(.35, 1.0, deep); AO_LIGHT_AFFECT = .3;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(N + n * (1.0 - m * .7) * (1.0 - s) + vec3(0.0, max(ft.x, ft.y * s) * 1.2, 0.0)), 0.0)).xyz);
	{ vec4 q9 = air(wp); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; EMISSION = q9.rgb * q9.a; }
}
