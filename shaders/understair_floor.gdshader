// The floors of the Under-Stair: cobbles, grave-slabs, brick, boards, earth, tile - worn hollow along the way people walked.
shader_type spatial;

uniform vec3 dark : source_color = vec3(0.15, 0.13, 0.13);
uniform vec3 light_ : source_color = vec3(0.52, 0.47, 0.43);
uniform vec3 inlay : source_color = vec3(0.7, 0.6, 0.4);
uniform vec3 moss : source_color = vec3(0.16, 0.30, 0.18);
uniform int laid = 0;            // 0 flags, 1 cobbles, 2 grave-slabs, 3 brick, 4 earth, 5 tile, 6 boards
uniform float damp = 0.3;
uniform float dust = 0.3;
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
	p += (vec2(n2(p * 0.45), n2(p * 0.45 + 9.0)) - 0.5) * 0.25;
	float grit = f2(wp.xz * 2.7);
	vec2 id;
	float joint = 0.0;
	float tint;
	vec3 col;
	gloss = 0.0;
	if (laid == 1) {
		// cobbles: the nearest of a jittered grid of round heads
		vec2 q = p / 0.36;
		vec2 b = floor(q);
		float d1 = 9.0;
		float d2 = 9.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 c = b + vec2(float(x), float(y));
				vec2 o = c + 0.5 + (vec2(h2(c), h2(c + 40.0)) - 0.5) * 0.55 - q;
				float d = dot(o, o);
				if (d < d1) { d2 = d1; d1 = d; id = c; } else if (d < d2) { d2 = d; }
			}
		}
		float e = sqrt(d2) - sqrt(d1);
		joint = 1.0 - smoothstep(0.05, 0.22, e);
		tint = h2(id);
		col = mix(dark, light_, 0.25 + 0.6 * tint) * (1.05 - 0.55 * sqrt(d1));
		col = mix(col, inlay * 0.8, step(0.93, tint) * 0.6);
		gloss = 0.25;
	} else if (laid == 2) {
		// long slabs with a border cut in them, and a line or two that used to be a name
		vec2 d = cellof(p, vec2(1.25, 2.3), 0.0, id);
		float e = min(d.x, d.y);
		joint = 1.0 - smoothstep(0.02, 0.05, e);
		tint = h2(id);
		col = mix(dark, light_, 0.35 + 0.5 * tint);
		col = mix(col, inlay * 0.75, smoothstep(0.022, 0.010, abs(e - 0.14)) * step(0.3, tint) * 0.7);
		vec2 f = fract(p / vec2(1.25, 2.3)) * vec2(1.25, 2.3);
		float ln = smoothstep(0.022, 0.012, abs(fract(f.y / 0.17) - 0.5) * 0.17) * step(0.75, f.y) * step(f.y, 1.45) * step(0.36, f.x) * step(f.x, 0.70 + 0.28 * h2(id + floor(f.y / 0.17)));
		col = mix(col, dark * 0.6, ln * step(0.45, tint) * smoothstep(0.4, 0.6, n2(p * 1.3)));
	} else if (laid == 3) {
		vec2 d = cellof(p, vec2(0.52, 0.25), 0.5, id);
		joint = 1.0 - smoothstep(0.010, 0.030, min(d.x, d.y));
		tint = h2(id);
		col = mix(dark, light_, 0.2 + 0.7 * tint);
		col = mix(col, inlay, step(0.94, tint) * 0.5);
	} else if (laid == 4) {
		tint = f2(wp.xz * 0.6);
		col = mix(dark, light_, clamp(0.1 + 0.9 * tint + (grit - 0.5) * 0.7, 0.0, 1.0));
		float peb = smoothstep(0.80, 0.90, n2(wp.xz * 9.0)) * smoothstep(0.45, 0.6, n2(wp.xz * 0.8 + 4.0));
		col = mix(col, inlay * (0.35 + 0.4 * grit), peb * 0.6);
		// trodden leaf and root, in long streaks
		float st = smoothstep(0.66, 0.80, n2(vec2(p.x * 1.1 + 0.8 * n2(p), p.y * 7.0)));
		col = mix(col, mix(dark, inlay, 0.22), st * 0.5);
	} else if (laid == 5) {
		vec2 d = cellof(p, vec2(0.72), 0.0, id);
		joint = 1.0 - smoothstep(0.010, 0.030, min(d.x, d.y));
		tint = h2(id);
		col = mix(mix(dark, light_, 0.5 + 0.4 * tint), inlay * (0.75 + 0.35 * tint), mod(id.x + id.y, 2.0) * 0.85);
		gloss = 0.5;
	} else if (laid == 6) {
		vec2 d = cellof(p, vec2(3.1, 0.30), 0.37, id);
		joint = 1.0 - smoothstep(0.008, 0.028, min(d.x, d.y));
		tint = h2(id);
		col = mix(dark, light_, clamp(0.25 + 0.55 * tint + (n2(vec2(p.x * 1.6 + tint * 30.0, p.y * 16.0)) - 0.5) * 0.6, 0.0, 1.0));
	} else {
		vec2 d = cellof(p, vec2(1.55, 1.05), 0.5, id);
		joint = 1.0 - smoothstep(0.02, 0.06, min(d.x, d.y));
		tint = h2(id);
		col = mix(dark, light_, 0.28 + 0.55 * tint);
	}
	col *= 0.72 + 0.56 * grit;
	col = mix(col, dark * 0.3, joint * 0.8);
	float wet = smoothstep(0.52, 0.70, f2(wp.xz * 0.27 + 27.0)) * damp;
	col = mix(col, moss * (0.4 + 0.7 * grit), max(wet * 0.6, joint * damp * 0.7));
	gloss = max(gloss * (1.0 - joint), wet * 0.5);
	float drift = smoothstep(0.52, 0.74, f2(wp.xz * 0.42 + 51.0) + (grit - 0.5) * 0.25) * dust;
	col = mix(col, vec3(0.50, 0.49, 0.52) * (0.75 + 0.4 * grit), drift * 0.7);
	float up = smoothstep(0.5, 0.85, wn.y);
	vec3 side = mix(dark * 0.55, light_ * 0.62, f2(vec2((wp.x + wp.z) * 1.6, wp.y * 2.2)));
	ALBEDO = mix(side, col, up) * COLOR.rgb;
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
