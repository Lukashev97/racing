shader_type spatial;
render_mode cull_disabled;
// UV.y: 0 у верхней кромки, дальше метры вниз. COLOR.r сила поворота, COLOR.g его сторона.
uniform sampler2D grain : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
void fragment() {
	float g = texture(grain, UV * vec2(0.05, 0.4)).r;
	float fine = texture(grain, UV * 0.8).r;
	vec3 c = vec3(0.42, 0.38, 0.34) * (0.55 + 0.6 * g) * (0.8 + 0.4 * fine);
	float seam = smoothstep(0.05, 0.02, abs(fract(UV.x / 4.0) - 0.5) * 4.0);
	c *= 1.0 - 0.6 * seam;
	c = mix(c, vec3(0.5, 0.28, 0.14), smoothstep(0.45, 1.1, UV.y + (g - 0.5) * 0.7) * 0.8);
	if (COLOR.r > 0.35) {
		float dir = COLOR.g > 0.5 ? 1.0 : -1.0;
		float a = fract((UV.x - dir * abs(UV.y - 0.45) * -1.6) / 4.0 - dir * TIME * 0.8);
		float in_ = step(0.08, UV.y) * step(UV.y, 0.82);
		float s = step(a, 0.45) * in_;
		c = mix(c, vec3(0.03, 0.03, 0.035), in_ * 0.9);
		c = mix(c, vec3(1.0, 0.45, 0.05), s);
		EMISSION = vec3(1.0, 0.32, 0.02) * s * 1.3;
	} else {
		float stripe = step(0.1, UV.y) * step(UV.y, 0.3) * step(fract(UV.x / 8.0), 0.5);
		c = mix(c, mix(vec3(0.75, 0.72, 0.68), vec3(0.62, 0.06, 0.03), step(0.5, fract(UV.x / 16.0))), stripe * (0.5 + 0.5 * g));
	}
	ALBEDO = c;
	ROUGHNESS = 0.85;
}
