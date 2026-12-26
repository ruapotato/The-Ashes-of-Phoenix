// The walls of a city under a city: rubble, brick, knuckle-bones laid like cobbles, old house-fronts, wet tile, earth.
// Over any of them, by the hundred, small arched lamp-niches, each with a flame in it that somebody meant to put out.
// UV is in metres: along the wall, and up it.
shader_type spatial;

uniform vec3 dark : source_color = vec3(0.14, 0.12, 0.13);
uniform vec3 light_ : source_color = vec3(0.50, 0.45, 0.42);
uniform vec3 trim : source_color = vec3(0.7, 0.6, 0.4);
uniform vec3 moss : source_color = vec3(0.16, 0.30, 0.18);
uniform vec3 lamp : source_color = vec3(1.0, 0.72, 0.34);
uniform int skin = 0;             // 0 rubble, 1 brick, 2 knuckle-bones, 3 house-fronts, 4 earth and roots, 5 wet tile
uniform float damp = 0.4;
uniform float niches = 0.0;       // how many of the places for a niche have one
uniform float niche_low = 2.2;
uniform float alight = 1.0;       // how many of them still burn
uniform float bump = 0.6;

varying vec2 uvm;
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
// x: height of the face, y: how deep in a joint, z: the tint of this block
vec3 courses(vec2 p, vec2 size, float joint) {
	float row = floor(p.y / size.y);
	p.x += (mod(row, 2.0) * 0.5 + 0.35 * h2(vec2(row, 3.0))) * size.x;
	vec2 c = floor(p / size);
	vec2 q = abs(fract(p / size) - 0.5) * size;
	vec2 d = size * 0.5 - q;
	float e = min(d.x, d.y);
	return vec3(smoothstep(0.0, joint * 3.5, e) * (0.8 + 0.2 * h2(c + 9.0)), 1.0 - smoothstep(joint * 0.4, joint, e), h2(c));
}

void vertex() {
	uvm = UV;
}

