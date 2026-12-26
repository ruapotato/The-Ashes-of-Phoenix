// Ash falling - or, where `rate` is negative, falling up. Drawn on a tube with no ends; soft at top, bottom and sides.
shader_type spatial;
render_mode cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled;

uniform vec3 tint : source_color = vec3(0.80, 0.78, 0.77);
uniform float rate = 1.0;
uniform float thick = 0.8;
uniform float lit = 1.0;

varying vec3 wp;

float h2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float n1(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	float a = UV.x * 6.2832;
	vec2 q = vec2(cos(a) * 2.6 + sin(a) * 1.7 + 9.0, wp.y);
	float s = n1(vec2(q.x * 5.0, q.y * 0.55 + TIME * rate * 1.6)) * 0.5 + n1(vec2(q.x * 13.0 + 4.0, q.y * 1.5 + TIME * rate * 2.7)) * 0.32 + n1(vec2(q.x * 31.0, q.y * 4.0 + TIME * rate * 4.1)) * 0.18;
	float face = abs(dot(normalize(NORMAL), VIEW));
	float ends = smoothstep(0.0, 0.10, UV.y) * smoothstep(1.0, 0.72, UV.y);
	ALBEDO = vec3(0.0);
	EMISSION = pow(tint, vec3(1.7)) * mix(0.62, 1.0, s) * lit;
	ALPHA = smoothstep(0.34, 0.74, s) * thick * smoothstep(0.05, 0.6, face) * ends;
}
