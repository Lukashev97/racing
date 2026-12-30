shader_type spatial;
// Замёрзшее озеро: тёмный лёд с белыми трещинами, местами наметён снег.
uniform sampler2D grain : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cracks : hint_default_black, repeat_enable, filter_linear_mipmap_anisotropic;
void fragment() {
	vec2 p = UV * 420.0;
	float big = texture(grain, p * 0.007).r;
	float mid = texture(grain, p * 0.04).r;
	float net = max(texture(cracks, p * 0.012).r, 0.92 * texture(cracks, p.yx * 0.031 + 0.4).r);
	vec3 c = mix(vec3(0.05, 0.13, 0.2), vec3(0.16, 0.3, 0.38), mid);
	c = mix(c, vec3(0.65, 0.76, 0.84), smoothstep(0.72, 0.9, net) * 0.8);
	float snow = smoothstep(0.5, 0.62, big + 0.25 * (mid - 0.5));
	ALBEDO = mix(c, vec3(0.74, 0.8, 0.88), snow);
	ROUGHNESS = mix(0.12, 0.85, snow);
	SPECULAR = 0.5;
}
