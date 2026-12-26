// Sap: thick, slow and lit from inside. `flow` is the way it is going (metres a second, in the ground plane).
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;

uniform vec3 deep : source_color = vec3(0.62, 0.20, 0.02);
uniform vec3 bright : source_color = vec3(1.0, 0.66, 0.16);
uniform vec2 flow = vec2(0.0);
uniform float glow = 1.0;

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
float f2(vec2 p) {
	return n2(p) * 0.6 + n2(p * 2.2 + 5.3) * 0.4;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (sin(TIME * 0.9 + wp.x * 1.3) + sin(TIME * 0.7 + wp.z * 1.1)) * 0.012;
}

void fragment() {
	float sp = length(flow);
	vec2 dir = sp > 0.01 ? flow / sp : vec2(0.7, 0.7);
	vec2 along = vec2(dot(wp.xz, dir), dot(wp.xz, vec2(-dir.y, dir.x)));
	vec2 s = vec2(along.x * 0.55 - TIME * max(sp, 0.12) * 0.55, along.y * 1.9);
	float n = f2(s + f2(wp.xz * 0.6 + TIME * 0.05) * 1.2);
	float streak = smoothstep(0.50, 0.78, n);
	vec2 bp = wp.xz * 1.4 - dir * TIME * max(sp, 0.05) * 1.4;
	vec2 bc = fract(bp) - 0.5;
	float bub = step(0.80, h2(floor(bp))) * (smoothstep(0.17, 0.14, length(bc)) - smoothstep(0.14, 0.08, length(bc)) * 0.7);
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec3 col = mix(deep, bright, n * 0.55 + streak * 0.35 + bub * 0.5);
	ALBEDO = col;
	EMISSION = col * (0.42 + 0.55 * streak + 0.6 * bub + 0.35 * fres) * glow;
	ALPHA = clamp(0.80 + 0.15 * streak + 0.2 * fres, 0.0, 0.97);
	ROUGHNESS = 0.2;
	SPECULAR = 0.5;
}
