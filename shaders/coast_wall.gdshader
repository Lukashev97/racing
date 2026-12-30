shader_type spatial;
render_mode cull_disabled;
// Белый парапет набережной. UV.y: 0 у верхней кромки, дальше метры вниз. COLOR.r сила поворота, COLOR.g его сторона.
uniform sampler2D grain : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stones : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
// Полоса 0..on периодического узора с краем в один пиксель; вдали переходит в средний цвет.
float dashes(float x, float w, float on) {
	float aa = clamp(w, 0.0001, 0.5);
	float p = abs(fract(x - on * 0.5 + 0.5) - 0.5);
	return mix(1.0 - smoothstep(on * 0.5 - aa, on * 0.5 + aa, p), on, smoothstep(0.25, 0.5, aa));
}
float band(float y, float from, float to) {
	float aa = fwidth(y) + 0.001;
	return smoothstep(from - aa, from + aa, y) * (1.0 - smoothstep(to - aa, to + aa, y));
}
// Ниже двух метров стены нет: под мостом видно море.
void vertex() {
	float extra = max(0.0, UV.y - 2.0);
	VERTEX.y += extra;
	UV.y -= extra;
}
void fragment() {
	float g = texture(grain, UV * vec2(0.05, 0.4)).r;
	float cloud = texture(grain, UV * 0.23).r;
	float pore = texture(stones, UV * 0.6).r;
	vec3 c = vec3(0.72, 0.68, 0.62) * (0.62 + 0.38 * g + 0.25 * cloud) * (0.86 + 0.2 * pore);
	// Поры в бетоне и потёки от верхней кромки.
	c *= 1.0 - 0.4 * smoothstep(0.2, 0.1, pore) * smoothstep(0.5, 0.65, texture(grain, UV * 0.37 + 0.2).r);
	float drip = texture(grain, vec2(UV.x * 0.55, UV.y * 0.05)).r;
	c *= 1.0 - 0.4 * smoothstep(0.55, 0.75, drip) * smoothstep(1.0, 0.1, UV.y);
	float seam_d = abs(fract(UV.x / 4.0) - 0.5) * 4.0;
	c *= 1.0 - 0.7 * (1.0 - smoothstep(0.018, 0.03 + fwidth(UV.x), seam_d));
	c = mix(c, vec3(0.62, 0.5, 0.36) * (0.8 + 0.35 * pore), smoothstep(0.75, 1.2, UV.y + (g - 0.5) * 0.7) * 0.6);
	float scuff = 0.75 + 0.25 * smoothstep(0.25, 0.5, cloud + 0.3 * (pore - 0.5));
	if (COLOR.r > 0.8) {
		float dir = COLOR.g > 0.5 ? 1.0 : -1.0;
		float a = (UV.x - dir * abs(UV.y - 0.45) * -1.6) / 4.0;
		float in_ = band(UV.y, 0.08, 0.82);
		float s = dashes(a - dir * TIME * 0.8, fwidth(a), 0.45) * in_;
		c = mix(c, vec3(0.03, 0.03, 0.035), in_ * 0.9);
		c = mix(c, vec3(1.0, 0.2, 0.12), s);
		EMISSION = vec3(1.0, 0.14, 0.05) * s * 1.3 * scuff;
	} else {
		// Синяя полоса с белыми просветами, как на бортах лодок.
		float x12 = UV.x / 12.0;
		float stripe = band(UV.y, 0.14, 0.42) * dashes(x12, fwidth(x12), 0.82) * scuff;
		c = mix(c, vec3(0.02, 0.2, 0.42), stripe * (0.75 + 0.25 * g));
	}
	ALBEDO = c;
	ROUGHNESS = 0.88;
	NORMAL_MAP = vec3(texture(bumps, UV * 0.6).xy, 1.0);
	NORMAL_MAP_DEPTH = 0.25;
}
