shader_type spatial;
render_mode cull_disabled;
// UV в метрах: x поперёк (-10..10), y вдоль трассы. COLOR.r сила поворота.
uniform sampler2D grain : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
float line(float d, float half_w) {
	float aa = fwidth(d) + 0.001;
	return 1.0 - smoothstep(half_w - aa, half_w + aa, abs(d));
}
void fragment() {
	float big = texture(grain, UV * vec2(0.03, 0.011)).r;
	float mid = texture(grain, UV * vec2(0.13, 0.09)).r;
	float fine = texture(grain, UV * 0.9).r;
	vec3 c = vec3(0.085, 0.08, 0.078) * (0.65 + 0.7 * big) * (0.7 + 0.6 * fine);
	float rough = 0.78 - 0.22 * big;
	// Следы шин: вдоль полос, в поворотах гуще.
	float lane = abs(abs(mod(UV.x + 3.3, 6.6) - 3.3) - 0.85);
	float rubber = smoothstep(0.55, 0.0, lane + (mid - 0.5) * 0.5) * (0.35 + 0.5 * COLOR.r) * smoothstep(0.25, 0.65, texture(grain, vec2(UV.x * 0.05, UV.y * 0.006)).r);
	c *= 1.0 - 0.6 * rubber;
	rough -= 0.2 * rubber;
	// Трещины и заплаты.
	float crack = smoothstep(0.022, 0.0, abs(texture(grain, UV * vec2(0.045, 0.03) + 0.4).r - 0.5)) * smoothstep(0.5, 0.65, big);
	c *= 1.0 - 0.55 * crack;
	float worn = 0.55 + 0.45 * smoothstep(0.3, 0.55, mid);
	float dash = step(fract(UV.y / 12.0), 0.45);
	c = mix(c, vec3(0.78, 0.76, 0.7), line(abs(UV.x) - 3.3, 0.09) * dash * worn);
	c = mix(c, vec3(0.85, 0.5, 0.05), line(abs(UV.x) - 9.2, 0.11) * worn);
	// Песок наметает к краям.
	float sand = smoothstep(8.3, 10.0, abs(UV.x) + (mid - 0.5) * 3.0);
	c = mix(c, vec3(0.5, 0.29, 0.15) * (0.7 + 0.6 * fine), sand * 0.85);
	rough = mix(rough, 0.95, sand);
	if (UV.y < 3.0) {
		c = vec3(mod(floor(UV.x) + floor(UV.y), 2.0) * 0.8 + 0.03) * worn;
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = 0.45;
	NORMAL_MAP = texture(bumps, UV * 0.55).xyz;
	NORMAL_MAP_DEPTH = 0.35;
}
