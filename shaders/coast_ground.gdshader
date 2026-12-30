shader_type spatial;
// Берег: светлый известняк на обрывах, трава и кустарник на пологом, у воды песок.
uniform sampler2D grain : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D bumps : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cracks : hint_default_black, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float bare = 0.0;  // 1: голый камень без травы
varying vec3 wp;
varying vec3 wn;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
void fragment() {
	vec3 n = normalize(wn);
	float up = clamp((n.y - 0.5) * 2.5, 0.0, 1.0);
	// Градиенты задаём сами, чтобы на стыке двух проекций не было черты.
	bool ax = abs(n.x) > abs(n.z);
	vec3 dx = dFdx(wp);
	vec3 dy = dFdy(wp);
	vec2 wall = ax ? wp.zy : wp.xy;
	vec2 wdx = ax ? dx.zy : dx.xy;
	vec2 wdy = ax ? dy.zy : dy.xy;
	float big = texture(grain, wp.xz * 0.006).r;
	float mid = texture(grain, wp.xz * 0.05).r;
	float fine = texture(grain, wp.xz * 0.33).r;
	const vec2 K = vec2(0.035, 0.05);
	float g = textureGrad(grain, wall * K, wdx * K, wdy * K).r;
	const vec2 KC = vec2(0.05, 0.03);
	float slit = textureGrad(cracks, wall * KC, wdx * KC, wdy * KC).r;
	float pure = smoothstep(0.0, 0.3, abs(abs(n.x) - abs(n.z)));
	vec3 rock = mix(vec3(0.42, 0.37, 0.33), vec3(0.8, 0.74, 0.66), smoothstep(0.25, 0.7, g));
	rock = mix(rock, vec3(0.62, 0.42, 0.26), smoothstep(0.52, 0.7, big) * 0.45);  // ржавые потёки
	rock *= 1.0 - 0.6 * smoothstep(0.6, 0.86, slit) * pure;
	rock *= mix(0.35, 1.0, smoothstep(-0.2, 1.8, wp.y + g));  // у воды камень мокрый и тёмный
	vec3 grass = mix(vec3(0.08, 0.19, 0.035), vec3(0.3, 0.34, 0.09), smoothstep(0.35, 0.65, big * 0.6 + mid * 0.4));
	grass *= 0.6 + 0.8 * fine;
	grass = mix(grass, vec3(0.055, 0.1, 0.035), smoothstep(0.55, 0.68, mid) * 0.7);
	vec3 sand = mix(vec3(0.66, 0.5, 0.34), vec3(0.82, 0.66, 0.47), mid) * (0.82 + 0.3 * fine);
	float wet = smoothstep(1.0, 0.25, wp.y + (big - 0.5) * 0.5);
	sand *= 1.0 - 0.55 * wet;
	float beach = smoothstep(4.6, 3.3, wp.y + (mid - 0.5) * 2.4);
	float cover = smoothstep(0.66, 0.84, n.y + 0.35 * (mid - 0.5)) * (1.0 - bare);
	ALBEDO = mix(rock, mix(grass, sand, beach), cover);
	ROUGHNESS = mix(0.95, 0.35, wet * beach * cover);
	SPECULAR = 0.3;
	vec2 b = textureGrad(bumps, wall * 0.045, wdx * 0.045, wdy * 0.045).xy * 2.0 - 1.0;
	vec2 f = texture(bumps, wp.xz * 0.09).xy * 2.0 - 1.0;
	vec3 tilt = mix(ax ? vec3(0.0, b.y, b.x) : vec3(b.x, b.y, 0.0), vec3(f.x, 0.0, f.y) * mix(0.4, 0.15, beach), up);
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n + tilt), 0.0)).xyz);
}
