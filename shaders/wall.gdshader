shader_type spatial;
render_mode cull_disabled;
// UV.y: 0 у верхней кромки, дальше метры вниз. COLOR.r сила поворота, COLOR.g его сторона.
void fragment() {
	vec3 c = vec3(0.34, 0.35, 0.37);
	if (UV.y < 1.0 && COLOR.r > 0.35) {
		float dir = COLOR.g > 0.5 ? 1.0 : -1.0;
		float a = fract((UV.x - dir * abs(UV.y - 0.5) * -1.6) / 4.0 - dir * TIME * 0.8);
		float s = step(a, 0.45);
		c = mix(vec3(0.03, 0.06, 0.1), vec3(0.05, 0.6, 1.0), s);
		EMISSION = vec3(0.02, 0.5, 1.0) * s * 1.2;
	}
	ALBEDO = c;
	ROUGHNESS = 0.8;
}
