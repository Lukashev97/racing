shader_type spatial;
// Белые дома: окна с синими ставнями, часть уже светится. INSTANCE_CUSTOM: случайные числа дома.
varying vec3 p;
varying flat vec3 size;
varying flat vec4 dice;
varying vec3 side;
void vertex() {
	size = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	p = (VERTEX + 0.5) * size;
	side = abs(NORMAL);
	dice = INSTANCE_CUSTOM;
}
float box(vec2 d, vec2 half_) {
	vec2 aa = fwidth(d) + 0.001;
	vec2 e = 1.0 - smoothstep(half_ - aa, half_ + aa, abs(d));
	return e.x * e.y;
}
void fragment() {
	vec3 c = mix(vec3(0.86, 0.82, 0.77), vec3(0.88, 0.7, 0.55), step(0.78, dice.x));
	c = mix(c, vec3(0.82, 0.58, 0.52), step(0.9, dice.x));
	if (side.y < 0.5) {
		float along = side.x > 0.5 ? p.z : p.x;
		float wide = side.x > 0.5 ? size.z : size.x;
		float count = max(1.0, floor(wide / 3.2));
		vec2 cell = vec2(along / wide * count, (size.y - p.y) / 3.4);
		vec2 id = floor(cell);
		vec2 q = (fract(cell) - 0.5) * vec2(wide / count, 3.4);
		float rnd = fract(sin(dot(id + dice.xy * 40.0 + side.xz * 7.0, vec2(12.9898, 78.233))) * 43758.5453);
		float open = step(0.25, rnd);
		float shutter = box(q, vec2(1.0, 0.85)) * open;
		float glass = box(q, vec2(0.5, 0.8)) * open;
		c = mix(c, mix(vec3(0.04, 0.17, 0.42), vec3(0.05, 0.33, 0.33), step(0.5, dice.y)), shutter);
		c = mix(c, vec3(0.05, 0.06, 0.09), glass);
		EMISSION = vec3(1.0, 0.55, 0.2) * glass * step(0.62, rnd) * 1.8;
		c *= 0.8 + 0.2 * smoothstep(size.y, size.y - 0.5, p.y + 0.3);
	}
	ALBEDO = c;
	ROUGHNESS = 0.9;
}
