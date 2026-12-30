shader_type sky;
// Ночь над городом: зарево у горизонта, облака подсвечены снизу, звёзды и луна.
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
void sky() {
	float y = max(EYEDIR.y, 0.0);
	vec3 c = mix(vec3(0.2, 0.085, 0.2), vec3(0.03, 0.04, 0.12), smoothstep(0.0, 0.3, y));
	c = mix(c, vec3(0.006, 0.01, 0.035), smoothstep(0.2, 0.9, y));
	if (y > 0.015) {
		vec2 uv = EYEDIR.xz / (y + 0.12);
		float a = texture(clouds, uv * vec2(0.11, 0.06)).r * 0.65 + texture(clouds, uv * vec2(0.31, 0.17) + 0.3).r * 0.35;
		a = smoothstep(0.48, 0.8, a) * smoothstep(0.015, 0.2, y);
		if (!AT_CUBEMAP_PASS) {
			vec2 g = uv * 60.0;
			vec2 id = floor(g);
			float h = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
			float d = length(fract(g) - 0.5);
			c += vec3(0.8, 0.85, 1.0) * step(0.985, h) * smoothstep(0.16, 0.0, d) * (1.0 - a) * smoothstep(0.1, 0.4, y);
		}
		c = mix(c, vec3(0.13, 0.07, 0.15) * (1.3 - y), a * 0.75);
	}
	float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	c += vec3(0.12, 0.16, 0.28) * pow(s, 40.0);
	if (!AT_CUBEMAP_PASS) { c += vec3(1.6, 1.7, 1.9) * smoothstep(0.9994, 0.9996, s); }
	COLOR = c;
}
