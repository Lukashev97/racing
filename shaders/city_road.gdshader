shader_type spatial;
render_mode cull_disabled;
// Мокрая улица ночного города. UV в метрах: x поперёк (-10..10), y вдоль трассы. COLOR.r сила поворота.
uniform sampler2D grain : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stones : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
// Все края размываем ровно на пиксель, иначе вдали они идут лесенкой.
float line(float d, float half_w) {
	float aa = fwidth(d) + 0.001;
	return 1.0 - smoothstep(half_w - aa, half_w + aa, abs(d));
}
// Доля периода 0..on закрашена.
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
	float big = texture(grain, UV * vec2(0.03, 0.011)).r;
	float mid = texture(grain, UV * vec2(0.13, 0.09)).r;
	// Щебень в битуме: два слоя под разными углами, чтобы не было видно повторов.
	vec2 turned = mat2(vec2(0.82, 0.57), vec2(-0.57, 0.82)) * UV;
	float a = texture(stones, UV * 0.85).r;
	float b = texture(stones, turned * 0.37).r;
	// В середине зерна расстояние ноль, поэтому камни светлые, а битум между ними тёмный.
	float stone = smoothstep(0.75, 0.15, a) * 0.6 + smoothstep(0.75, 0.2, b) * 0.4;
	vec3 c = mix(vec3(0.05, 0.048, 0.048), vec3(0.125, 0.119, 0.113), stone);
	c *= 0.72 + 0.56 * big;
	float rough = 0.86 - 0.2 * big - 0.1 * stone;
	// Заплаты: прямоугольники свежего асфальта, темнее и глаже.
	vec2 cell = vec2((UV.x + 10.0) / 6.6, UV.y / 23.0);
	vec2 id = floor(cell);
	float pick = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 q = (fract(cell) - 0.5) * vec2(6.6, 23.0);
	float edge = max(abs(q.x) - 2.4, abs(q.y) - 2.0 - 6.0 * fract(pick * 7.0));
	float has = step(0.8, pick);
	float patch_ = has * (1.0 - smoothstep(-0.02, 0.02 + fwidth(edge), edge));
	c *= 1.0 - 0.38 * patch_;
	c *= 1.0 - 0.6 * has * line(edge, 0.035);
	// Следы шин: вдоль полос, в поворотах гуще.
	float lane = abs(abs(mod(UV.x + 3.3, 6.6) - 3.3) - 0.85);
	float rubber = smoothstep(0.55, 0.0, lane + (mid - 0.5) * 0.35) * (0.4 + 0.5 * COLOR.r) * smoothstep(0.25, 0.65, texture(grain, vec2(UV.x * 0.05, UV.y * 0.006)).r);
	c *= 1.0 - 0.6 * rubber;
	rough -= 0.22 * rubber;
	// Трещины: тонкие, с тёмной серединой.
	float vein = abs(texture(grain, UV * vec2(0.045, 0.03) + 0.4).r - 0.5);
	float crack = (1.0 - smoothstep(0.003, 0.008 + fwidth(vein), vein)) * smoothstep(0.5, 0.62, big) * (1.0 - patch_);
	c *= 1.0 - 0.7 * crack;
	// Краска стёрта там, где торчат камни.
	float worn = smoothstep(0.1, 0.45, mid + 0.25 * stone) * (0.8 + 0.2 * stone);
	float dash = dashes(UV.y / 12.0, 0.45);
	c = mix(c, vec3(0.78, 0.76, 0.7), line(abs(UV.x) - 3.3, 0.09) * dash * worn);
	c = mix(c, vec3(0.8, 0.8, 0.78), line(abs(UV.x) - 9.2, 0.11) * worn);
	// Мокро: асфальт темнее и блестит, в низинах стоят лужи.
	float pool = smoothstep(0.52, 0.66, texture(grain, UV * vec2(0.035, 0.016) + 0.17).r + 0.12 * smoothstep(6.0, 9.5, abs(UV.x)) - 0.08 * stone);
	c *= mix(1.0, 0.55, pool);
	rough = mix(clamp(rough - 0.38, 0.25, 0.6), 0.04, pool);
	float start = 1.0 - smoothstep(3.0 - fwidth(UV.y), 3.0, UV.y);
	c = mix(c, vec3(checker(UV) * 0.76 + 0.03) * (0.6 + 0.4 * worn), start);
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.6;
	vec2 n = (texture(bumps, UV * 0.85).xy - 0.5) * (1.0 - 0.95 * pool);
	NORMAL_MAP = vec3(n + 0.5, 1.0);
	NORMAL_MAP_DEPTH = -0.3;
}
