// What is outside: the canyon, wall behind banded wall, a floor of cloud a long way down, and a great deal of sky.
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_never;

uniform vec3 top : source_color = vec3(0.16, 0.42, 0.78);
uniform vec3 low : source_color = vec3(1.0, 0.82, 0.64);
uniform vec3 rock : source_color = vec3(0.72, 0.36, 0.22);
uniform vec3 cloud : source_color = vec3(1.0, 0.94, 0.88);
uniform float stars = 0.0;
uniform vec2 sun = vec2(0.9, 0.35);      // bearing, height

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
float fb(vec2 p) {
	return n1(p) * 0.55 + n1(p * 2.2 + 4.0) * 0.3 + n1(p * 4.7 + 9.0) * 0.15;
}

void vertex() {
	dir = VERTEX;
}

void fragment() {
	vec3 d = normalize(dir);
	float a = atan(d.z, d.x);
	float y = d.y;
	vec3 col = mix(low, top, smoothstep(-0.02, 0.62, y));
	vec3 sd = normalize(vec3(cos(sun.x), sun.y, sin(sun.x)));
	float s = max(dot(d, sd), 0.0);
	col += vec3(1.0, 0.80, 0.52) * (pow(s, 400.0) * 2.2 + pow(s, 14.0) * 0.28) * (1.0 - stars * 0.8);
	// long streaks of cloud, all combed one way
	vec2 fl = d.xz / max(0.10, y + 0.12);
	float cl = fb(fl * vec2(0.55, 2.6) + vec2(TIME * 0.020, 0.0));
	col = mix(col, cloud, smoothstep(0.52, 0.74, cl) * 0.72 * smoothstep(0.02, 0.18, y));
	vec3 sp = floor(d * 90.0);
	col += vec3(1.0, 0.95, 0.88) * step(0.9966, h3(sp)) * smoothstep(0.1, 0.5, y) * stars;
	// the canyon: four walls of it, each nearer one lower and redder, stepped like stairs
	for (int k = 0; k < 4; k++) {
		float fk = float(k);
		float u = a * (3.2 + fk * 1.4) + fk * 7.0;
		float m = n1(vec2(u, fk * 3.0));
		float mesa = smoothstep(0.38, 0.46, m) * 0.6 + smoothstep(0.60, 0.65, m) * 0.4;
		float edge = -0.02 - fk * 0.075 + mesa * (0.17 - 0.02 * fk) + (n1(vec2(u * 7.0, fk)) - 0.5) * 0.018;
		float band = n1(vec2((y + 0.03 * n1(vec2(u * 0.7, 2.0))) * (46.0 - fk * 7.0), fk * 5.0));
		vec3 c = rock * (0.62 + 0.62 * band) * (0.85 + 0.35 * n1(vec2(u * 9.0, y * 6.0)));
		c = mix(c, low, 0.72 - 0.20 * fk);
		col = mix(col, c, smoothstep(edge + 0.003, edge - 0.003, y));
	}
	// and cloud lying along the bottom
	float fog = smoothstep(-0.16, -0.46, y + 0.10 * (fb(vec2(a * 5.0 + TIME * 0.012, y * 9.0)) - 0.5));
	vec2 g = d.xz / max(0.08, -y);
	float bill = fb(g * 2.2 + vec2(TIME * 0.02, 0.0));
	col = mix(col, mix(cloud * 0.80, cloud, smoothstep(0.35, 0.65, bill)) * mix(vec3(1.0), low, 0.25), fog);
	ALBEDO = col;
}
