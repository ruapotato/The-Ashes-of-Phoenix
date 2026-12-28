// Mount Pyre underfoot and on its cliffs, all worked out from where it is: beds of dark lava with old red ash between
// them, columns where the lava cooled slowly, scree, drifted ash, a rutted road, and - where there is heat left - cracks.
// Vertex colour: r trodden, g growing, b ash, a heat.
shader_type spatial;
//RENDER_MODE

uniform float heat = 0.35;          // how much fire is in the cracks
uniform float frost = 0.0;          // the mountain has gone cold: rime on the north sides and in the hollows
uniform float loose = 0.0;          // for boulders: no road, no growth, colour by position only
uniform vec3 tint : source_color = vec3(1.0);
uniform float hewn = 0.0;           // underground, cut by hand: beds with partings, joints, a seam of coal, the marks of the pick

varying vec3 wp;
varying vec3 wn;
varying float pn;

float hash1(float n) { return fract(sin(n * 12.9898 + 4.1) * 43758.5453); }
float hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return vnoise(p) * 0.55 + vnoise(p * 2.3 + 7.1) * 0.30 + vnoise(p * 5.1 + 3.7) * 0.15; }

// distance to the nearest edge between scattered cells, and which cell
vec2 cells(vec2 p) {
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 c = o + vec2(hash2(ip + o), hash2(ip + o + 57.0)) * 0.8 + 0.1 - fp;
			float d = length(c);
			if (d < d1) { d2 = d1; d1 = d; id = hash2(ip + o + 11.0); }
			else if (d < d2) { d2 = d; }
		}
	}
	return vec2(d2 - d1, id);
}

