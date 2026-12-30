shader_type spatial;
// Зимние горы: снег на всём, что не слишком круто, на обрывах серый гранит.
uniform sampler2D grain : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cracks : hint_default_black, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 n = normalize(wn);
	// Стены: одна проекция по главной оси. Градиенты задаём сами, чтобы на стыке не было черты.
	bool ax = abs(n.x) > abs(n.z);
	vec3 dx = dFdx(wp);
	vec3 dy = dFdy(wp);
	vec2 wall = ax ? wp.zy : wp.xy;
	vec2 wdx = ax ? dx.zy : dx.xy;
	vec2 wdy = ax ? dy.zy : dy.xy;
	const vec2 K = vec2(0.05, 0.035);
	float big = texture(grain, wp.xz * 0.006).r;
	float g = textureGrad(grain, wall * K, wdx * K, wdy * K).r;
	float fine = textureGrad(grain, wall * 0.31, wdx * 0.31, wdy * 0.31).r;
	float pure = smoothstep(0.0, 0.3, abs(abs(n.x) - abs(n.z)));  // на стыке двух проекций узор гаснет
	vec3 rock = mix(vec3(0.075, 0.08, 0.095), vec3(0.23, 0.225, 0.225), g) * (0.65 + 0.7 * fine);
	const vec2 KC = vec2(0.07, 0.022);
	float slit = textureGrad(cracks, wall * KC, wdx * KC, wdy * KC).r;
	rock *= 1.0 - 0.6 * smoothstep(0.6, 0.85, slit) * pure;
	vec2 b = textureGrad(bumps, wall * 0.03, wdx * 0.03, wdy * 0.03).xy * 2.0 - 1.0;
	b += 0.6 * (textureGrad(bumps, wall * 0.17, wdx * 0.17, wdy * 0.17).xy * 2.0 - 1.0);
	vec3 tilt = ax ? vec3(0.0, b.y, b.x) : vec3(b.x, b.y, 0.0);
	// Снег держится на полках: считаем уклон вместе с неровностями скалы.
	float hold = n.y + 0.3 * b.y * pure + 0.22 * (g - 0.5) + 0.12 * (fine - 0.5);
	float snow = smoothstep(0.6, 0.72, hold);
	// Заструги: ветер прочёсывает снег в одну сторону.
	vec2 wind = mat2(vec2(0.86, 0.5), vec2(-0.5, 0.86)) * wp.xz;
	float ripple = texture(grain, wind * vec2(0.025, 0.11)).r;
	vec3 white = mix(vec3(0.66, 0.73, 0.83), vec3(0.8, 0.84, 0.89), 0.5 * big + 0.5 * ripple);
	ALBEDO = mix(rock, white, snow);
	ROUGHNESS = mix(0.92, 0.75, snow);
	SPECULAR = 0.3;
	vec2 f = texture(bumps, wind * vec2(0.02, 0.06)).xy * 2.0 - 1.0;
	vec3 dune = vec3(f.x, 0.0, f.y) * 0.28;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + mix(tilt * 0.9, dune, snow)), 0.0)).xyz);
}
