shader_type spatial;
render_mode cull_disabled;
// Каменный парапет, ниже дороги он же подпорная стена. UV.y: 0 у верхней кромки, дальше метры вниз.
// COLOR.r сила поворота, COLOR.g его сторона.
uniform sampler2D grain : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D stones : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
float dashes(float x, float w, float on) {
	float aa = clamp(w, 0.0001, 0.5);
	float p = abs(fract(x - on * 0.5 + 0.5) - 0.5);
	return mix(1.0 - smoothstep(on * 0.5 - aa, on * 0.5 + aa, p), on, smoothstep(0.25, 0.5, aa));
}
float band(float y, float from, float to) {
	float aa = fwidth(y) + 0.001;
	return smoothstep(from - aa, from + aa, y) * (1.0 - smoothstep(to - aa, to + aa, y));
}
void fragment() {
	float g = texture(grain, UV * vec2(0.05, 0.4)).r;
	float fine = texture(grain, UV * 0.37).r;
	// Кладка: ряды со сдвигом, у каждого камня свой тон.
	vec2 b = vec2(UV.x / 1.3, UV.y / 0.42);
	b.x += 0.5 * floor(b.y) + 0.3 * sin(floor(b.y) * 7.0);
	vec2 id = floor(b);
	float tone = fract(sin(dot(id, vec2(12.9898, 78.233))) * 43758.5453);
	vec2 e = (0.5 - abs(fract(b) - 0.5)) * vec2(1.3, 0.42);
	float seam = 1.0 - smoothstep(0.02, 0.045 + fwidth(UV.x), min(e.x, e.y));
	vec3 c = mix(vec3(0.15, 0.16, 0.18), vec3(0.34, 0.34, 0.35), tone) * (0.65 + 0.6 * fine);
	c *= 1.0 - 0.6 * seam;
	EMISSION = vec3(0.0);
	if (COLOR.r > 0.35) {  // в поворотах щит с бегущими стрелками
		float dir = COLOR.g > 0.5 ? 1.0 : -1.0;
		float a = (UV.x - dir * abs(UV.y - 0.5) * -1.6) / 4.0;
		float in_ = band(UV.y, 0.2, 0.8);
		float s = dashes(a - dir * TIME * 0.8, fwidth(a), 0.45) * in_;
		c = mix(c, vec3(0.75, 0.77, 0.8), in_ * 0.95);
		c = mix(c, vec3(0.75, 0.03, 0.02), s);
		EMISSION = vec3(1.0, 0.05, 0.02) * s * 0.9;
	}
	// Снежная шапка сверху и намёт снизу.
	float cap = smoothstep(0.2, 0.1, UV.y + (g - 0.5) * 0.16 + (fine - 0.5) * 0.08);
	float heap = smoothstep(0.62, 0.95, UV.y + (g - 0.5) * 0.7) * smoothstep(3.0, 1.0, UV.y);
	float snow = max(cap, heap);
	c = mix(c, vec3(0.76, 0.81, 0.88), snow);
	EMISSION *= 1.0 - snow;
	ALBEDO = c;
	ROUGHNESS = 0.9;
	NORMAL_MAP = vec3(texture(bumps, UV * 0.6).xy, 1.0);
	NORMAL_MAP_DEPTH = 0.3;
}