float line_(float d, float w, float px) {
	return (1.0 - smoothstep(w, w + px, d)) * clamp(w * 2.0 / px, 0.0, 1.0);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(wn);
	float big = fbm(wp * 0.09 + 3.0);
	float mid = fbm(wp * 0.55 + 20.0);
	float fine = fbm(wp * 2.1);
	float grit = vnoise(wp * 9.0);
	float sand_ = vnoise(wp * 23.0);
	// ---- rock: flows of lava, thick and thin, with burnt red soil between
	float y = wp.y + (big - 0.5) * 7.0 + (mid - 0.5) * 1.2;
	float k = floor(y / 4.2);
	float f = fract(y / 4.2);
	float h = hash1(k * 3.7);
	vec3 lava = mix(vec3(0.255, 0.215, 0.235), vec3(0.36, 0.30, 0.295), h);
	lava = mix(lava, vec3(0.375, 0.265, 0.225), step(0.72, hash1(k + 9.0)) * 0.7);
	// columns, in the thick ones
	float across = (abs(n.x) > abs(n.z) ? wp.z : wp.x) + sin(wp.y * 0.5) * 0.12;
	float pillars = smoothstep(0.30, 0.55, hash1(k + 17.0) + (big - 0.5) * 0.5) * (1.0 - loose);
	// tall uneven prisms, each broken off at its own height
	vec2 pr = cells(vec2(across * 0.95 + (mid - 0.5) * 0.7, wp.y * 0.16 + sin(across * 0.9) * 0.6));
	lava *= mix(1.0, (0.74 + 0.46 * pr.y) * mix(0.62, 1.0, smoothstep(0.02, 0.17, pr.x)), pillars);
	// and thin flows, one on another, in the others
	float ty = wp.y * (0.9 + 0.5 * hash1(k * 5.0)) + (fine - 0.5) * 0.45 + (mid - 0.5) * 1.6;
	lava *= mix(1.0, (0.80 + 0.34 * hash1(floor(ty) + k)) * mix(0.78, 1.0, smoothstep(0.0, 0.12, fract(ty)) * smoothstep(1.0, 0.94, fract(ty))), 1.0 - pillars);
	// where water and soot have run down
	float streak = fbm(vec3(wp.x * 0.6, wp.y * 0.05, wp.z * 0.6) + 40.0);
	lava *= mix(1.0, 0.62, smoothstep(0.54, 0.70, streak));
	vec3 red = mix(vec3(0.40, 0.235, 0.185), vec3(0.50, 0.33, 0.235), fine);
	vec3 rock = mix(lava, red, smoothstep(0.84, 0.90, f + (fine - 0.5) * 0.16) * smoothstep(1.02, 0.95, f + (mid - 0.5) * 0.1) * 0.8 * smoothstep(0.35, 0.60, fbm(wp * 0.14 + 70.0)));
	rock *= mix(0.82, 1.16, smoothstep(0.3, 0.68, fine)) * mix(0.9, 1.08, grit);
	if (hewn > 0.0) {
		float px = max(length(dFdx(wp)), length(dFdy(wp))) + 0.0005;
		float wall = 1.0 - smoothstep(0.45, 0.8, abs(n.y));
		// beds, no two the same, with a dark parting between
		float by = wp.y * 1.25 + (mid - 0.5) * 2.6 + (big - 0.5) * 3.0 + (fine - 0.5) * 0.25;
		by += 0.8 * hash1(floor(by * 0.5));
		float bk = floor(by);
		float bf = by - bk;
		float shade = hash1(bk * 7.3 + 2.0);
		vec3 bed = mix(vec3(0.215, 0.185, 0.20), vec3(0.42, 0.335, 0.30), shade);
		bed = mix(bed, vec3(0.43, 0.27, 0.21), step(0.70, hash1(bk * 3.1 + 9.0)) * 0.7);
		// one bed in five is coal: black, bright where it has broken
		float coal = step(0.80, hash1(bk * 5.7 + 5.0)) * smoothstep(0.30, 0.50, fbm(wp * 0.12 + 13.0) + 0.15);
		vec2 cl = cells(vec2((wp.x + wp.z) * 3.1, wp.y * 4.3));
		bed = mix(bed, vec3(0.050, 0.048, 0.060) * (0.7 + 1.6 * cl.y * cl.y) * mix(0.5, 1.0, smoothstep(0.02, 0.08 + px * 3.0, cl.x)), coal);
		// upright joints, two ways: each block its own shade
		vec2 j = vec2(wp.x * 0.86 + wp.z * 0.5, wp.z * 0.86 - wp.x * 0.5) / (1.1 + 0.9 * hash1(bk + 31.0)) + bk * 3.7 + (vnoise(wp * 0.9) - 0.5) * 0.35;
		vec2 jf = min(fract(j), 1.0 - fract(j)) * 1.4;
		vec2 look = abs(vec2(n.x * 0.86 + n.z * 0.5, n.z * 0.86 - n.x * 0.5));
		float jw = 0.012 + 0.03 * vnoise(wp * 1.3 + 5.0);
		float crack = max(line_(jf.x, jw, px) * smoothstep(0.90, 0.6, look.x), line_(jf.y, jw, px) * smoothstep(0.90, 0.6, look.y));
		float block = hash2(floor(j) + bk * 7.0);
		bed *= 0.84 + 0.32 * block;
		crack = max(crack, line_(bf / 1.25, 0.014 + 0.03 * vnoise(wp * 1.1), px));
		// the pick: short strokes, all slanting the way the man stood
		vec2 pk = vec2((wp.x - wp.z) * 3.4 + wp.y * 2.2, wp.y * 1.5 - (wp.x - wp.z) * 0.5 + block * 5.0);
		vec2 pc = floor(pk);
		vec2 pf = fract(pk) - 0.5;
		float ph = hash2(pc + 3.0);
		float at = pf.x + (ph - 0.5) * 0.5;
		float len_ = smoothstep(0.48, 0.38, abs(pf.y)) * step(0.45, ph) * (1.0 - coal);
		float cut = line_(abs(at), 0.05, px * 3.4) * len_;
		float lit = line_(abs(at - 0.11), 0.05, px * 3.4) * len_;
		// the roof and the floor's edge came away in flakes
		vec2 fl = cells(wp.xz * 1.15 + (fine - 0.5) * 0.4);
		vec3 flake = mix(vec3(0.20, 0.175, 0.19), vec3(0.39, 0.32, 0.29), fl.y) * mix(0.45, 1.0, smoothstep(0.015, 0.05 + px * 1.15, fl.x));
		vec3 cutrock = bed * (1.0 - 0.34 * cut * wall) * (1.0 + 0.22 * lit * wall) * (1.0 - 0.62 * crack * wall);
		cutrock = mix(flake, cutrock, wall);
		cutrock *= mix(0.86, 1.12, smoothstep(0.3, 0.68, fine)) * mix(0.92, 1.07, grit);
		rock = mix(rock, cutrock, hewn);
	}
	if (loose > 0.5 && hewn <= 0.0) {
		// boulders and crags have split: upright joints two ways and partings along the bed, every piece its own shade
		float px = max(length(dFdx(wp)), length(dFdy(wp))) + 0.0005;
		float by = wp.y * 0.8 + (mid - 0.5) * 2.4 + (fine - 0.5) * 0.3 + (wp.x - wp.z) * 0.12;
		float bk = floor(by);
		vec2 j = vec2(wp.x * 0.86 + wp.z * 0.5, wp.z * 0.86 - wp.x * 0.5) / (1.0 + 0.9 * hash1(bk + 31.0)) + bk * 3.7 + (vnoise(wp * 0.8) - 0.5) * 0.5;
		vec2 jf = min(fract(j), 1.0 - fract(j)) * 1.4;
		vec2 look = abs(vec2(n.x * 0.86 + n.z * 0.5, n.z * 0.86 - n.x * 0.5));
		float jw = 0.008 + 0.028 * vnoise(wp * 1.3 + 5.0);
		float crack = max(line_(jf.x, jw, px) * smoothstep(0.90, 0.6, look.x), line_(jf.y, jw, px) * smoothstep(0.90, 0.6, look.y));
		crack = max(crack, line_((by - bk) / 0.8, 0.010 + 0.03 * vnoise(wp * 1.1), px) * smoothstep(0.95, 0.7, abs(n.y)));
		float block = hash2(floor(j) + bk * 7.0);
		float fa = floor(vnoise(wp * vec3(1.6, 1.1, 1.6) + block * 30.0) * 4.0 + block);
		rock *= (0.86 + 0.28 * block) * (1.0 + (hash1(fa + block * 9.0) - 0.5) * 0.12);
		rock *= 1.0 - 0.60 * crack;
	}
	// ---- ground: scree lower down, ash higher up
	vec2 sc = cells(wp.xz * 2.3 + (fine - 0.5) * 0.5);
	vec3 stone = mix(vec3(0.42, 0.355, 0.335), vec3(0.27, 0.235, 0.25), sc.y) * mix(0.82, 1.15, grit);
	vec3 scree = mix(vec3(0.20, 0.165, 0.16), stone, smoothstep(0.03, 0.16, sc.x));
	vec3 soil = mix(vec3(0.335, 0.265, 0.23), vec3(0.44, 0.335, 0.265), mid) * mix(0.84, 1.12, fine);
	vec3 col = mix(soil, scree, smoothstep(0.46, 0.60, mid + (fine - 0.5) * 0.3));
	float ripple = sin(wp.x * 1.3 + wp.z * 2.9 + fbm(wp * 0.35) * 11.0) * 0.5 + 0.5;
	vec3 ash = mix(vec3(0.36, 0.335, 0.35), vec3(0.50, 0.465, 0.465), smoothstep(0.35, 0.7, big + (fine - 0.5) * 0.2)) * mix(0.88, 1.06, ripple) * mix(0.90, 1.06, grit);
	vec3 black = vec3(0.155, 0.135, 0.15) * mix(0.8, 1.35, fine);
	float patchy = smoothstep(0.42, 0.62, mid + (big - 0.5) * 0.5);
	ash = mix(ash, black, patchy * 0.85);
	float ashy = COLOR.b * smoothstep(0.25, 0.7, COLOR.b + (mid - 0.5) * 0.8);
	col = mix(col, ash, ashy);
	// moss and thin grass
	float g = COLOR.g * (1.0 - loose);
	float grow = smoothstep(0.72 - g * 0.55, 0.88 - g * 0.45, fbm(wp * 0.8 + 60.0) * 0.75 + fine * 0.25 + g * 0.10) * step(0.02, g);
	col = mix(col, mix(vec3(0.155, 0.20, 0.09), vec3(0.34, 0.36, 0.16), fine) * mix(0.85, 1.1, grit), grow * 0.9);
	// the road: packed cinders, two ruts, stones set where it would wash away
	float road = COLOR.r * (1.0 - loose);
	float laid = smoothstep(0.34, 0.62, road + (mid - 0.5) * 0.5);
	vec2 cb = cells(wp.xz * 2.9);
	vec3 packed_ = mix(vec3(0.42, 0.345, 0.30), vec3(0.52, 0.43, 0.365), big) * mix(0.86, 1.08, fine);
	vec3 cobble = mix(vec3(0.17, 0.145, 0.15), mix(vec3(0.46, 0.41, 0.39), vec3(0.33, 0.30, 0.315), cb.y), smoothstep(0.04, 0.15, cb.x));
	packed_ = mix(packed_, cobble, smoothstep(0.52, 0.62, fbm(wp * 0.22 + 31.0)) * 0.9);
	packed_ = mix(packed_, packed_ * vec3(0.80, 0.80, 0.84), COLOR.b * 0.6);
	col = mix(col, packed_, laid * 0.92);
	// close to, everything underfoot is small stuff: grit, and chips of stone sitting in it
	vec2 chip = cells(wp.xz * 6.5);
	float chips = step(0.80, chip.y) * smoothstep(0.10, 0.30, chip.x) * (1.0 - laid * 0.7) * (1.0 - grow);
	col = mix(col, mix(vec3(0.24, 0.20, 0.205), vec3(0.52, 0.46, 0.43), hash1(chip.y * 91.0)), chips * 0.75);
	col *= mix(0.88, 1.10, sand_);
	// ---- steep or not
	float flat_ = smoothstep(0.55, 0.80, n.y + (fine - 0.5) * 0.22);
	flat_ = mix(flat_, smoothstep(0.75, 0.95, n.y) * 0.4, loose);
	col = mix(rock, col, flat_);
	// dust along the foot of every bed
	col = mix(col, vec3(0.44, 0.40, 0.40), (1.0 - flat_) * smoothstep(0.62, 0.80, n.y + (grit - 0.5) * 0.2 + 0.12) * 0.35);
	// ---- rime
	float cold = frost * smoothstep(0.60, 0.70, fbm(wp * 1.1 + 8.0) * 0.52 + grit * 0.10 + big * 0.2 + n.y * 0.22 - n.z * 0.05) * smoothstep(18.0, 38.0, wp.y) * (1.0 - smoothstep(54.0, 66.0, wp.y));
	col = mix(col, vec3(0.74, 0.80, 0.88) * mix(0.86, 1.05, grit), cold * 0.55 * (1.0 - laid * 0.8));
	// (the colours above are as the eye has them)
	ALBEDO = pow(col, vec3(1.75)) * vec3(1.0, 0.95, 0.92) * tint * (1.0 - smoothstep(0.1, -0.8, n.y) * 0.3);
	// ---- cracks
	float hot = COLOR.a * heat * (1.0 - loose) * smoothstep(0.62, 0.82, n.y);
	if (hot > 0.01) {
		vec2 cr = cells(wp.xz * 0.52 + (vec2(vnoise(wp * 1.3), vnoise(wp * 1.3 + 19.0)) - 0.5) * 0.7);
		float open = smoothstep(0.50, 0.72, fbm(wp * 0.16 + 44.0) + COLOR.a * 0.24);
		float line = smoothstep(0.075, 0.012, cr.x) * open;
		float glow = smoothstep(0.30, 0.0, cr.x) * open;
		float beat = 0.72 + 0.28 * sin(TIME * 1.1 + cr.y * 20.0 + wp.x * 0.3);
		ALBEDO = mix(ALBEDO, vec3(0.05, 0.03, 0.03), glow * 0.65 * min(1.0, hot * 1.5));
		EMISSION = (vec3(2.6, 0.75, 0.10) * line + vec3(0.42, 0.075, 0.01) * glow * glow) * hot * beat;
	}
	pn = fine;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (pn - 0.5) * 0.4;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(-0.16, 0.24, ndl) * ATTENUATION;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * vec3(1.0, 0.8, 0.7) * fres * 0.10 * ATTENUATION;
}
