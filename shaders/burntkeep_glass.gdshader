// Stained glass with the evening behind it: colour from COLOR, lead from the edges of each pane (UV).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform float glow = 1.0;
varying vec3 wp;

float h3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float vn(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

uniform vec3 tint : source_color = vec3(1.0);

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float seedy = vn(wp * 3.0) * 0.5 + vn(wp * 11.0) * 0.3 + 0.35;
	ALBEDO = tint * COLOR.rgb * seedy * glow * (1.0 + 0.06 * sin(TIME * 0.7 + wp.x));
}
