// The ground of the open country: turf drawn in tufts, rock with beds and cracks in it, trodden earth, and a ragged lip of
// turf where one gives way to the other. (World positions; UV2 = how much rock, how much bare earth: Field._chunk_arrays.)
shader_type spatial;

uniform vec3 meadow : source_color = vec3(0.40, 0.57, 0.19);
uniform vec3 stone : source_color = vec3(0.55, 0.50, 0.45);
uniform vec3 tawny : source_color = vec3(0.70, 0.55, 0.40);
uniform vec3 burnt : source_color = vec3(0.36, 0.31, 0.30);

varying vec3 wp;
varying vec3 wn;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec2 hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// Tufts: each a little fan of three strokes. Returns (how much of a stroke is here, its own shade).
vec2 tufts(vec2 p) {
	vec2 best = vec2(0.0, 0.5);
	vec2 c0 = floor(p);
	for (int j = 0; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = c0 + vec2(float(i), float(j));
			vec2 h = hash2(c);
			vec2 d = p - c - vec2(0.2 + 0.6 * h.x, 0.1 + 0.4 * h.y);
			float up = -d.y / 0.85;                      // strokes stand toward -z, longer than wide
			if (up < 0.0 || up > 1.0) {
				continue;
			}
			for (int k = -1; k <= 1; k++) {
				float lean = (float(k) * 0.34 + (h.x - 0.5) * 0.3) * up * (0.6 + up * 0.5);
				float w = 0.085 * (1.0 - up * 0.9);
				float s = smoothstep(w, w * 0.4, abs(d.x - lean));
				if (s > best.x) {
					best = vec2(s, 0.35 + 0.65 * up * (0.6 + 0.4 * h.y));
				}
			}
		}
	}
	return best;
}

// Rock seen along one axis: beds of uneven height, joints down through them. Returns (shade, line).
vec2 face(vec2 p) {
	p.y += noise(p * 0.21) * 2.6 + noise(p * 0.9) * 0.35;
	float y = p.y * 0.62;
	float bed = floor(y);
	float thick = 0.25 + 0.5 * hash(vec2(bed, 3.0));
	float f = fract(y);
	float sub = bed * 2.0 + step(thick, f);
	float edge = min(min(f, 1.0 - f), abs(f - thick)) / 0.62;
	float x = p.x * (0.34 + 0.30 * hash(vec2(sub, 7.0))) + hash(vec2(sub, 1.0)) * 9.0 + noise(p * 0.7) * 0.5;
	float block = floor(x);
	float fx = fract(x);
	float joint = min(fx, 1.0 - fx) / 0.45;
	float shade = 0.80 + 0.34 * hash(vec2(block, sub));
	float line = max(smoothstep(0.13, 0.03, edge), smoothstep(0.10, 0.02, joint) * 0.8);
	return vec2(shade, line * step(0.22, noise(p * 0.8 + 5.0)));
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = NORMAL;
}

