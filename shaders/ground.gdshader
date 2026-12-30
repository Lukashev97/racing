shader_type spatial;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = abs(fract(wp.xz / 10.0 - 0.5) - 0.5) * 10.0;
	vec2 aa = fwidth(wp.xz) + 0.001;
	float l = max(1.0 - smoothstep(0.05, 0.05 + aa.x, g.x), 1.0 - smoothstep(0.05, 0.05 + aa.y, g.y));
	l *= clamp(1.0 - max(aa.x, aa.y) * 0.3, 0.0, 1.0);
	ALBEDO = mix(vec3(0.33, 0.26, 0.19), vec3(0.5, 0.42, 0.33), l);
	ROUGHNESS = 1.0;
}
