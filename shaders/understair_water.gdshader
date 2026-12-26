// Still water a long way down: dark, green at the edges, with every lamp in the place lying broken on it.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, specular_disabled;

uniform vec3 deep : source_color = vec3(0.02, 0.09, 0.09);
uniform vec3 shallow : source_color = vec3(0.10, 0.34, 0.28);
uniform vec3 glint : source_color = vec3(0.7, 1.0, 0.7);
uniform vec2 flow = vec2(0.0);

varying vec3 wp;

float h2(vec2 p) {
	p = fract(p * vec2(0.3183, 0.3679) + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * 23.0 * (p.x + p.y));
}
float n2(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz - flow * TIME;
	float a = n2(p * 1.1 + vec2(TIME * 0.13, -TIME * 0.09));
	float b = n2(p * 2.3 - vec2(TIME * 0.17, TIME * 0.11) + 9.0);
	float ripple = abs(a - b);
	float line = smoothstep(0.045, 0.0, ripple);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	ALBEDO = mix(deep, shallow, clamp(fres * 0.8 + 0.35 * n2(p * 0.4), 0.0, 1.0));
	EMISSION = glint * (line * (0.05 + 0.30 * smoothstep(0.55, 0.85, n2(p * 0.7 + 30.0)))) + shallow * 0.06;
	ALPHA = mix(0.72, 0.94, fres);
	ROUGHNESS = 1.0;
}
