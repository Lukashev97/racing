shader_type spatial;
// Песчаник: слои по высоте, на пологих местах песок.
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
	float up = clamp((abs(n.y) - 0.45) * 2.5, 0.0, 1.0);
	// Стены: одна проекция по главной оси. Градиенты задаём сами, чтобы на стыке не было черты.
	bool ax = abs(n.x) > abs(n.z);
	vec3 dx = dFdx(wp);
	vec3 dy = dFdy(wp);
	vec2 wall = ax ? wp.zy : wp.xy;
	vec2 wdx = ax ? dx.zy : dx.xy;
	vec2 wdy = ax ? dy.zy : dy.xy;
	const vec2 K = vec2(0.022, 0.085);  // растянуто вдоль: получаются полки породы
	float big = texture(grain, wp.xz * 0.004).r;
	float g = mix(textureGrad(grain, wall * K, wdx * K, wdy * K).r, texture(grain, wp.xz * 0.06).r, up);
	float fine = mix(textureGrad(grain, wall * 0.31, wdx * 0.31, wdy * 0.31).r, texture(grain, wp.xz * 0.31).r, up);
	float h = wp.y + 5.0 * (big - 0.5) + 2.2 * (g - 0.5);
	float band = texture(grain, vec2(h * 0.021, 0.37)).r;
	float thin = texture(grain, vec2(h * 0.13, 0.71)).r;
	vec3 rock = mix(vec3(0.33, 0.095, 0.04), vec3(0.62, 0.25, 0.1), smoothstep(0.3, 0.7, band));
	rock = mix(rock, vec3(0.68, 0.4, 0.22), smoothstep(0.58, 0.72, thin) * 0.5);
	rock = mix(rock, vec3(0.2, 0.065, 0.035), smoothstep(0.44, 0.3, thin) * 0.55);
	rock *= 0.55 + 0.8 * g;
	rock *= 0.78 + 0.44 * fine;
	// Тёмные щели между слоями, вертикальные промоины и «пустынный загар».
	float pure = smoothstep(0.0, 0.3, abs(abs(n.x) - abs(n.z)));  // на стыке двух проекций узор гаснет, иначе виден шов
	const vec2 KC = vec2(0.03, 0.1);
	float slit = textureGrad(cracks, wall * KC, wdx * KC, wdy * KC).r;
	rock *= 1.0 - 0.55 * smoothstep(0.62, 0.86, slit) * pure;
	const vec2 KF = vec2(0.16, 0.3);
	float chip = textureGrad(cracks, wall * KF, wdx * KF, wdy * KF).r;
	rock *= 1.0 - 0.35 * smoothstep(0.6, 0.85, chip) * pure;
	const vec2 KD = vec2(0.05, 0.006);
	float drip = textureGrad(grain, wall * KD + 0.3, wdx * KD, wdy * KD).r;
	rock = mix(rock, rock * vec3(0.5, 0.44, 0.45), smoothstep(0.55, 0.78, drip) * 0.5 * pure);
	vec3 sand = mix(vec3(0.47, 0.25, 0.12), vec3(0.6, 0.36, 0.2), big) * (0.75 + 0.5 * fine);
	ALBEDO = mix(rock, sand, smoothstep(0.72, 0.9, n.y + 0.25 * (g - 0.5)));
	ROUGHNESS = 0.95;
	SPECULAR = 0.25;
	vec2 b = textureGrad(bumps, wall * K, wdx * K, wdy * K).xy * 2.0 - 1.0;
	b += 0.5 * (textureGrad(bumps, wall * 0.25, wdx * 0.25, wdy * 0.25).xy * 2.0 - 1.0);
	vec2 f = texture(bumps, wp.xz * 0.07).xy * 2.0 - 1.0;
	vec3 tilt = mix(ax ? vec3(0.0, b.y, b.x) : vec3(b.x, b.y, 0.0), vec3(f.x, 0.0, f.y) * 0.35, up);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + tilt * 0.9), 0.0)).xyz);
}
