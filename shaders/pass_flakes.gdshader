shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, fog_disabled, skip_vertex_transform;
// Снегопад. INSTANCE_CUSTOM.xyz место хлопка в коробке, коробка едет вместе с камерой.
uniform vec3 flow;  // скорость камеры: на ходу хлопья вытягиваются в штрихи
const vec3 BOX = vec3(46.0, 24.0, 46.0);
const vec3 WIND = vec3(3.5, -3.2, 1.5);
varying float fade;
void vertex() {
	vec3 eye = CAMERA_POSITION_WORLD;
	vec3 mid = eye - INV_VIEW_MATRIX[2].xyz * 19.0;
	float k = INSTANCE_CUSTOM.w;
	vec3 p = INSTANCE_CUSTOM.xyz * BOX + WIND * (0.7 + 0.6 * k) * TIME;
	p += 0.35 * sin(TIME * (1.0 + k) + k * 40.0);
	p = mid + mod(p - mid, BOX) - BOX * 0.5;
	vec3 trail = (WIND - flow) * 0.011;
	float len = length(trail);
	vec3 along = trail / max(len, 0.001);
	vec3 to = p - eye;
	vec3 wide = normalize(cross(along, to) + vec3(0.0001));
	float size = mix(0.025, 0.055, k);
	vec3 w = p + along * VERTEX.y * (size + len) + wide * VERTEX.x * size;
	fade = smoothstep(1.5, 5.0, length(to)) * smoothstep(40.0, 24.0, length(to));
	fade *= mix(0.9, 0.45, clamp(len, 0.0, 1.0));  // длинный штрих бледнее
	VERTEX = (VIEW_MATRIX * vec4(w, 1.0)).xyz;
}
void fragment() {
	vec2 q = abs(UV - 0.5) * 2.0;
	ALBEDO = vec3(0.86, 0.9, 0.97);
	ALPHA = fade * (1.0 - smoothstep(0.3, 1.0, length(q)));
}