void fragment() {
	vec3 n = normalize(wn);
	float far = length(VERTEX);
	float near = 1.0 - smoothstep(16.0, 44.0, far);
	float mid = 1.0 - smoothstep(60.0, 170.0, far);
	float rock_w = UV2.x;
	float bare = clamp(UV2.y, 0.0, 1.0);
	float ragged = noise(wp.xz * 0.55) * 0.55 + noise(wp.xz * 1.7 + 9.0) * 0.30 + noise(wp.xz * 5.1) * 0.15;

	// ---- turf
	vec3 turf = mix(COLOR.rgb, meadow, clamp(rock_w * 1.4, 0.0, 0.85));
	float broad = noise(wp.xz * 0.11 + 40.0);
	turf *= 0.90 + 0.20 * broad;
	float clumps = noise(wp.xz * 0.85) * 0.6 + noise(wp.xz * 2.3 + 3.0) * 0.4;
	turf *= mix(1.0, 0.80 + 0.36 * smoothstep(0.32, 0.66, clumps), mid);
	if (near > 0.0) {
		vec2 a = tufts(wp.xz * 3.6 + vec2(noise(wp.xz) * 0.4, 0.0));
		vec2 b = tufts(wp.xz * 2.1 + 17.0);
		vec3 drawn = turf * 0.86;
		drawn = mix(drawn, turf * (0.82 + 0.34 * b.y), b.x);
		drawn = mix(drawn, turf * (0.90 + 0.34 * a.y) * vec3(1.03, 1.01, 0.90), a.x);
		turf = mix(turf, drawn, near * (1.0 - bare * 0.8));
	}

	// ---- trodden earth: small stones pressed into it
	vec3 earth = COLOR.rgb * (0.90 + 0.20 * noise(wp.xz * 1.3));
	if (near > 0.0) {
		vec2 g = wp.xz * 2.6;
		vec2 id = floor(g);
		vec2 h = hash2(id);
		float peb = length((fract(g) - 0.25 - 0.5 * h) * vec2(1.0, 1.3)) - (0.06 + 0.12 * h.x);
		peb = mix(1.0, peb, step(0.55, hash(id + 4.0)));
		earth = mix(earth, earth * (h.y > 0.5 ? 1.28 : 0.80), smoothstep(0.02, -0.01, peb) * near);
		earth *= 1.0 - 0.30 * near * smoothstep(0.03, 0.0, abs(peb - 0.01));
	}
	float earth_w = smoothstep(0.38, 0.60, bare + (ragged - 0.5) * 0.55);
	vec3 col = mix(turf, earth, earth_w);

	// ---- rock
	float r = rock_w + (ragged - 0.5) * 0.75;
	float rw = smoothstep(0.44, 0.54, r);
	if (rw > 0.0 || r > 0.30) {
		float sand = smoothstep(480.0, 520.0, wp.x - wp.z) * smoothstep(140.0, 165.0, wp.x);
		vec3 base = mix(stone, tawny, sand * 0.75);
		float ash = smoothstep(0.35, 0.12, max(COLOR.r, COLOR.g)) * bare;
		base = mix(base, burnt, ash);
		vec3 an = abs(n);
		vec2 fa = an.x > an.z ? face(wp.zy) : face(wp.xy + 31.0);
		vec2 top = vec2(0.92 + 0.26 * noise(wp.xz * 1.6), 0.0);
		vec2 use = mix(fa, top, smoothstep(0.80, 0.93, n.y));
		vec3 rock = base * mix(1.0, use.x, mid * 0.9 + 0.1);
		rock *= 1.0 - 0.45 * use.y * mid;
		rock *= 0.92 + 0.16 * noise(wp.xz * 0.23 + wp.y * 0.4);
		// streaks where water has run down it, and lichen on what faces the sky
		rock *= 1.0 - 0.16 * mid * smoothstep(0.55, 0.80, noise(vec2((wp.x + wp.z) * 1.1, wp.y * 0.10)));
		rock = mix(rock, mix(rock, turf, 0.55), smoothstep(0.55, 0.75, noise(wp.xz * 0.9 + 12.0)) * smoothstep(0.62, 0.86, n.y) * 0.7);
		// the turf ends in a lip, with its own shadow under it
		float lip = smoothstep(0.44, 0.50, r) * (1.0 - smoothstep(0.52, 0.66, r));
		rock *= 1.0 - 0.42 * lip * mid;
		col = mix(col * (1.0 - 0.10 * smoothstep(0.34, 0.46, r) * mid), rock, rw);
	}
	// ---- far off, where the small patterns are gone: ribs and gullies down whatever is steep, and a hint of its beds,
	// so that the hills round the rim are hills and not smooth lumps
	float steep_far = smoothstep(80.0, 190.0, far) * smoothstep(0.975, 0.86, n.y);
	if (steep_far > 0.0) {
		vec3 an2 = abs(n);
		vec2 q = an2.x > an2.z ? wp.zy : wp.xy + 31.0;
		q.x += (noise(q * 0.035) - 0.5) * 26.0;          // they wander on the way down
		float rib = noise(vec2(q.x * 0.075, q.y * 0.014));
		float gully = noise(vec2(q.x * 0.21 + 5.0, q.y * 0.035));
		float by = wp.y * 0.16 + noise(wp.xz * 0.03) * 2.2 + (wp.x + wp.z) * 0.012;
		float bedline = smoothstep(0.0, 0.2, fract(by)) * smoothstep(0.45, 0.65, noise(vec2(q.x * 0.03, floor(by) * 3.7)));
		// each rib has a lit side and a side in shade, and here and there a gully is a line
		float relief = mix(0.80, 1.06, smoothstep(0.34, 0.62, rib)) * mix(1.0, 0.86 + 0.20 * hash(vec2(floor(by), 5.0)), bedline * 0.6);
		relief *= 1.0 - 0.24 * smoothstep(0.045, 0.01, abs(gully - 0.5)) * smoothstep(0.35, 0.6, noise(wp.xz * 0.02 + 11.0));
		col *= mix(1.0, relief, steep_far);
	}
	ALBEDO = col;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(-0.35, 0.35, ndl) * ATTENUATION;
}
