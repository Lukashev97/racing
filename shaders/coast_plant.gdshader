shader_type spatial;
render_mode cull_disabled;
// Всё, что покрашено по вершинам: зелень, зонты, паруса. COLOR.a: насколько качает ветер.
uniform float glow = 0.35;  // свет насквозь, для листьев и ткани
void vertex() {
	vec3 at = MODEL_MATRIX[3].xyz;
	float w = sin(TIME * 1.7 + at.x * 0.13 + at.z * 0.09 + VERTEX.x * 0.6) + 0.5 * sin(TIME * 3.9 + at.z + VERTEX.z);
	VERTEX += vec3(0.16, -0.07, 0.1) * w * COLOR.a;
}
void fragment() {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }  // у листьев обе стороны освещены одинаково
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.75;
	SPECULAR = 0.25;
	BACKLIGHT = COLOR.rgb * glow;
}
