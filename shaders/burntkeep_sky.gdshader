// The sky over the keep: a long smoky dusk that has not quite made up its mind to be night.
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_never;

uniform vec3 top : source_color = vec3(0.08, 0.08, 0.20);
uniform vec3 low : source_color = vec3(0.86, 0.36, 0.20);
uniform vec3 moor : source_color = vec3(0.07, 0.06, 0.09);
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
float fb(vec2 p) {
	return n1(p) * 0.55 + n1(p * 2.2 + 4.0) * 0.3 + n1(p * 4.7 + 9.0) * 0.15;
}

void vertex() {
	dir = VERTEX;
}

void fragment() {
	vec3 d = normalize(dir);
	float a = atan(d.z, d.x);
	vec2 ring = vec2(cos(a), sin(a));
	float y = d.y;
	vec3 col = mix(low, top, smoothstep(-0.04, 0.55, y));
	// bars of smoke, lit from under
	vec2 fl = d.xz / max(0.12, y + 0.18);
	float cl = fb(fl * vec2(0.9, 2.2) + vec2(TIME * 0.012, 0.0));
	float under = smoothstep(0.44, 0.60, cl);
	col = mix(col, mix(top * 0.7, low * 0.75, smoothstep(0.62, 0.46, cl) * smoothstep(0.75, 0.05, y)), under * 0.75 * smoothstep(-0.02, 0.12, y));
	vec3 sp = floor(d * 90.0);
	col += vec3(1.0, 0.93, 0.85) * step(0.9968, h3(sp)) * smoothstep(0.2, 0.6, y) * stars * (1.0 - under);
	for (int k = 0; k < 3; k++) {
		float fk = float(k);
		float edge = 0.05 - fk * 0.06 + (n1(ring * (4.5 + fk * 2.0) + fk * 5.0) - 0.5) * (0.16 - 0.05 * fk) + (n1(ring * (22.0 - fk * 4.0) + fk) - 0.5) * 0.02;
		vec3 c = mix(low * 0.45, moor, 0.45 + 0.27 * fk);
		col = mix(col, c, smoothstep(edge + 0.004, edge - 0.004, y));
	}
	ALBEDO = col;
}
