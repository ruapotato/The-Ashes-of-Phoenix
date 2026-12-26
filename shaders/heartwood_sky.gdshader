// The open air round the high boughs: evening over an ocean of leaves.
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_never;

uniform vec3 top : source_color = vec3(0.10, 0.12, 0.30);
uniform vec3 low : source_color = vec3(0.98, 0.55, 0.36);
uniform vec3 leaves : source_color = vec3(0.09, 0.14, 0.13);
uniform float stars = 1.0;

varying vec3 dir;

float h3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float n1(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h3(vec3(i, 1.0)), h3(vec3(i + vec2(1, 0), 1.0)), f.x), mix(h3(vec3(i + vec2(0, 1), 1.0)), h3(vec3(i + vec2(1, 1), 1.0)), f.x), f.y);
}

void vertex() {
	dir = VERTEX;
}

void fragment() {
	vec3 d = normalize(dir);
	float a = atan(d.z, d.x);
	vec2 ring = vec2(cos(a), sin(a));
	float y = d.y;
	vec3 col = mix(low, top, smoothstep(-0.05, 0.62, y));
	float cl = n1(ring * 3.0 + vec2(y * 14.0, TIME * 0.01)) * n1(ring * 7.0 + vec2(y * 26.0, 3.0));
	col += low * 0.35 * smoothstep(0.28, 0.6, cl) * smoothstep(0.6, 0.05, y) * smoothstep(-0.02, 0.10, y);
	vec3 sp = floor(d * 90.0);
	col += vec3(1.0, 0.95, 0.85) * step(0.9965, h3(sp)) * smoothstep(0.15, 0.6, y) * stars;
	// three ranks of crowns, the nearest darkest
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float edge = -0.02 - fk * 0.10 + (n1(ring * (9.0 - fk * 2.0) + fk * 5.0) - 0.5) * (0.05 + 0.02 * fk) + (n1(ring * (31.0 - fk * 6.0) + fk) - 0.5) * 0.035 + 0.030 * abs(sin(a * (34.0 - fk * 9.0) + fk * 2.0 + 3.0 * n1(ring * 5.0))) + 0.014 * abs(sin(a * (97.0 - fk * 21.0)));
		float in_ = smoothstep(edge + 0.006, edge - 0.006, y);
		vec3 c = mix(mix(low, top, 0.55) * 0.55, leaves, 0.35 + 0.32 * fk);
		c *= 0.8 + 0.4 * n1(ring * 40.0 + vec2(y * 60.0, fk));
		col = mix(col, c, in_);
	}
	ALBEDO = col;
}
