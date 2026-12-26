// Water in the sea cave: dark glass from above, a bright lid from below.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;
uniform vec3 deep : source_color = vec3(0.03, 0.20, 0.27);
uniform vec3 pale : source_color = vec3(0.32, 0.80, 0.78);
varying vec3 wp;

float h2(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * 0.1031);
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wp.x * 0.7 + TIME * 1.1) * 0.03 + sin(wp.z * 0.9 - TIME * 1.3) * 0.025;
}
void fragment() {
	float a = vn(wp.xz * 0.7 + TIME * 0.18) * 0.6 + vn(wp.xz * 1.9 - TIME * 0.26) * 0.4;
	float rip = smoothstep(0.05, 0.0, abs(fract(a * 2.2 + wp.x * 0.05) - 0.5)) * smoothstep(0.35, 0.7, vn(wp.xz * 0.25 + 3.0));
	vec3 c = mix(deep, pale, 0.18 + 0.25 * a);
	ALBEDO = mix(c, vec3(0.80, 0.97, 0.95), rip * 0.5);
	float graze = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.0);
	ALPHA = FRONT_FACING ? clamp(0.55 + graze * 0.4, 0.0, 0.95) : 0.45;
	EMISSION = (FRONT_FACING ? pale * 0.05 : pale * 0.22) + pale * rip * 0.25;
	ROUGHNESS = 0.12;
	SPECULAR = 0.5;
}
