shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float amount = 0.0;
void fragment() {
	vec2 d = SCREEN_UV - vec2(0.5, 0.52);
	float k = amount * smoothstep(0.12, 0.7, length(d));
	vec3 c = vec3(0.0);
	for (int i = 0; i < 10; i++) {
		c += texture(screen, SCREEN_UV - d * k * float(i) / 10.0).rgb;
	}
	COLOR = vec4(c / 10.0, 1.0);
}
