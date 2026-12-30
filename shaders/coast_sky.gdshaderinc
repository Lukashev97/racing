// Закатное небо без облаков. Общее для неба и моря: море отражает его и сходится с ним на горизонте.
vec3 dusk(vec3 dir, vec3 sun) {
	float y = max(dir.y, 0.0);
	float s = max(dot(dir, sun), 0.0);
	// К солнцу горизонт золотой, в стороне розовый, за спиной сиреневый.
	float side = dot(normalize(dir.xz + 0.0001), normalize(sun.xz)) * 0.5 + 0.5;
	vec3 low = mix(vec3(0.52, 0.38, 0.55), vec3(1.0, 0.5, 0.4), smoothstep(0.1, 0.75, side));
	low = mix(low, vec3(1.35, 0.68, 0.26), smoothstep(0.75, 1.0, side));
	vec3 mid = mix(vec3(0.32, 0.38, 0.64), vec3(0.85, 0.48, 0.48), side);
	vec3 c = mix(low, mid, smoothstep(0.0, 0.2, y));
	c = mix(c, vec3(0.16, 0.3, 0.6), smoothstep(0.12, 0.5, y));
	c = mix(c, vec3(0.03, 0.12, 0.36), smoothstep(0.4, 1.0, y));
	c += vec3(1.0, 0.42, 0.12) * (pow(s, 8.0) * 0.28 + pow(s, 90.0) * 0.9);
	return c;
}
// Цвет моря у самого горизонта.
vec3 far_sea(vec3 dir, vec3 sun) {
	vec3 flat_ = normalize(vec3(dir.x, 0.0001, dir.z));
	float side = max(dot(flat_, normalize(vec3(sun.x, 0.0, sun.z))), 0.0);
	return dusk(flat_, sun) * vec3(0.5, 0.53, 0.66) + vec3(1.6, 0.85, 0.35) * pow(side, 500.0);
}
