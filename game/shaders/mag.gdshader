shader_type spatial;
// The magnet road: worn pale stone with a lit seam that wakes as Burr comes near.
#include "res://shaders/common.gdshaderinc"
uniform vec3 glow : source_color = vec3(1.0, .56, .16);
uniform float awake = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = UV; float x = u.x * 2.0 - 1.0, ax = abs(x);
	float slab = u.y / 1.6; float id = floor(slab), f = fract(slab);
	float joint = smoothstep(.0, .035, f) * smoothstep(1.0, .965, f);
	float g = noise2(vec2(u.x * 9.0, u.y * 2.0)) * .5 + noise2(vec2(u.x * 31.0, u.y * 7.0)) * .5;
	vec3 c = mix(vec3(.30, .285, .255), vec3(.46, .44, .395), g) * (.86 + hash12(vec2(id, 3.0)) * .24) * mix(.45, 1.0, joint);
	c *= mix(1.0, .72, smoothstep(.22, .0, abs(ax - .36)) * .8);         // the track of many wheels
	float near = smoothstep(26.0, 2.0, distance(wp, g_player.xyz));
	// chevrons down the middle and a thin line on each side
	// they all move at one pace: a pace that changed along the road would squeeze them into lines, tighter every minute
	float along = u.y / 3.2 + ax * .34, fw = clamp(fwidth(along), .012, .5); float ch = fract(along - fract(TIME * .35));
	float v = smoothstep(-fw, fw, ch) * smoothstep(.16 + fw, .16 - fw, ch) + smoothstep(1.0 - fw, 1.0 + fw, ch);
	v = mix(v, .16, smoothstep(.22, .5, fw)) * smoothstep(.31, .29 - fwidth(ax), ax);      // too fine to draw: their even glow
	float ln = smoothstep(.035, .012, abs(ax - .80));
	float m = max(v, ln); c = mix(c, vec3(.05, .045, .04), m * .85);
	float e = (ln * .55 + v) * (.10 + near * 1.5 + awake * .5);
	ALBEDO = c * mix(1.0, .6, g_wet); ROUGHNESS = mix(.8, .3, g_wet); METALLIC = .1; SPECULAR = .4;
	EMISSION = glow * e * 2.2; AO = COLOR.r; AO_LIGHT_AFFECT = .4;
	{ vec4 q9 = air(wp); ALBEDO *= 1.0 - q9.a; SPECULAR *= 1.0 - q9.a; EMISSION = EMISSION * (1.0 - q9.a * .7) + q9.rgb * q9.a; }
}
