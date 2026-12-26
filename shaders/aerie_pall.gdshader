// The stillness, where it can be seen: a sheet of dust hanging in the air that has forgotten how to fall.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.62, 0.61, 0.65);
uniform float strength = 0.5;

float h(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float n(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y);
}
varying vec3 wp;
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 q = UV * 2.0 - 1.0;
	float edge = smoothstep(1.0, 0.45, length(q));
	vec2 p = wp.xz * 0.35 + wp.y * 0.21;
	float v = n(p + TIME * 0.01) * 0.6 + n(p * 2.7) * 0.4;
	float near = smoothstep(0.6, 3.5, -VERTEX.z);
	ALBEDO = tint * (0.8 + 0.4 * v);
	ALPHA = edge * smoothstep(0.30, 0.80, v) * strength * near;
}
