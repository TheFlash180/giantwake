shader_type spatial;
uniform vec3 colour : source_color = vec3(1.0, .56, .16);
uniform float power = .15;
uniform float bars = 1e9;          // the lights on Burr's back: so many of them burn, counted from the lowest
varying float bar;
void vertex() { bar = floor((VERTEX.y + .052) / .075); }
void fragment() {
	float r = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(vec3(.03), colour * .2, .5); ROUGHNESS = .12; METALLIC = .0;
	// deeper at the rim, so a strong glow keeps its colour instead of turning white
	EMISSION = mix(colour, colour * colour, .35 + r * .5) * (bar < bars ? power : .015) * (2.6 - r * 1.2);
}
