// A long painting, left to right: a great bare tree with a hill of ash against its foot; a red-haired girl walking away from
// it with something bright held in both hands, and the hill getting up and coming after her like a flock of geese; and the
// tree again, with nothing against it, and a door.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

uniform float aspect = 4.2;
uniform float age = 0.5;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.5 + vn(p * 2.1 + 3.7) * 0.3 + vn(p * 4.3 + 9.1) * 0.2; }
float limb(vec2 p, vec2 a, vec2 b, float r0, float r1) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - ab * t) - mix(r0, r1, t);
}
float oval(vec2 p, vec2 c, vec2 r) {
	vec2 q = (p - c) / r;
	return (length(q) - 1.0) * min(r.x, r.y);
}
vec3 lay(vec3 under, vec3 ink, float d, float line) {
	float px = 0.004;
	under = mix(under, ink * 0.34, smoothstep(px, -px, d - line));
	return mix(under, ink, smoothstep(px, -px, d));
}
float tree(vec2 p) {
	float d = limb(p, vec2(0.0, -0.05), vec2(0.02, 0.42), 0.100, 0.045);
	d = min(d, limb(p, vec2(0.0, 0.06), vec2(-0.20, -0.02), 0.050, 0.010));
	d = min(d, limb(p, vec2(0.0, 0.06), vec2(0.21, -0.02), 0.050, 0.010));
	d = min(d, limb(p, vec2(0.0, 0.34), vec2(-0.24, 0.62), 0.035, 0.008));
	d = min(d, limb(p, vec2(0.02, 0.40), vec2(0.26, 0.66), 0.032, 0.008));
	d = min(d, limb(p, vec2(0.02, 0.42), vec2(0.03, 0.74), 0.036, 0.008));
	d = min(d, limb(p, vec2(-0.13, 0.49), vec2(-0.13, 0.72), 0.016, 0.004));
	d = min(d, limb(p, vec2(0.15, 0.53), vec2(0.30, 0.52), 0.015, 0.004));
	d = min(d, limb(p, vec2(-0.14, 0.50), vec2(-0.32, 0.52), 0.015, 0.004));
	return d;
}
// a hill of ash with its long back to the left
float hill(vec2 p, vec2 c, float w, float h) {
	vec2 q = p - c;
	float x = q.x / w;
	float y = h * exp(-x * x * (x > 0.0 ? 3.2 : 1.3));
	return (q.y - y) * 0.7;
}

