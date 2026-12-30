shader_type spatial;
// Дом из коробки: окна, витрины внизу, у части домов неоновые рёбра. INSTANCE_CUSTOM: зерно, оттенок, сколько окон горит, вид.
varying vec3 at;
varying vec3 size;
varying flat vec4 seed;
varying vec3 face;
void vertex() {
	size = vec3(length(MODEL_MATRIX[0]), length(MODEL_MATRIX[1]), length(MODEL_MATRIX[2]));
	at = (VERTEX + vec3(0.5)) * size;
	seed = INSTANCE_CUSTOM;
	face = NORMAL;
}
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float slot(float x, float on) {  // доля клетки, занятая окном, с краем в пиксель
	float aa = clamp(fwidth(x), 0.0001, 0.5);
	float p = abs(fract(x) - 0.5);
	return mix(1.0 - smoothstep(on * 0.5 - aa, on * 0.5 + aa, p), on, smoothstep(0.25, 0.5, aa));
}
void fragment() {
	vec3 wall = mix(vec3(0.05, 0.055, 0.075), vec3(0.1, 0.075, 0.065), seed.y) * (0.6 + 0.6 * seed.x);
	vec3 glow = vec3(0.0);
	float rough = 0.7;
	if (abs(face.y) < 0.5) {
		float side = abs(face.x) > 0.5 ? 1.0 : 0.0;
		vec2 p = side > 0.5 ? at.zy : at.xy;
		float wide = side > 0.5 ? size.z : size.x;
		bool ribbon = seed.w < 0.35;
		vec2 step_ = vec2(wide / floor(wide / (ribbon ? 6.0 : 2.9)), 3.5);
		vec2 cell = p / step_;
		vec2 id = floor(cell) + vec2(side * 57.0 + floor(face.x + face.z) * 31.0, seed.x * 991.0);
		float win = slot(cell.x, ribbon ? 0.94 : 0.55) * slot(cell.y, ribbon ? 0.5 : 0.58) * step(5.0, p.y);
		float h = hash(id);
		float share = 0.12 + 0.35 * seed.z;
		float far = smoothstep(0.35, 0.9, max(fwidth(cell.x), fwidth(cell.y)));  // вдали окна сливаются
		float lit = mix(step(h, share) * (0.45 + 0.9 * hash(id + 7.0)), share * 0.8, far);
		vec3 warm = mix(vec3(1.0, 0.66, 0.32), vec3(0.65, 0.82, 1.0), step(0.72, hash(id + 3.0)));
		glow = mix(warm, vec3(0.95, 0.72, 0.5), far) * lit * win * mix(0.7 + 0.8 * fract(cell.y) - 0.35 * slot(fract(cell.x) * 2.0 + 0.5, 0.1), 1.0, far) * 1.3;
		wall = mix(wall, vec3(0.015, 0.02, 0.03), win);
		rough = mix(0.75, 0.15, win);
		// Витрины первого этажа.
		float bay = p.x / (wide / 4.0);
		float shop = slot(bay, 0.86) * smoothstep(0.7, 0.8, p.y) * (1.0 - smoothstep(4.2, 4.3, p.y));
		float t = hash(vec2(floor(bay), seed.x * 77.0 + side));
		vec3 tone = 0.5 + 0.5 * cos(6.28318 * (t * 1.7 + vec3(0.0, 0.33, 0.62)));
		glow += mix(vec3(1.0, 0.8, 0.55), tone, 0.65) * shop * step(0.35, t) * 0.9 * (0.35 + 0.65 * smoothstep(0.8, 4.0, p.y)) * (0.55 + 0.45 * hash(floor(p * vec2(1.6, 1.1)) + t)) * (1.0 - 0.6 * slot(p.x * 0.7, 0.06));
		// Неоновые рёбра и карниз.
		if (seed.w > 0.72) {
			vec3 neon = seed.y < 0.4 ? vec3(0.05, 0.75, 1.0) : (seed.y < 0.75 ? vec3(1.0, 0.08, 0.5) : vec3(0.5, 0.15, 1.0));
			float e = min(min(p.x, wide - p.x), size.y - p.y);
			glow += neon * (1.0 - smoothstep(0.22, 0.24 + fwidth(e), e)) * 3.0;
		}
	}
	ALBEDO = wall;
	ROUGHNESS = rough;
	EMISSION = glow;
}
