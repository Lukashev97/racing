shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// Море на закате. Небо, солнечная дорожка и мель считаются здесь же, поэтому источники света не нужны.
#include "res://shaders/coast_sky.gdshaderinc"
uniform sampler2D waves : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D foam_map : hint_default_black, repeat_enable, filter_linear_mipmap;
uniform sampler2D depth_map : hint_default_black, repeat_disable, filter_linear;  // глубина в метрах
uniform vec4 area;  // начало и размер карты глубин
uniform vec3 sun;
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 to = wp - CAMERA_POSITION_WORLD;
	float dist = length(to);
	vec3 look = to / dist;
	float t = TIME;
	vec2 a = texture(waves, wp.xz * 0.011 + t * vec2(0.006, 0.0045)).xy * 2.0 - 1.0;
	vec2 b = texture(waves, wp.xz * vec2(0.037, 0.045) - t * vec2(0.011, -0.013)).xy * 2.0 - 1.0;
	vec2 c = texture(waves, wp.zx * 0.16 + t * vec2(0.03, 0.021)).xy * 2.0 - 1.0;
	vec2 slope = a * 0.1 + b * 0.11 + c * 0.12;
	vec3 n = normalize(vec3(slope.x, 1.0, slope.y));
	float facing = clamp(dot(-look, n), 0.03, 1.0);
	float fresnel = 0.03 + 0.62 * pow(1.0 - facing, 4.0);
	vec3 r = reflect(look, n);
	r.y = abs(r.y);
	// Вода: у берега бирюза, дальше тёмная синева.
	vec2 uv = (wp.xz - area.xy) / area.zw;
	vec2 inside = step(0.0, uv) * step(uv, vec2(1.0));
	float deep = mix(14.0, texture(depth_map, uv).r, inside.x * inside.y);
	vec3 body = mix(vec3(0.16, 0.5, 0.46), vec3(0.03, 0.24, 0.32), smoothstep(0.3, 5.0, deep));
	body = mix(body, vec3(0.012, 0.085, 0.17), smoothstep(3.0, 13.0, deep));
	body = mix(vec3(0.5, 0.36, 0.25), body, smoothstep(-0.1, 1.1, deep));
	vec3 col = mix(body, dusk(r, sun), fresnel);
	// Дорожка: доля граней волн, повёрнутых так, чтобы солнце попало в глаз.
	vec3 h = normalize(sun - look);
	vec2 want = h.xz / max(h.y, 0.02) - slope;
	float spread = mix(0.0035, 0.02, smoothstep(20.0, 500.0, dist));
	float glint = exp(-dot(want, want) / spread) * mix(7.0, 1.5, smoothstep(20.0, 500.0, dist));
	col += vec3(1.0, 0.56, 0.22) * glint;
	// Пена: набегает на берег полосами и рвётся по шуму.
	if (deep < 3.0) {
		float lace = texture(foam_map, wp.xz * 0.09 + slope * 0.2).r;
		float big = texture(foam_map, wp.xz * 0.013).r;
		float wave = fract(deep * 0.42 + t * 0.11 + big * 1.2);
		float crest = smoothstep(0.72, 0.97, wave) * smoothstep(1.0, 0.985, wave) * smoothstep(3.0, 0.8, deep);
		float edge = smoothstep(0.55 + 0.25 * sin(t * 0.7 + big * 12.0), 0.0, deep);
		float foam = step(-1.5, deep) * clamp(crest * 0.8 + edge, 0.0, 1.0) * smoothstep(0.75, 0.3, lace);
		col = mix(col, vec3(1.0, 0.78, 0.7), foam * 0.85);
	}
	ALBEDO = mix(col, far_sea(look, sun), smoothstep(500.0, 2600.0, dist));
}
