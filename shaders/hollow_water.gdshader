// Water that was remembered without anything to hold it. It stands where it is told to.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, specular_disabled;

uniform vec3 deep : source_color = vec3(0.10, 0.12, 0.15);
uniform vec3 shallow : source_color = vec3(0.42, 0.46, 0.52);
uniform vec3 deep2 : source_color = vec3(0.02, 0.16, 0.24);
uniform vec3 shallow2 : source_color = vec3(0.20, 0.62, 0.66);
uniform vec2 flow = vec2(0.0);
uniform vec3 heart_at = vec3(0.0);
uniform float spread = -10.0;
uniform float thick = 0.62;

varying vec3 wp;
varying vec3 wn;

float h3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float n3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += NORMAL * (n3(wp * 1.6 + vec3(0.0, TIME * 0.7, 0.0)) - 0.5) * 0.10;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	float life = smoothstep(0.0, 4.5, spread - distance(wp, heart_at));
	vec3 p = wp - vec3(flow.x, 0.0, flow.y) * TIME;
	float a = n3(p * vec3(1.4, 0.7, 1.4) + vec3(TIME * 0.13, -TIME * 0.35, 0.0));
	float b = n3(p * vec3(2.6, 1.2, 2.6) - vec3(TIME * 0.17, TIME * 0.40, TIME * 0.11) + 9.0);
	float line = smoothstep(0.05, 0.0, abs(a - b));
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.6);
	vec3 d = mix(deep, deep2, life);
	vec3 s = mix(shallow, shallow2, life);
	ALBEDO = mix(d, s, clamp(fres * 0.9 + 0.3 * a, 0.0, 1.0));
	EMISSION = s * (line * 0.40 + 0.06 + fres * 0.12);
	ALPHA = mix(thick * 0.72, 0.95, fres);
	ROUGHNESS = 1.0;
}