void fragment() {
	vec2 p = uvm;
	p.y += (n2(vec2(p.x * 0.33, 1.0)) - 0.5) * 0.30 + (n2(p * vec2(0.9, 0.5)) - 0.5) * 0.12;
	p.x += (n2(p * vec2(0.4, 0.8) + 7.0) - 0.5) * 0.16;
	float grit = f2(uvm * 3.1);
	float broad = f2(uvm * 0.33 + 2.0);
	vec3 col;
	float hgt;
	float joint = 0.0;
	gloss = 0.0;
	if (skin == 1) {
		vec3 t = courses(p, vec2(0.46, 0.16), 0.020);
		float arch = smoothstep(0.10, 0.04, abs(fract(uvm.y / 2.6) - 0.5) * 2.6);          // a course set on end, now and then
		col = mix(dark, light_, clamp(0.12 + 0.70 * t.z + (broad - 0.5) * 0.8, 0.0, 1.0)) * (0.75 + 0.5 * grit);
		col = mix(col, trim * (0.6 + 0.5 * h2(vec2(floor(uvm.x / 0.17), 2.0))), arch * 0.6);
		hgt = 0.3 + t.x * 0.4;
		joint = t.y;
	} else if (skin == 2) {
		// knuckle-ends in rows, with a course of flat stone to keep them tidy
		float band = fract(uvm.y / 1.9);
		vec2 q = p / 0.17;
		q.x += mod(floor(q.y), 2.0) * 0.5;
		vec2 c = floor(q);
		vec2 f = fract(q) - 0.5;
		f.x += (h2(c) - 0.5) * 0.2;
		float r = length(f * vec2(1.0, 1.08));
		float cleft = smoothstep(0.10, 0.02, abs(f.x + 0.3 * f.y * (h2(c + 3.0) - 0.5))) * smoothstep(0.05, -0.25, f.y);
		float ball = sqrt(max(0.0, 1.0 - r * r * 4.4));
		col = mix(dark * 0.6, mix(light_, trim, h2(c + 7.0) * 0.5) * (0.70 + 0.45 * grit), smoothstep(0.0, 0.45, ball));
		col *= 1.0 - 0.45 * cleft;
		hgt = ball * 0.85 - cleft * 0.2;
		vec3 s = courses(p, vec2(1.3, 0.6), 0.04);
		float flat_ = smoothstep(0.80, 0.815, band);
		col = mix(col, mix(dark, light_, 0.45 + 0.35 * s.z) * (0.75 + 0.45 * grit), flat_);
		hgt = mix(hgt, 0.9, flat_);
	} else if (skin == 3) {
		// limewash over brick between posts, as it was when this was out of doors
		vec3 t = courses(p, vec2(0.46, 0.17), 0.020);
		vec3 brick = mix(dark, vec3(0.55, 0.24, 0.16), 0.35 + 0.6 * t.z);
		float wash = smoothstep(0.40, 0.46, f2(uvm * vec2(0.7, 0.5) + floor(uvm.x / 5.2) * 7.0));
		float hue = h2(vec2(floor(uvm.x / 5.2), 5.0));
		vec3 paint = mix(light_, trim, step(0.55, hue)) * mix(0.86, 1.06, hue);
		paint *= 0.72 + 0.4 * grit;
		col = mix(brick, paint, wash);
		joint = t.y * (1.0 - wash);
		hgt = mix(0.3 + t.x * 0.3, 0.75, wash);
		float post = smoothstep(0.17, 0.15, abs(fract(uvm.x / 2.6 + 0.02 * sin(uvm.y)) - 0.5) * 2.6);
		post = max(post, smoothstep(0.13, 0.11, abs(fract(uvm.y / 2.9 + 0.16) - 0.5) * 2.9));
		vec3 oak = mix(vec3(0.11, 0.07, 0.05), vec3(0.27, 0.17, 0.10), n2(uvm * vec2(9.0, 3.0)));
		col = mix(col, oak, post);
		hgt = mix(hgt, 1.05 + 0.1 * n2(uvm * vec2(20.0, 2.0)), post);
		joint *= 1.0 - post;
	} else if (skin == 4) {
		float st = uvm.y * 1.1 + 0.6 * n2(uvm * vec2(0.3, 0.6)) + 0.2 * n2(uvm * 2.0);
		float ly = floor(st);
		col = mix(dark, light_, 0.2 + 0.55 * h2(vec2(ly, 3.0)) + (grit - 0.5) * 0.8);
		float peb = smoothstep(0.82, 0.90, n2(uvm * vec2(6.0, 8.0) + 11.0)) * smoothstep(0.4, 0.6, n2(uvm * 0.7));
		col = mix(col, trim * (0.4 + 0.4 * grit), peb * 0.6);
		// roots: thin ones, all wandering the same way
		float w = abs(n2(vec2(uvm.x * 0.35 - uvm.y * 0.10, uvm.y * 1.5 + 3.0)) - 0.5);
		float rt = smoothstep(0.045, 0.015, w);
		col = mix(col, mix(vec3(0.20, 0.13, 0.08), vec3(0.46, 0.33, 0.20), n2(uvm * vec2(2.0, 14.0))), rt);
		hgt = 0.45 + 0.25 * grit + 0.12 * fract(st) + rt * 0.7 + peb * 0.4;
	} else if (skin == 5) {
		vec3 t = courses(p, vec2(0.62, 0.31), 0.018);
		col = mix(dark, light_, 0.25 + 0.55 * t.z + (broad - 0.5) * 0.6) * (0.8 + 0.35 * grit);
		float band = smoothstep(0.17, 0.15, abs(uvm.y - 1.86));
		col = mix(col, trim * (0.7 + 0.4 * t.z), band * step(0.18, h2(floor(uvm / vec2(0.62, 0.31)))));
		hgt = 0.35 + t.x * 0.35;
		joint = t.y;
		gloss = (1.0 - t.y) * 0.7;
	} else {
		vec3 s = courses(p, vec2(1.05, 0.48), 0.05);
		col = mix(dark, light_, clamp(0.25 + 0.42 * s.z + (grit - 0.5) * 0.6 + (broad - 0.5) * 0.7, 0.0, 1.0));
		hgt = s.x * 0.7 + grit * 0.4;
		joint = s.y;
	}
	col = mix(col, dark * 0.30, joint * 0.8);
	// damp climbs from the floor, and runs down from above
	float wet = damp * clamp(smoothstep(1.9, 0.0, uvm.y + 1.6 * f2(uvm * 0.6)) + 0.75 * smoothstep(0.56, 0.72, n2(vec2(uvm.x * 1.3, uvm.y * 0.12) + 5.0)), 0.0, 1.0);
	col = mix(col, moss * (0.45 + 0.8 * grit), wet * 0.62);
	gloss = max(gloss, wet * 0.35);
	vec3 glow = vec3(0.0);
	if (niches > 0.0) {
		vec2 size = vec2(1.18, 1.32);
		float row = floor(uvm.y / size.y);
		vec2 q = vec2(uvm.x + mod(row, 2.0) * 0.59, uvm.y);
		vec2 c = floor(q / size);
		vec2 f = (fract(q / size) - vec2(0.5, 0.42)) * size;
		float has = step(h2(c + 21.0), niches) * step(niche_low, c.y * size.y + 0.1);
		// an arch: straight to the shoulder, round above it
		float d = f.y > 0.06 ? length(vec2(f.x, f.y - 0.06)) - 0.24 : max(abs(f.x) - 0.24, -0.34 - f.y);
		float lip = smoothstep(0.075, 0.055, abs(d - 0.05)) * has;
		float in_ = smoothstep(0.01, -0.01, d) * has;
		col = mix(col, trim * (0.55 + 0.5 * grit), lip * 0.85);
		hgt = mix(hgt, 1.0, lip);
		col = mix(col, dark * 0.28, in_);
		hgt = mix(hgt, 0.0, in_);
		float on = step(h2(c + 63.0), alight);
		float t = TIME * (2.0 + 2.0 * h2(c + 4.0)) + h2(c) * 40.0;
		float fl = 0.86 + 0.14 * sin(t) * sin(t * 2.7);
		vec2 g = f - vec2(0.012 * sin(t * 1.7), -0.13);
		float stub = smoothstep(0.052, 0.042, abs(f.x)) * smoothstep(-0.15, -0.17, f.y) * in_;
		col = mix(col, vec3(0.80, 0.74, 0.60), stub * 0.9);
		float w = 0.050 * smoothstep(-0.03, 0.03, g.y) * smoothstep(0.19 * fl, 0.02, g.y);
		float flame = smoothstep(w, w * 0.35, abs(g.x)) * step(0.004, w);
		glow += on * in_ * (vec3(1.0, 0.93, 0.70) * flame * 2.2 + lamp * 0.85 * exp(-length(g * vec2(1.0, 0.8)) * 5.0) * fl);
		vec2 rim = size * 0.5 - abs(fract(q / size) - 0.5) * size;           // (it has died away by the edge of its own patch of wall)
		glow += on * has * (1.0 - in_) * lamp * 0.20 * exp(-max(d, 0.0) * 5.0) * fl * smoothstep(0.0, 0.26, min(rim.x, rim.y));
	}
	ALBEDO = col * COLOR.rgb;
	EMISSION = glow;
	float h = hgt * 0.12;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 gr = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	float far = smoothstep(22.0, 6.0, -VERTEX.z);
	NORMAL = normalize(abs(det) * NORMAL - gr * bump * far);
	shade_n = grit;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (shade_n - 0.5) * 0.30;
	float lit = mix(smoothstep(-0.10, 0.18, ndl), clamp(ndl, 0.0, 1.0), 0.35) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
	vec3 hv = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * pow(max(dot(NORMAL, hv), 0.0), 34.0) * gloss * 0.8 * ATTENUATION;
}
