shader_type spatial;
render_mode cull_disabled, diffuse_burley, world_vertex_coords;
#include "res://shaders/common.gdshaderinc"
uniform sampler2D card_a : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D card_n : filter_linear_mipmap, repeat_disable;
uniform sampler2D height_map : filter_linear, repeat_disable;
uniform sampler2D wood_map : filter_linear, repeat_disable, hint_default_black;      // how high the trees stand over every spot
uniform float wood_from = 1e7;   // where the real shadows end
uniform int far_shade = 5;
uniform float height = 18.0;
uniform float flat_card = 0.0;
uniform float baking = 0.0;
uniform vec4 band = vec4(-2.0, -1.0, 1e7, 2e7);
varying flat vec2 there;
varying float shade;
varying vec3 tint;
varying float up;
varying vec3 wp;
varying float sun;          // and what its neighbours leave of it, past the real shadows
varying flat float frost;   // as the ground it stands on: no white tree in a green meadow
varying flat vec3 lit;      // what the far mountains and clouds leave of the sun
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	there = handover(o + vec3(0.0, height * .5, 0.0), band); if (there.x <= 0.0 || there.y >= 1.0) VERTEX = o; else {      // otherwise another of its shapes stands here, and there is nothing to work out
	float k = clamp((VERTEX.y - o.y) / height, 0.0, 1.2);
	vec3 w = wind_at(o.xz, TIME);
	float ph = hash12(o.xz) * 6.28;
	VERTEX += w * k * k * 1.1 + vec3(sin(TIME * 1.1 + ph), 0.0, cos(TIME * .9 + ph)) * k * k * .10 * g_wind;
	VERTEX.y += sin(TIME * 3.1 + VERTEX.x * 1.7 + VERTEX.z * 1.3) * .05 * g_wind * COLOR.g;
	wp = VERTEX; shade = COLOR.r; up = normalize(NORMAL).y;      // a small tree has short normals: without this no snow lies on it
	if (!IN_SHADOW_PASS) {      // a shadow has no colour
	frost = snow_line(vec3(o.x, o.y + 5.0, o.z), .95) * mix(.45, 1.0, smoothstep(.2, .75, g_snow));
	float r = hash12(o.xz * 1.7), g = green_at(o.xz);
	vec3 dead = mix(vec3(1.18, .96, .74), vec3(.95, .92, .80), r), live = mix(vec3(.62, .82, .50), vec3(.95, 1.0, .62), r);
	// a card has no shade between its branches, and stands in no other tree's: without this a far wood is paler than a near one
	tint = mix(1.0, .66, flat_card * (1.0 - baking)) * mix(dead, live, g) * mix(.75, 1.1, hash12(o.xz * 5.1));
	sun = 1.0; float past = smoothstep(wood_from * .78, wood_from, distance(o, g_cam));
	if (past > 0.0 && baking < .5) {
		vec2 l = normalize(g_sun.xz + 1e-5); float rise = max(g_sun.y / max(length(g_sun.xz), .05), .28), dark = 0.0, st = 4.5;
		for (int i = 0; i < 3; i++) { dark = max(dark, smoothstep(-1.5, 4.0, textureLod(wood_map, (VERTEX.xz + l * st) / 3072.0 + .5, 0.0).r * 26.0 - (VERTEX.y - o.y) - rise * st)); st *= 1.8; }
		sun = 1.0 - dark * past * smoothstep(.02, .16, g_sun.y);
	}
	float away = smoothstep(200.0, 420.0, distance(o, g_cam)); lit = vec3(1.0);
	if (away > 0.0 && baking < .5) lit = mix(lit, far_light(height_map, o.xz, o.y + height * .5, far_shade, TIME), away);
	} }
}
void fragment() {
	if (IN_SHADOW_PASS ? there.x < .5 || there.y >= .5 : gone(there, FRAGCOORD.xy)) discard;
	vec4 a = texture(card_a, UV);
	// from below a bough is dark against the light, and only some of it comes through; close by, the needles stand apart
	float near = 1.0 - flat_card; vec3 face = cross(dFdx(wp), dFdy(wp)); face *= face.y < 0.0 ? -1.0 : 1.0;
	float under = near * smoothstep(.12, -.30, dot(normalize(face + vec3(0.0, 1e-6, 0.0)), normalize(g_cam - wp)));
	a.rgb *= mix(1.0, clamp(dot(a.rgb, vec3(.3, .6, .1)) / 0.123, .35, 1.7), .7 * near);
	ALBEDO = a.rgb * tint * mix(mix(.34, .66, flat_card), 1.0, shade) * mix(1.0, .50, under);
	if (baking > .5) ALBEDO = a.rgb * mix(.35, 1.0, shade);
	// needles are thin: without this they fade away with distance
	float lod = textureQueryLod(card_a, UV).x;
	ALPHA = a.a * (1.0 + max(lod, 0.0) * mix(.45, .28, flat_card)); ALPHA_SCISSOR_THRESHOLD = .4;
	if (!IN_SHADOW_PASS && baking < .5) ALPHA *= veil(wp, FRAGCOORD.xy);
	vec3 n = texture(card_n, UV).xyz * 2.0 - 1.0;
	NORMAL = normalize(normalize(FRONT_FACING ? NORMAL : -NORMAL) + (vec3(n.x, n.y, 0.0)) * .55);
	float sn = frost * smoothstep(-.1, .5, up) * smoothstep(.3, .6, fbm2(UV * 23.0) + .25 * shade);
	ALBEDO = mix(ALBEDO, vec3(.60, .66, .74), sn * .8);
	// the grazing shine of a low sun turned whole woods to cream, and young trees without a shadow to ghosts: the edge shine goes with SPECULAR, so keep it tiny
	ALBEDO *= lit * mix(vec3(.46, .52, .62), vec3(1.0), sun); ROUGHNESS = .82; SPECULAR = .04 * smoothstep(120.0, 25.0, distance(wp, g_cam));
	AO = mix(mix(.42, .68, flat_card), 1.0, shade) * mix(1.0, .75, under); AO_LIGHT_AFFECT = .3;
	BACKLIGHT = ALBEDO * mix(.55, .40, near) * shade * smoothstep(420.0, 90.0, distance(wp, g_cam));      // far woods stand dark against the light
	{ vec4 q9 = baking > .5 ? vec4(0.0) : air(wp); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; BACKLIGHT *= 1.0 - q9.a; if (baking < .5) EMISSION = q9.rgb * q9.a + wave_light(wp.xz) * .5 * shade * (1.0 - q9.a); }
}