void fragment() {
	vec2 p = vec2(UV.x * aspect, 1.0 - UV.y);
	p += (vec2(vn(p * 7.0), vn(p * 7.0 + 20.0)) - 0.5) * 0.016;
	float weave = fbm(p * 16.0);
	vec3 col = mix(vec3(0.80, 0.68, 0.48), vec3(0.93, 0.84, 0.66), fbm(p * 3.0));
	vec3 ash = mix(vec3(0.46, 0.46, 0.49), vec3(0.62, 0.61, 0.62), fbm(p * vec2(6.0, 14.0)));
	float gy = 0.17 + 0.010 * sin(p.x * 5.0);
	col = lay(col, vec3(0.46, 0.38, 0.22), p.y - gy, 0.008);
	// ---- one: the tree, and what lies against it
	vec2 t1 = p - vec2(0.52, 0.17);
	col = lay(col, vec3(0.20, 0.17, 0.18), tree(t1), 0.008);
	col = lay(col, ash, max(hill(p, vec2(0.72, gy), 0.30, 0.30), gy - p.y), 0.008);
	// ---- two: she walks off with it, and it comes
	float gx = aspect * 0.60;
	vec2 g = p - vec2(gx, gy);
	for (int k = 0; k < 3; k++) {
		float f = float(k);
		float hx = gx - 0.42 - f * 0.40;
		float hh = 0.15 + 0.055 * f;
		col = lay(col, ash * (1.0 - 0.05 * f), max(hill(p, vec2(hx, gy), 0.19, hh), gy - p.y), 0.007);
		// each has put its head up, to see where she is going
		float nx = hx + 0.12;
		float neck = min(limb(p, vec2(hx + 0.03, gy + hh * 0.8), vec2(nx, gy + hh + 0.10), 0.022, 0.014), limb(p, vec2(nx, gy + hh + 0.10), vec2(nx + 0.05, gy + hh + 0.095), 0.018, 0.006));
		col = lay(col, ash * (1.0 - 0.05 * f), neck, 0.006);
	}
	vec3 hair = vec3(0.86, 0.20, 0.05);
	vec3 skin = vec3(0.93, 0.70, 0.54);
	vec3 robe = vec3(0.16, 0.36, 0.46);
	float glow = length(g - vec2(0.205, 0.345));
	col = mix(col, vec3(1.0, 0.78, 0.34), smoothstep(0.34, 0.03, glow) * 0.75);
	for (int k = 0; k < 7; k++) {
		float f = float(k);
		vec2 dir = normalize(vec2(-1.0, 0.55 - f * 0.16));
		col = lay(col, mix(hair, vec3(0.96, 0.52, 0.12), mod(f, 2.0) * 0.5), limb(g, vec2(-0.005, 0.50), vec2(-0.005, 0.50) + dir * (0.23 - 0.012 * f), 0.034, 0.003), 0.006);
	}
	col = lay(col, vec3(0.30, 0.17, 0.11), min(limb(g, vec2(-0.02, 0.10), vec2(-0.09, 0.012), 0.018, 0.020), limb(g, vec2(0.02, 0.10), vec2(0.08, 0.012), 0.018, 0.020)), 0.006);
	float sk = max(abs(g.x + 0.01) - mix(0.040, 0.115, smoothstep(0.30, 0.07, g.y)), max(g.y - 0.42, 0.075 - g.y));
	col = lay(col, robe, sk, 0.008);
	col = lay(col, robe * 1.25, min(limb(g, vec2(0.01, 0.39), vec2(0.10, 0.33), 0.026, 0.020), limb(g, vec2(-0.01, 0.38), vec2(0.10, 0.31), 0.026, 0.020)), 0.006);
	col = lay(col, skin, limb(g, vec2(0.10, 0.32), vec2(0.17, 0.33), 0.016, 0.016), 0.005);
	col = lay(col, skin, oval(g, vec2(0.012, 0.485), vec2(0.050, 0.058)), 0.007);
	col = lay(col, hair, limb(g, vec2(-0.035, 0.53), vec2(0.045, 0.525), 0.022, 0.010), 0.004);
	col = mix(col, vec3(0.14, 0.08, 0.06), smoothstep(0.003, -0.003, oval(g, vec2(0.036, 0.485), vec2(0.007, 0.011))));
	col = lay(col, vec3(1.0, 0.80, 0.38), oval(g, vec2(0.205, 0.350), vec2(0.040, 0.054)), 0.007);
	for (int k = 0; k < 8; k++) {
		float an = float(k) * 0.785;
		vec2 d = vec2(cos(an), sin(an));
		col = lay(col, vec3(0.94, 0.62, 0.18), limb(g, vec2(0.205, 0.350) + d * 0.085, vec2(0.205, 0.350) + d * 0.125, 0.006, 0.002), 0.003);
	}
	// ---- three: the tree with nothing against it
	vec2 t3 = p - vec2(aspect - 0.50, 0.17);
	col = lay(col, vec3(0.20, 0.17, 0.18), tree(t3), 0.008);
	float door = max(oval(t3, vec2(0.0, 0.02), vec2(0.052, 0.16)), -t3.y);
	col = lay(col, vec3(0.96, 0.86, 0.62), door, 0.010);
	col = mix(col, vec3(0.05, 0.04, 0.05), smoothstep(0.004, -0.004, door + 0.014));

	// ---- the border
	float e = min(min(p.x, aspect - p.x), min(p.y, 1.0 - p.y));
	if (e < 0.055) {
		float along = (min(p.y, 1.0 - p.y) < min(p.x, aspect - p.x)) ? p.x : p.y;
		col = mix(vec3(0.48, 0.13, 0.08), vec3(0.90, 0.62, 0.18), smoothstep(-0.004, 0.004, e - 0.012 - 0.030 * pow(abs(fract(along * 9.0) - 0.5) * 2.0, 1.6)));
	}
	// ---- time
	col = mix(col, vec3(dot(col, vec3(0.3, 0.6, 0.1))), age * 0.30);
	col *= 0.82 + 0.30 * weave;
	float crack = abs(fbm(p * 4.6 + 11.0) - 0.5);
	col = mix(col, vec3(0.22, 0.17, 0.13), smoothstep(0.008, 0.002, crack) * 0.7 * age);
	float lost = smoothstep(0.735 - age * 0.05, 0.75 - age * 0.05, fbm(p * 5.4 + 31.0));
	col = mix(col, vec3(0.62, 0.59, 0.56) * (0.8 + 0.3 * weave), lost);
	ALBEDO = pow(col, vec3(1.9));
	ROUGHNESS = 1.0;
}
