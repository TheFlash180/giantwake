class_name Lens
extends CanvasLayer
## Rain on the glass of the camera: drops that land, bend the picture behind them and run down.

const CODE := "shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, repeat_disable, filter_linear;
uniform float wet = 0.0;
uniform float t = 0.0;
vec3 h(vec2 p) { vec3 a = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973)); a += dot(a, a.yxz + 33.33); return fract((a.xxy + a.yzz) * a.zyx); }
vec3 drops(vec2 uv, float n, float seed) {
	vec2 g = uv * n; g.y += h(vec2(floor(g.x), seed)).x * 7.0; vec2 id = floor(g); vec3 r = h(id + seed); float life = fract(t * (.10 + .12 * r.z) + r.x); float on = step(r.y, wet * .55);
	vec2 at = vec2(.25 + .5 * r.z, .22 + .5 * r.x + (r.y < .16 ? life * life * .30 : 0.0)); vec2 d = fract(g) - at; d.y *= .82; float s = (.05 + .21 * r.x * r.x) * smoothstep(0.0, .05, life) * (1.0 - smoothstep(.75, 1.0, life));
	float k = on * smoothstep(s, s * .55, length(d)); return vec3(d / max(s, .001) * k, k);
}
void fragment() {
	vec2 uv = UV * vec2(SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x, 1.0); vec3 a = drops(uv, 3.4, 1.0); vec3 b = drops(uv + .37, 8.0, 7.0); vec3 c = drops(uv + .71, 19.0, 3.0);
	vec2 o = a.xy + b.xy * .7 + c.xy * .4; float k = clamp(a.z + b.z + c.z, 0.0, 1.0);
	vec3 p = texture(screen, clamp(SCREEN_UV - o * vec2(.055, .085), 0.0, 1.0)).rgb; COLOR = vec4(p * (1.0 - .22 * k * dot(o, o) + .28 * k * smoothstep(-.25, -.7, o.y)), k);
}"
var m := ShaderMaterial.new()
var clock := 0.0

func _init() -> void:
	layer = 0; name = "Lens"; m.shader = Shader.new(); m.shader.code = CODE; var r := ColorRect.new(); r.set_anchors_preset(Control.PRESET_FULL_RECT); r.mouse_filter = Control.MOUSE_FILTER_IGNORE; r.material = m; add_child(r)
func rain(k: float, dt: float) -> void: clock += dt; m.set_shader_parameter("wet", k); m.set_shader_parameter("t", clock)
