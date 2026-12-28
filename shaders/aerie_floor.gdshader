// The floors of the Aerie: rock with the wind's own ripples in it, decking, scale tiles, a compass, a rope mat - and
// dust, drifted where nothing has moved it.
shader_type spatial;

uniform vec3 dark : source_color = vec3(0.42, 0.24, 0.15);
uniform vec3 light_ : source_color = vec3(0.92, 0.70, 0.48);
uniform vec3 inlay : source_color = vec3(0.1, 0.45, 0.45);
uniform vec3 inlay2 : source_color = vec3(0.95, 0.85, 0.62);
uniform int laid = 0;            // 0 rippled rock, 1 decking, 2 scales, 3 a compass about `heart`, 4 rope mats
uniform float dust = 0.0;
uniform vec2 heart = vec2(0.0);
uniform float turn = 0.0;

varying vec3 wp;
varying vec3 wn;
varying float shade_n;
varying float gloss;

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}
float n2(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float f2(vec2 p) {
	return n2(p) * 0.55 + n2(p * 2.1 + 5.3) * 0.30 + n2(p * 4.3 + 9.1) * 0.15;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

// 1 inside a line `w` wide; thin lines grow faint before they would shimmer
float line_(float d, float w, float px) {
	return (1.0 - smoothstep(w, w + px, d)) * clamp(w * 2.0 / px, 0.0, 1.0);
}

// The wall's own beds, cut across by the floor: bands that swing and pinch out, no two the same tone, each with a
// cracked edge and thin leaves inside it; joints across them, and small pits where the wind has found a soft place.
vec3 rock(vec2 p, float grit, float px, out float hgt) {
	float warp = f2(p * 0.28) * 5.0 + f2(p * 0.9) * 0.9;
	float w = (p.x * 0.9 + p.y * 2.1 + warp) * 0.40;
	float u = w + 0.9 * n2(vec2(w * 0.7, 3.0));
	float k = floor(u);
	float f = u - k;
	float pu = px * 0.95;                          // (u moves about this fast over the floor)
	float tone = 0.14 + 0.62 * h2(vec2(k, 3.0)) + (grit - 0.5) * 0.30 + (f2(p * 0.17 + 5.0) - 0.5) * 0.5;
	// the leaves of a bed
	float lam = u * (2.0 + 3.0 * h2(vec2(k, 7.0))) + (n2(p * 1.3) - 0.5) * 0.7;
	float lk = floor(lam + 0.5);
	float here = step(0.52, n2(vec2((p.x - p.y) * 0.45, lk * 3.1)));
	float leaf = line_(abs(lam - lk), 0.035, pu * 7.0) * here;
	tone += (h2(vec2(floor(lam), k)) - 0.5) * 0.16 * smoothstep(0.12, 0.03, px);
	// joints
	float jw = 1.7 + 1.5 * h2(vec2(k, 31.0));
	vec2 j = vec2(p.x * 0.86 + p.y * 0.5, p.y * 0.86 - p.x * 0.5) / jw + k * 3.7 + (n2(p * 1.3) - 0.5) * 0.22;
	vec2 jf = min(fract(j), 1.0 - fract(j)) * jw;
	float jwd = 0.008 + 0.022 * n2(p * 0.9);
	float joint = max(line_(jf.x, jwd, px), line_(jf.y, jwd, px) * step(0.35, h2(floor(j) + 3.0)));
	tone += (h2(floor(j) + k * 7.0) - 0.5) * 0.14;
	// the edge of the bed: a crack, and the lip beside it catching the light
	float edge = line_(f, 0.022 + 0.03 * n2(p * 1.7), pu);
	tone += 0.14 * smoothstep(0.30, 0.04, f) - 0.10 * smoothstep(0.70, 0.98, f);
	// pits
	vec2 pc = floor(p * 3.1);
	vec2 pq = fract(p * 3.1) - 0.5 - (vec2(h2(pc + 3.0), h2(pc + 5.0)) - 0.5) * 0.6;
	float pit = step(0.86, h2(pc + 11.0)) * (1.0 - smoothstep(0.10, 0.10 + px * 3.1, length(pq * vec2(1.0, 1.6)) / (0.5 + 0.9 * h2(pc + 17.0))));
	vec3 c = mix(dark, light_, clamp(tone, 0.0, 1.0));
	float ink = max(max(edge, joint) * 0.75, max(leaf * 0.30, pit * 0.5));
	c = mix(c, dark * 0.55, ink);
	hgt = 0.45 + (tone - 0.5) * 0.5 + grit * 0.3 - ink * 0.6;
	return c;
}

void fragment() {
	float cs = cos(turn);
	float sn = sin(turn);
	vec2 w = wp.xz - heart;
	vec2 p = vec2(w.x * cs - w.y * sn, w.x * sn + w.y * cs);
	float grit = f2(wp.xz * 2.9) * 0.62 + f2(wp.xz * 12.0 + 7.0) * 0.38;
	float hgt = 0.5;
	float px = max(length(dFdx(wp)), length(dFdy(wp))) + 0.0005;
	vec3 col = rock(p, grit, px, hgt);
	gloss = 0.0;
	if (laid == 1) {
		vec2 size = vec2(4.2, 0.42);
		float row = floor(p.y / size.y);
		vec2 q = vec2(p.x + 5.0 * h2(vec2(row, 8.0)), p.y);
		vec2 id = floor(q / size);
		vec2 d = size * 0.5 - abs(fract(q / size) - 0.5) * size;
		float grain = n2(vec2(q.x * 1.4 + h2(id) * 30.0, q.y * 17.0));
		col = mix(dark, light_, clamp(0.28 + 0.45 * h2(id) + (grain - 0.5) * 0.6, 0.0, 1.0));
		float j = 1.0 - smoothstep(0.010, 0.034, min(d.x, d.y));
		col *= 1.0 - j * 0.75;
		float peg = smoothstep(0.035, 0.025, length(vec2(abs(fract(q.x / size.x) - 0.5) * size.x - size.x * 0.5 + 0.18, (fract(q.y / size.y) - 0.5) * size.y)));
		col = mix(col, dark * 0.5, peg);
		hgt = 0.6 - j * 0.6 + grain * 0.15;
	} else if (laid == 2) {
		vec2 g = p / vec2(0.78, 0.58);
		float row = floor(g.y);
		float best = 0.0;
		vec2 idb = vec2(0.0);
		for (int k = 0; k < 2; k++) {
			float rr = row + float(k);
			vec2 q = vec2(fract(g.x + mod(rr, 2.0) * 0.5) - 0.5, g.y - rr);
			float d = length(q * vec2(1.7, 0.86) - vec2(0.0, 0.10));
			if (d < 0.95) {
				best = 0.95 - d;
				idb = vec2(floor(g.x + mod(rr, 2.0) * 0.5), rr);
			}
		}
		float t = h2(idb);
		col = mix(inlay * (0.55 + 0.7 * t), inlay2, step(0.80, t) * 0.75);
		col *= 0.45 + 0.62 * smoothstep(0.0, 0.10, best);
		col *= 0.8 + 0.35 * grit;
		hgt = 0.3 + 0.5 * smoothstep(0.0, 0.3, best);
		gloss = 0.35;
	} else if (laid == 3) {
		// a rose of the winds, worn by feet
		float r = length(p);
		float a = atan(p.y, p.x);
		float k8 = abs(fract(a / TAU * 8.0 + 0.5) - 0.5) * 2.0;
		float k4 = abs(fract(a / TAU * 4.0 + 0.5) - 0.5) * 2.0;
		float side = step(0.0, fract(a / TAU * 8.0 + 0.5) - 0.5);
		float pt4 = step(k4 * r * 0.785, (5.2 - r) * 0.20) * step(r, 5.2);
		float pt8 = step(k8 * r * 0.39, (3.6 - r) * 0.17) * step(r, 3.6);
		vec3 c1 = mix(inlay, inlay2, side);
		float ring = smoothstep(0.10, 0.07, abs(r - 5.6)) + smoothstep(0.07, 0.04, abs(r - 5.9)) + smoothstep(0.08, 0.05, abs(r - 8.4));
		float wear = smoothstep(0.25, 0.55, f2(wp.xz * 0.8 + 3.0) + 0.15);
		col = mix(col, c1 * (0.8 + 0.4 * grit), clamp(pt4 + pt8, 0.0, 1.0) * wear * 0.9);
		col = mix(col, inlay * (0.8 + 0.4 * grit), clamp(ring, 0.0, 1.0) * wear * 0.85);
	} else if (laid == 4) {
		// mats of flat-laid rope, round and round
		vec2 g = p / 3.1;
		vec2 id = floor(g);
		vec2 q = (fract(g) - 0.5) * 3.1;
		float r = length(q);
		float a = atan(q.y, q.x);
		float in_ = smoothstep(1.46, 1.42, r);
		float coil = fract(r / 0.13 - a / TAU);
		float strand = 0.5 + 0.5 * sin(a * r * 26.0 + coil * 5.0);
		vec3 c = mix(inlay2, inlay, step(0.5, mod(floor(r / 0.13 - a / TAU) / 3.0, 2.0) - 1.0 + step(0.5, h2(id)) * 0.5));
		c *= (0.45 + 0.6 * sin(coil * 3.1416)) * (0.85 + 0.2 * strand);
		col = mix(col * 0.85, c, in_);
		hgt = mix(hgt, 0.4 + 0.5 * sin(coil * 3.1416), in_);
	}
	if (dust > 0.0) {
		float g0 = dot(col, vec3(0.32, 0.50, 0.18));
		col = mix(col, vec3(g0) * vec3(0.95, 0.96, 1.02), dust * 0.82);
		float drift = smoothstep(0.30, 0.62, f2(wp.xz * 0.36 + 51.0) + (grit - 0.5) * 0.3);
		col = mix(col, vec3(0.64, 0.63, 0.65) * (0.72 + 0.42 * grit), drift * dust * 0.85);
		gloss *= 1.0 - dust;
	} else {
		// sand in the corners of everything
		float lie = f2(wp.xz * 0.40 + 51.0) + (grit - 0.5) * 0.16;
		float drift = smoothstep(0.66, 0.68 + px, lie);
		float fine_ = n2(wp.xz * 31.0);
		col = mix(col, light_ * (0.78 + 0.16 * grit + 0.14 * fine_), drift * 0.62 + smoothstep(0.56, 0.66, lie) * 0.14);
		hgt = mix(hgt, 0.55 + 0.1 * fine_, drift);
	}
	float up = smoothstep(0.5, 0.85, wn.y);
	float yb = wp.y + (n2(vec2(wp.x + wp.z, wp.y) * 0.5) - 0.5) * 1.4;
	float sb = yb * 2.3 + 1.2 * n2(vec2(yb * 1.1, 3.0));
	vec3 side_ = mix(dark * 0.8, light_ * 0.85, h2(vec2(floor(sb), 7.0)) * 0.7 + 0.3 * f2(vec2((wp.x + wp.z) * 1.3, wp.y * 2.0)));
	side_ *= 1.0 - 0.45 * line_(fract(sb), 0.06, px * 2.6);
	side_ = mix(side_, vec3(dot(side_, vec3(0.33))), dust * 0.8);
	ALBEDO = mix(side_, col, up) * COLOR.rgb;
	float h = hgt * 0.05 * up;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 g3 = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	NORMAL = normalize(abs(det) * NORMAL - g3 * smoothstep(16.0, 5.0, -VERTEX.z));
	shade_n = grit;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (shade_n - 0.5) * 0.25;
	float lit = mix(smoothstep(-0.10, 0.16, ndl), clamp(ndl, 0.0, 1.0), 0.45) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
	vec3 hv = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * pow(max(dot(NORMAL, hv), 0.0), 40.0) * gloss * ATTENUATION;
}
