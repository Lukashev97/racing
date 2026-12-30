shader_type sky;
// Морозное небо: дымка у горизонта, низкое бледное солнце, цепи дальних вершин.
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
// Гребень по кругу. Число повторов узора целое, поэтому стыка на севере нет.
float ridge(float a, float row) {
	float h = 0.0;
	float w = 0.55;
	for (int k = 0; k < 4; k++) {
		float n = textureLod(clouds, vec2(a * float(1 << k), row + 0.13 * float(k)), 0.0).r;
		h += w * (1.0 - abs(2.0 * n - 1.0) * 1.8);
		w *= 0.42;
	}
	return h;
}
void sky() {
	float y = max(EYEDIR.y, 0.0);
	float s = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	vec3 haze = vec3(0.47, 0.57, 0.72);
	vec3 c = mix(haze, vec3(0.23, 0.36, 0.56), smoothstep(0.0, 0.4, y));
	c = mix(c, vec3(0.09, 0.18, 0.36), smoothstep(0.3, 1.0, y));
	c = mix(c, vec3(1.0, 0.74, 0.55), pow(s, 5.0) * 0.55);
	c += vec3(1.0, 0.72, 0.45) * pow(s, 70.0) * 0.6;
	if (y > 0.015) {
		vec2 uv = EYEDIR.xz / (y + 0.15);
		float a = texture(clouds, uv * vec2(0.06, 0.09) + TIME * 0.0012).r * 0.65 + texture(clouds, uv * vec2(0.2, 0.26) + 0.3).r * 0.35;
		a = smoothstep(0.38, 0.72, a) * smoothstep(0.0, 0.25, y);
		c = mix(c, vec3(0.5, 0.56, 0.66) + vec3(0.6, 0.32, 0.14) * pow(s, 4.0), a * 0.75);
	}
	if (!AT_CUBEMAP_PASS) {
		c += vec3(30.0, 23.0, 16.0) * smoothstep(0.99955, 0.99985, s);
		float a = atan(EYEDIR.x, EYEDIR.z) / TAU;
		for (int k = 0; k < 2; k++) {
			float top = mix(0.3, 0.17, float(k)) * max(ridge(a, 0.21 + 0.4 * float(k)) - 0.25, 0.0) + 0.015;
			float on = smoothstep(top + 0.0015, top - 0.0015, EYEDIR.y);
			float lit = ridge(a + 0.003, 0.21 + 0.4 * float(k)) - ridge(a - 0.003, 0.21 + 0.4 * float(k));
			vec3 rock = mix(vec3(0.25, 0.35, 0.52), vec3(0.8, 0.66, 0.6), smoothstep(-0.2, 0.2, lit));
			c = mix(c, mix(rock, haze, mix(0.45, 0.6, float(k)) + 0.4 * smoothstep(top, 0.0, EYEDIR.y)), on);
		}
	}
	COLOR = c;
}
