shader_type sky;
// Вечернее небо с перистыми облаками.
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
void sky() {
	float y = max(EYEDIR.y, 0.0);
	float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	vec3 c = mix(vec3(0.95, 0.66, 0.42), vec3(0.3, 0.52, 0.78), smoothstep(0.0, 0.28, y));
	c = mix(c, vec3(0.07, 0.2, 0.5), smoothstep(0.2, 0.95, y));
	c += vec3(1.0, 0.55, 0.22) * (pow(s, 6.0) * 0.35 + pow(s, 60.0) * 0.8);
	if (y > 0.015) {
		vec2 uv = EYEDIR.xz / (y + 0.12);
		float a = texture(clouds, uv * vec2(0.11, 0.045)).r * 0.65 + texture(clouds, uv * vec2(0.31, 0.12) + 0.3).r * 0.35;
		a = smoothstep(0.52, 0.8, a) * smoothstep(0.015, 0.2, y);
		c = mix(c, vec3(1.0, 0.86, 0.72) + vec3(0.5, 0.25, 0.08) * pow(s, 5.0), a * 0.8);
	}
	if (!AT_CUBEMAP_PASS) { c += vec3(40.0, 30.0, 18.0) * smoothstep(0.99965, 0.9998, s); }
	COLOR = c;
}
