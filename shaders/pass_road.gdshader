shader_type spatial;
render_mode cull_disabled;
// Зимняя дорога: укатанный снег, накатанные колеи до асфальта, языки льда.
// UV в метрах: x поперёк (-10..10), y вдоль трассы. COLOR.r сила поворота.
uniform sampler2D grain : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stones : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
// Все края размываем ровно на пиксель, иначе вдали они идут лесенкой.
float line(float d, float half_w) {
	float aa = fwidth(d) + 0.001;
	return 1.0 - smoothstep(half_w - aa, half_w + aa, abs(d));
}
float dashes(float x, float on) {
	float aa = clamp(fwidth(x), 0.0001, 0.5);
	float p = abs(fract(x - on * 0.5 + 0.5) - 0.5);
	return mix(1.0 - smoothstep(on * 0.5 - aa, on * 0.5 + aa, p), on, smoothstep(0.25, 0.5, aa));
}
float checker(vec2 p) {
	vec2 w = max(fwidth(p), 0.001);
	vec2 i = 2.0 * (abs(fract((p - 0.5 * w) * 0.5) - 0.5) - abs(fract((p + 0.5 * w) * 0.5) - 0.5)) / w;
	return 0.5 - 0.5 * i.x * i.y;
}
void fragment() {
	float big = texture(grain, UV * vec2(0.03, 0.009)).r;
	float mid = texture(grain, UV * vec2(0.13, 0.05)).r;
	float fine = texture(grain, UV * vec2(0.9, 0.35)).r;
	float stone = smoothstep(0.75, 0.15, texture(stones, UV * 0.85).r);
	// Асфальт под снегом и краска на нём.
	vec3 road = mix(vec3(0.045, 0.047, 0.052), vec3(0.11, 0.112, 0.118), stone) * (0.75 + 0.5 * big);
	road = mix(road, vec3(0.75, 0.62, 0.2), line(abs(UV.x) - 3.3, 0.09) * dashes(UV.y / 12.0, 0.45) * 0.8);
	// Укатанный снег: сероватый, с рубчиком от шин.
	vec3 snow = mix(vec3(0.5, 0.56, 0.65), vec3(0.72, 0.77, 0.84), 0.5 * mid + 0.5 * fine);
	float tread = texture(grain, vec2(UV.x * 1.7, UV.y * 0.02)).r;
	snow *= 0.82 + 0.32 * tread;
	// Колеи: две на полосу, в поворотах шире. Там снег стёрт.
	float lane = abs(abs(mod(UV.x + 3.3 + 0.8 * (big - 0.5), 6.6) - 3.3) - 0.95);
	float rut = smoothstep(0.75 + 0.5 * COLOR.r, 0.1, lane + (mid - 0.5) * 0.9 + (fine - 0.5) * 0.3);
	float bare = smoothstep(0.35, 0.75, rut * (0.45 + 1.1 * smoothstep(0.35, 0.6, big)) + 0.15 * (stone - 0.5));
	// Лёд лежит языками вдоль дороги, синий и гладкий.
	float ice = smoothstep(0.53, 0.6, texture(grain, UV * vec2(0.055, 0.013) + 0.37).r + 0.06 * (fine - 0.5)) * (1.0 - 0.6 * bare);
	float vein = abs(texture(grain, UV * vec2(0.11, 0.07) + 0.2).r - 0.5);
	vec3 glaze = mix(vec3(0.13, 0.21, 0.29), vec3(0.3, 0.41, 0.5), mid);
	glaze = mix(glaze, vec3(0.7, 0.78, 0.85), (1.0 - smoothstep(0.002, 0.008 + fwidth(vein), vein)) * 0.22);
	vec3 c = mix(snow, road, bare * 0.85);
	c = mix(c, glaze, ice * 0.85);
	float rough = mix(mix(0.85, 0.6, bare), 0.13 + 0.15 * fine, ice);
	// К обочинам рыхлый снег, поверху тянет позёмка.
	float side = smoothstep(7.6, 9.6, abs(UV.x) + (mid - 0.5) * 2.6);
	float drift = texture(grain, vec2(UV.x * 0.045 - TIME * 0.22, UV.y * 0.016 + UV.x * 0.01 + TIME * 0.05)).r * texture(grain, vec2(UV.x * 0.12 - TIME * 0.4, UV.y * 0.05)).r;
	drift = smoothstep(0.26, 0.46, drift) * 0.55;
	float loose = max(side, drift);
	c = mix(c, vec3(0.74, 0.79, 0.87) * (0.88 + 0.2 * fine), loose);
	rough = mix(rough, 0.9, loose);
	float start = 1.0 - smoothstep(3.0 - fwidth(UV.y), 3.0, UV.y);
	c = mix(c, vec3(checker(UV) * 0.74 + 0.03), start * (1.0 - 0.6 * loose));
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.5;
	vec2 n = (texture(bumps, UV * 0.5).xy - 0.5) * (1.0 - 0.9 * ice) * (1.0 - 0.5 * loose);
	NORMAL_MAP = vec3(n + 0.5, 1.0);
	NORMAL_MAP_DEPTH = -0.35;
}
