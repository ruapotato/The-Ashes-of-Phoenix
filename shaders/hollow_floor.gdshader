// Floors remembered in ash. They were drawn from underneath: the pattern is there, but it swims. Colour comes back to
// them the same way it comes back to the walls.
shader_type spatial;

uniform vec3 ash_dark : source_color = vec3(0.13, 0.135, 0.15);
uniform vec3 ash_light : source_color = vec3(0.50, 0.50, 0.525);
uniform vec3 dark : source_color = vec3(0.15, 0.13, 0.13);
uniform vec3 light_ : source_color = vec3(0.52, 0.47, 0.43);
uniform vec3 inlay : source_color = vec3(0.7, 0.6, 0.4);
uniform int laid = 0;       // 0 flags 1 chequer 2 boards 3 rings of tile about `heart` 4 trodden earth 5 still black glass 6 woven straw
uniform vec2 heart = vec2(0.0);
uniform vec3 heart_at = vec3(0.0);
uniform float spread = -10.0;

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
	float life = smoothstep(0.0, 4.5, spread - distance(wp, heart_at));
	float wrong = 1.0 - life;
	vec2 p = wp.xz - heart;
	p += (vec2(n2(p * 0.45), n2(p * 0.45 + 9.0)) - 0.5) * (0.12 + 1.6 * wrong);
	float grit = f2(wp.xz * 2.7);
	vec2 id;
	float joint = 0.0;
	float tint = 0.5;
	vec3 col;
	gloss = 0.0;
	if (laid == 1) {
		vec2 d = cellof(p, vec2(0.95), 0.0, id);
		joint = 1.0 - smoothstep(0.012, 0.035, min(d.x, d.y));
		tint = 0.25 + 0.5 * mod(id.x + id.y, 2.0) + 0.25 * h2(id);
		col = mix(mix(dark, light_, 0.4 + 0.5 * h2(id)), inlay, mod(id.x + id.y, 2.0));
		gloss = 0.3;
	} else if (laid == 2) {
		vec2 d = cellof(p, vec2(3.4, 0.34), 0.37, id);
		joint = 1.0 - smoothstep(0.008, 0.030, min(d.x, d.y));
		tint = h2(id);
		float grain = n2(vec2(p.x * 1.6 + tint * 30.0, p.y * 16.0));
		col = mix(dark, light_, clamp(0.25 + 0.55 * tint + (grain - 0.5) * 0.6, 0.0, 1.0));
	} else if (laid == 3) {
		float r = length(p);
		float ring = floor(r / 0.75);
		float n = max(6.0, floor(ring * 6.0));
		float seg = atan(p.y, p.x) / TAU * n + mod(ring, 2.0) * 0.5;
		vec2 f = vec2(fract(r / 0.75), fract(seg));
		float wid = max(r, 0.3) * TAU / n;
		joint = 1.0 - smoothstep(0.012, 0.04, min(min(f.x, 1.0 - f.x) * 0.75, min(f.y, 1.0 - f.y) * wid));
		tint = h2(vec2(ring, floor(seg)));
		float odd = step(0.5, mod(ring, 3.0) - 1.0);
		col = mix(mix(dark, light_, 0.35 + 0.55 * tint), inlay * (0.7 + 0.5 * tint), odd);
		tint = mix(tint, 0.1, odd * 0.7);
		gloss = 0.2;
	} else if (laid == 4) {
		float lump = f2(wp.xz * 0.8 + 3.0);
		tint = lump;
		col = mix(dark, light_, clamp(lump * 1.2 - 0.1, 0.0, 1.0));
		col = mix(col, inlay, smoothstep(0.55, 0.72, f2(wp.xz * 0.35 + 20.0)) * 0.7);
	} else if (laid == 5) {
		tint = 0.05 + 0.25 * smoothstep(0.42, 0.6, f2(wp.xz * 0.5));
		col = mix(dark, light_, tint);
		float r = length(p);
		joint = 0.6 * smoothstep(0.05, 0.02, abs(fract(r / 2.4) - 0.5) * 2.4);
		gloss = 1.0;
	} else if (laid == 6) {
		float r = length(p);
		float a = atan(p.y, p.x);
		float st = fract(r * 3.1 + 0.5 * n2(vec2(a * 9.0, r)) + a * 0.7);
		tint = h2(vec2(floor(r * 3.1 + a * 0.7), floor(a * 5.0)));
		joint = smoothstep(0.35, 0.5, abs(st - 0.5));
		col = mix(dark, light_, 0.3 + 0.6 * tint);
		col = mix(col, inlay, 0.5 * step(0.9, tint));
	} else {
		vec2 d = cellof(p, vec2(1.75, 1.15), 0.5, id);
		joint = 1.0 - smoothstep(0.02, 0.06, min(d.x, d.y));
		tint = h2(id);
		col = mix(dark, light_, 0.30 + 0.55 * tint);
	}
	col *= 0.74 + 0.52 * grit;
	col = mix(col, dark * 0.3, joint * 0.8);
	vec3 g = mix(ash_dark, ash_light, clamp(0.28 + 0.42 * tint + (grit - 0.5) * 0.7, 0.0, 1.0));
	g = mix(g, ash_dark * 0.5, joint * 0.55);
	if (laid == 5) {
		g = mix(vec3(0.012, 0.014, 0.020), vec3(0.10, 0.105, 0.12), tint * 1.4 + joint * 0.5);
	}
	// where it has drifted
	float drift = smoothstep(0.50, 0.72, f2(wp.xz * 0.42 + 51.0) + (grit - 0.5) * 0.25) * (laid == 5 ? 0.25 : 0.85);
	g = mix(g, ash_light * (0.95 + 0.4 * grit), drift * 0.7);
	col = mix(col, vec3(0.50, 0.47, 0.46) * (0.75 + 0.4 * grit), drift * 0.35);
	gloss *= 1.0 - drift;
	col = mix(g, col, life);
	float up = smoothstep(0.5, 0.85, wn.y);
	// the broken edge of it: lumps of stone, with ash caked over some of them
	vec2 rim = vec2(abs(wn.x) > abs(wn.z) ? wp.z : wp.x, wp.y);
	float lump = f2(rim * vec2(1.5, 2.1) + 13.0);
	float crust = smoothstep(0.50, 0.55, f2(rim * vec2(0.9, 1.3) + 40.0));
	vec3 side = mix(ash_dark, ash_light, mix(0.10 + 0.55 * lump, 0.52, crust) + 0.10 * (n2(rim * 9.0) - 0.5));
	side *= 1.0 - 0.5 * smoothstep(0.035, 0.0, abs(lump - 0.48)) * (1.0 - crust);
	ALBEDO = mix(side, col, up) * COLOR.rgb;
	float brim = exp(-pow((spread - distance(wp, heart_at) - 1.4) * 1.3, 2.0));
	EMISSION = vec3(1.0, 0.55, 0.20) * brim * 0.9;
	shade_n = grit;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (shade_n - 0.5) * 0.3;
	float lit = mix(smoothstep(-0.08, 0.14, ndl), clamp(ndl, 0.0, 1.0), 0.4) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
	vec3 hv = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * pow(max(dot(NORMAL, hv), 0.0), 60.0) * gloss * ATTENUATION;
}
