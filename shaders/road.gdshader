shader_type spatial;
render_mode cull_disabled;
// UV в метрах: x поперёк (-10..10), y вдоль трассы.
float line(float d, float half_w) {
	float aa = fwidth(d) + 0.001;
	return 1.0 - smoothstep(half_w - aa, half_w + aa, abs(d));
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	float grain = hash(floor(UV * vec2(3.0, 0.7)));
	vec3 c = vec3(0.075) + grain * 0.018;
	float dash = step(fract(UV.y / 12.0), 0.45);
	float m = line(abs(UV.x) - 3.3, 0.09) * dash + line(abs(UV.x) - 9.3, 0.12);
	c = mix(c, vec3(0.8), clamp(m, 0.0, 1.0));
	if (UV.y < 3.0) {
		c = vec3(mod(floor(UV.x) + floor(UV.y), 2.0) * 0.85 + 0.03);
	}
	ALBEDO = c;
	ROUGHNESS = 0.75;
}
