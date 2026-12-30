shader_type spatial;
// Светодиодный щит: стрелки бегут в сторону поворота.
uniform float dir = 1.0;
void fragment() {
	vec2 p = (UV - 0.5) * vec2(24.0, 8.0);
	float a = (p.x * dir + abs(p.y) * 0.9) / 5.0 - TIME * 1.4;
	float aa = clamp(fwidth(a), 0.001, 0.5);
	float s = smoothstep(0.25 - aa, 0.25 + aa, abs(fract(a) - 0.5));
	s *= step(abs(p.y), 3.0) * step(abs(p.x), 11.0);
	vec2 led = abs(fract(p * 4.0) - 0.5);
	float dots = mix(smoothstep(0.5, 0.3, max(led.x, led.y)), 0.7, smoothstep(0.2, 0.6, fwidth(p.x * 4.0)));
	ALBEDO = vec3(0.01);
	EMISSION = mix(vec3(1.0, 0.05, 0.42), vec3(1.0, 0.5, 0.05), UV.y) * s * dots * 3.2 + vec3(0.03, 0.01, 0.05);
	ROUGHNESS = 0.4;
}
