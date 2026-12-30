shader_type spatial;
render_mode blend_add, unshaded, cull_back, shadows_disabled, depth_draw_never;
// Пузырь брони: светится по краю, в середине почти прозрачный.
uniform vec3 color : source_color = vec3(0.2, 1.0, 0.35);
uniform float power = 1.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	float wave = 0.75 + 0.25 * sin(UV.y * 40.0 - TIME * 6.0);
	ALBEDO = color;
	ALPHA = (0.05 + 0.6 * rim * wave) * power;
}
