shader_type spatial;
render_mode cull_disabled, diffuse_burley, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D tex_n : filter_linear_mipmap, repeat_disable;
uniform float reach = 50.0;      // smaller and smaller towards here, so none appears out of nothing
varying float high;
varying vec3 tint;
varying vec3 wp;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz; float r = hash12(o.xz * 2.3), d = distance(o, g_cam);
	float size = smoothstep(reach, reach * .62, d * mix(.9, 1.15, r)); vec3 v = (VERTEX - o) * size;
	float h = max(v.y, 0.0); high = clamp(h * 1.5, 0.0, 1.0);
	vec3 wi = wind_at(o.xz, TIME); v += wi * h * h * .9; v.y += sin(TIME * 2.3 + r * 40.0 + VERTEX.x * 3.0) * .03 * g_wind * high;
	vec3 pd = o - g_player.xyz; float pl = length(pd);      // parts before whoever goes through
	v += vec3(pd.x, -.35, pd.z) / max(pl, .1) * smoothstep(g_player.w * 1.9, .2, pl) * high * .5;
	VERTEX = o + v; wp = VERTEX;
	tint = mix(mix(vec3(2.1, 1.0, .75), vec3(1.25, .92, .75), r), mix(vec3(.82, .98, .72), vec3(1.15, 1.18, .80), r), green_at(o.xz)) * mix(.8, 1.15, hash12(o.xz * 5.7));
}
void fragment() {
	vec4 a = texture(tex_a, UV); ALPHA = a.a * (1.0 + max(textureQueryLod(tex_a, UV).x, 0.0) * .3); ALPHA_SCISSOR_THRESHOLD = .45;
	if (veil(wp, FRAGCOORD.xy) < .5) discard;
	ALBEDO = mix(vec3(dot(a.rgb, vec3(.35, .55, .1))), a.rgb, .82) * tint * mix(.45, 1.1, high) * mix(1.0, .8, g_wet);
	{ float up = abs((INV_VIEW_MATRIX * vec4(normalize(NORMAL), 0.0)).y), sn = snow_line(wp, .95); ALBEDO = mix(ALBEDO * mix(vec3(1.0), vec3(.9, .72, .55), sn), vec3(.74, .78, .84), sn * smoothstep(.35, .75, up + (noise2(wp.xz * 9.0) - .5) * .5) * smoothstep(.1, .5, high)); }      // it lies on the leaves, and the rest is brown with frost
	vec3 n = texture(tex_n, UV).xyz * 2.0 - 1.0; vec3 s = FRONT_FACING ? NORMAL : -NORMAL;
	NORMAL = normalize(s * max(n.z, .3) + (TANGENT * n.x + BINORMAL * n.y) * .8);
	ROUGHNESS = mix(.75, .45, g_wet); SPECULAR = .22; AO = mix(.45, 1.0, high); AO_LIGHT_AFFECT = .4;
	BACKLIGHT = ALBEDO * .9;
	{ vec4 q = air(wp); ALBEDO *= 1.0 - q.a; SPECULAR *= 1.0 - q.a; BACKLIGHT *= 1.0 - q.a; EMISSION = q.rgb * q.a + wave_light(wp.xz) * high * .8 * (1.0 - q.a); }
}
