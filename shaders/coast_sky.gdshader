shader_type sky;
// Закат над морем: перистые облака, подсвеченные снизу, большое солнце и дальние горы над сушей.
#include "res://shaders/coast_sky.gdshaderinc"
uniform sampler2D clouds : repeat_enable, filter_linear_mipmap;
void sky() {
	vec3 sun = LIGHT0_DIRECTION;
	vec3 c = dusk(EYEDIR, sun);
	float s = max(dot(EYEDIR, sun), 0.0);
	float y = EYEDIR.y;
	if (!AT_CUBEMAP_PASS) {
		c += vec3(34.0, 17.0, 6.0) * smoothstep(0.99925, 0.9995, s);
	}
	if (y > 0.012) {
		vec2 uv = EYEDIR.xz / (y + 0.1);
		uv = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * uv;
		float a = texture(clouds, uv * vec2(0.13, 0.035)).r * 0.6 + texture(clouds, uv * vec2(0.36, 0.1) + 0.3).r * 0.4;
		float thick = smoothstep(0.47, 0.76, a) * smoothstep(0.012, 0.14, y);
		vec3 lit = mix(vec3(0.72, 0.36, 0.55), vec3(1.5, 0.62, 0.36), pow(s, 1.5));
		lit = mix(lit, vec3(0.3, 0.22, 0.45), smoothstep(0.6, 0.85, a) * 0.6);
		c = mix(c, lit, thick * 0.8);
	}
	// Дальние горы: только над сушей, к морю сходят на нет.
	vec2 flat_ = normalize(EYEDIR.xz + 0.0001);
	float land = smoothstep(-0.15, 0.5, flat_.x);
	for (int k = 0; k < 2; k++) {
		float f = float(k);
		float top = land * (0.045 + 0.1 * texture(clouds, vec2(flat_.y * (0.34 - 0.12 * f) + 0.37 * f + 0.1, 0.2 + 0.5 * f)).r - 0.03 * f + 0.02 * (texture(clouds, vec2(flat_.y * 1.7 + f, 0.7)).r - 0.5));
		float edge = fwidth(y) + 0.0005;
		vec3 haze = mix(vec3(0.42, 0.3, 0.52), vec3(0.24, 0.19, 0.36), f);
		c = mix(c, haze, smoothstep(top + edge, top - edge, y) * smoothstep(0.0, 0.02, top));
	}
	if (y < 0.0) {
		c = mix(far_sea(EYEDIR, sun), c, land);
	}
	COLOR = c;
}
