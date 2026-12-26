// The floors: flags, tiles, boards or slate, by wing - cracked, charred in great blots, and drifted with ash.
shader_type spatial;

uniform vec3 dark : source_color = vec3(0.15, 0.13, 0.13);
uniform vec3 light_ : source_color = vec3(0.52, 0.47, 0.43);
uniform vec3 inlay : source_color = vec3(0.7, 0.6, 0.4);
uniform vec3 ember : source_color = vec3(1.0, 0.36, 0.07);
uniform int laid = 0;            // 0 flags, 1 chequered tiles, 2 boards, 3 herringbone, 4 a mosaic about `heart`
uniform float char_ = 0.5;
uniform float ash = 0.4;
uniform float ember_amount = 0.3;
uniform vec2 heart = vec2(0.0);
uniform float turn = 0.0;

varying vec3 wp;
varying vec3 wn;
varying float shade_n;
varying float gloss;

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
	return n2(p) * 0.55 + n2(p * 2.1 + 5.3) * 0.30 + n2(p * 4.3 + 9.1) * 0.15;
}

// how far (in metres) a point is from the nearest crack: a jagged line, never a blob
float ck_n(vec2 p) {
	return n2(p) * 0.66 + n2(p * 2.3 + 6.1) * 0.34;
}
float crack_at(vec2 p, float scale) {
	p += (vec2(n2(p * 3.1), n2(p * 3.1 + 40.0)) - 0.5) * 0.34;
	p += (vec2(n2(p * 9.0), n2(p * 9.0 + 17.0)) - 0.5) * 0.07;
	vec2 q = p * scale;
	float v = ck_n(q) - 0.5;
	vec2 g = vec2(ck_n(q + vec2(0.05, 0.0)) - 0.5 - v, ck_n(q + vec2(0.0, 0.05)) - 0.5 - v) / 0.05;
	return abs(v) / max(length(g), 0.35) / scale;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

vec2 cellof(vec2 p, vec2 size, float stag, out vec2 id) {
	float row = floor(p.y / size.y);
	p.x += mod(row, 2.0) * stag * size.x + 0.3 * h2(vec2(row, 8.0)) * size.x * step(0.01, stag);
	id = floor(p / size);
	return size * 0.5 - abs(fract(p / size) - 0.5) * size;
}

void fragment() {
	float cs = cos(turn);
	float sn = sin(turn);
	vec2 w = wp.xz - heart;
	vec2 p = vec2(w.x * cs - w.y * sn, w.x * sn + w.y * cs);
	p += (vec2(n2(p * 0.45), n2(p * 0.45 + 9.0)) - 0.5) * 0.35;          // nothing here is straight any more
	float grit = f2(wp.xz * 2.7);
	vec2 id;
	float joint;
	float tint;
	vec3 col;
	gloss = 0.0;
	if (laid == 1) {
		vec2 d = cellof(p, vec2(0.85), 0.0, id);
		joint = 1.0 - smoothstep(0.012, 0.035, min(d.x, d.y));
		tint = h2(id);
		col = mix(dark, light_, 0.45 + 0.5 * tint);
		col = mix(col, inlay * (0.75 + 0.35 * tint), mod(id.x + id.y, 2.0));
		gloss = 0.35;
	} else if (laid == 2) {
		vec2 d = cellof(p, vec2(3.4, 0.34), 0.37, id);
		joint = 1.0 - smoothstep(0.008, 0.030, min(d.x, d.y));
		tint = h2(id);
		float grain = n2(vec2(p.x * 1.6 + tint * 30.0, p.y * 16.0));
		col = mix(dark, light_, clamp(0.25 + 0.55 * tint + (grain - 0.5) * 0.6, 0.0, 1.0));
	} else if (laid == 3) {
		// herringbone
		vec2 q = p / 0.42;
		vec2 c = floor(q);
		float k = mod(c.x + c.y, 4.0);
		vec2 f = fract(q);
		float a = 1.0;
		if (k < 1.0) { a = min(min(f.y, 1.0 - f.y), f.x); }
		else if (k < 2.0) { a = min(min(f.y, 1.0 - f.y), 1.0 - f.x); }
		else if (k < 3.0) { a = min(min(f.x, 1.0 - f.x), f.y); }
		else { a = min(min(f.x, 1.0 - f.x), 1.0 - f.y); }
		joint = 1.0 - smoothstep(0.02, 0.08, a);
		tint = h2(k < 2.0 ? vec2(c.x - k, c.y) : vec2(c.x, c.y - (k - 2.0)));
		col = mix(dark, light_, 0.25 + 0.6 * tint);
		col = mix(col, inlay, 0.35 * step(0.86, tint));
	} else if (laid == 4) {
		float r = length(p);
		float a = atan(p.y, p.x);
		float ring = floor(r / 0.62);
		float n = max(6.0, floor(ring * 6.0));
		float seg = a / TAU * n + mod(ring, 2.0) * 0.5;
		vec2 f = vec2(fract(r / 0.62), fract(seg));
		float wid = max(r, 0.3) * TAU / n;
		float e = min(min(f.x, 1.0 - f.x) * 0.62, min(f.y, 1.0 - f.y) * wid);
		joint = 1.0 - smoothstep(0.012, 0.035, e);
		tint = h2(vec2(ring, floor(seg)));
		col = mix(dark, light_, 0.35 + 0.55 * tint);
		col = mix(col, inlay * (0.7 + 0.5 * tint), step(0.5, mod(ring, 3.0) - 1.0));
		gloss = 0.25;
	} else {
		vec2 d = cellof(p, vec2(1.75, 1.15), 0.5, id);
		joint = 1.0 - smoothstep(0.02, 0.06, min(d.x, d.y));
		tint = h2(id);
		col = mix(dark, light_, 0.30 + 0.55 * tint);
	}
	col *= 0.72 + 0.56 * grit;
	col = mix(col, dark * 0.3, joint * 0.8);
	// long cracks, some of them still alight
	float ck = crack_at(wp.xz + 19.0, 0.30);
	float crack = 1.0 - smoothstep(0.010, 0.028, ck);
	float live = smoothstep(0.48, 0.66, n2(wp.xz * 0.22 + 5.0)) * smoothstep(0.28, 0.52, n2(wp.xz * 0.9 + 2.0));
	col = mix(col, dark * 0.2, crack * 0.7);
	// burnt patches, and ash that has drifted since
	float burn = smoothstep(0.50, 0.66, f2(wp.xz * 0.30 + 27.0)) * char_;
	col = mix(col, vec3(0.045, 0.035, 0.035) + 0.05 * grit, burn * 0.85);
	float drift = smoothstep(0.50, 0.72, f2(wp.xz * 0.42 + 51.0) + (grit - 0.5) * 0.25) * ash;
	col = mix(col, vec3(0.56, 0.53, 0.53) * (0.75 + 0.4 * grit), drift * 0.8);
	gloss *= (1.0 - burn) * (1.0 - drift) * (1.0 - joint);
	float up = smoothstep(0.5, 0.85, wn.y);
	vec3 side = mix(dark * 0.55, light_ * 0.62, f2(vec2((wp.x + wp.z) * 1.6, wp.y * 2.2)));
	ALBEDO = mix(side, col, up) * COLOR.rgb;
	EMISSION = ember * (crack * 1.7 + 0.25 * exp(-ck * 10.0)) * live * ember_amount * up * (0.65 + 0.35 * sin(TIME * 0.9 + wp.x + wp.z));
	shade_n = grit;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (shade_n - 0.5) * 0.3;
	float lit = mix(smoothstep(-0.08, 0.14, ndl), clamp(ndl, 0.0, 1.0), 0.4) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
	vec3 hv = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * pow(max(dot(NORMAL, hv), 0.0), 40.0) * gloss * ATTENUATION;
}
