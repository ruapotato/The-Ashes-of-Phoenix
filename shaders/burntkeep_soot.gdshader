// What the fire left on flat things. mode 0: a cloud of soot, thin at its edges. mode 1: a boot-print, sole and heel.
// mode 2: the same, burnt right through cloth, with a singed rim.
shader_type spatial;
render_mode depth_draw_never, shadows_disabled, specular_disabled, cull_disabled;

uniform int mode = 0;
uniform vec3 ink : source_color = vec3(0.15, 0.13, 0.14);      // what it is drawn in
uniform float strength : hint_range(0.0, 1.0) = 1.0;
instance uniform float seed_ = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

float oval(vec2 p, vec2 c, vec2 r) {
	return length((p - c) / r) - 1.0;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float n = vnoise(p * 3.0 + seed_ * 7.3) * 0.6 + vnoise(p * 9.0 + seed_ * 3.1) * 0.4;
	vec3 col = ink;
	float a;
	if (mode == 0) {
		float d = length(p * vec2(1.0, 0.94)) + (n - 0.5) * 0.55 - max(0.0, -p.y) * 0.10;
		a = smoothstep(0.98, 0.52, d);
		col = mix(vec3(0.07, 0.045, 0.035), col, smoothstep(0.35, 0.9, a));
	} else {
		// toe at the top of the picture; a waist between ball and heel
		float ball = oval(p, vec2(0.0, -0.36), vec2(0.42, 0.56));
		float heel = oval(p, vec2(-0.03, 0.66), vec2(0.30, 0.27));
		float d = min(ball, heel) + (n - 0.5) * 0.45;
		a = smoothstep(0.14, -0.10, d);
		if (mode == 2) {
			col = mix(vec3(0.42, 0.16, 0.05), col, smoothstep(0.10, -0.16, d));
			a = smoothstep(0.26, 0.10, d);
		}
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	ALPHA = a * strength * (mode == 1 ? 0.55 + 0.45 * n : 1.0);
}
