// The walls of a keep that burned in one night: coursed stone that sagged while it was soft, runs of it that went to
// glass, soot climbing from the floor, and in each wing what was on the walls before (tiles, paint, brick).
// UV is in metres: along the wall, and up it.
shader_type spatial;
//RENDER_MODE

uniform vec3 dark : source_color = vec3(0.14, 0.12, 0.13);
uniform vec3 light_ : source_color = vec3(0.50, 0.45, 0.42);
uniform vec3 skin_a : source_color = vec3(0.4, 0.1, 0.1);   // what the wall was dressed with, two colours of it
uniform vec3 skin_b : source_color = vec3(0.8, 0.6, 0.3);
uniform vec3 ember : source_color = vec3(1.0, 0.36, 0.07);
uniform int skin = 0;             // 0 bare, 1 glazed tiles, 2 painted lozenges, 3 brick, 4 painted cloth-of-stripes
uniform float skin_top = 3.0;     // how high the dressing goes
uniform float skin_left = 0.6;    // how much of it the fire left
uniform float ember_amount = 0.5;
uniform float soot = 0.6;
uniform float melt = 0.5;
uniform float bump = 0.6;
uniform float out_ = 1.0;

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

// x: height of the face, y: how deep in a joint, z: the tint of this block
vec3 courses(vec2 p, vec2 size, float joint) {
	float row = floor(p.y / size.y);
	p.x += (mod(row, 2.0) * 0.5 + 0.35 * h2(vec2(row, 3.0))) * size.x;
	vec2 c = floor(p / size);
	vec2 q = abs(fract(p / size) - 0.5) * size;
	vec2 d = size * 0.5 - q;
	float e = min(d.x, d.y);
	float j = 1.0 - smoothstep(joint * 0.4, joint, e);
	return vec3(smoothstep(0.0, joint * 3.5, e) * (0.8 + 0.2 * h2(c + 9.0)), j, h2(c));
}

void vertex() {
	uvm = UV;
	NORMAL *= out_;
}

void fragment() {
	vec2 p = uvm;
	float run = smoothstep(0.50, 0.72, n2(vec2(p.x * 1.7, p.y * 0.16)) * 0.7 + n2(vec2(p.x * 0.31, 4.0)) * 0.45) * melt;   // where it ran
	// it sagged: the courses bow, most where they were hottest
	p.y += (n2(vec2(p.x * 0.33, 1.0)) - 0.5) * 0.55 + (n2(p * vec2(0.9, 0.5)) - 0.5) * 0.22 + run * 0.5 * sin(p.x * 3.1);
	p.x += (n2(p * vec2(0.4, 0.8) + 7.0) - 0.5) * 0.25;
	vec3 s = courses(p, vec2(1.15, 0.52), 0.05);
	float grit = f2(uvm * 3.1);
	float broad = f2(uvm * 0.33 + 2.0);
	float tone = 0.28 + 0.38 * s.z + (grit - 0.5) * 0.6 + (broad - 0.5) * 0.7;
	vec3 col = mix(dark, light_, clamp(tone, 0.0, 1.0));
	float hgt = s.x * 0.7 + grit * 0.4;
	float joint = s.y;
	// what is left of the dressing: it hangs on in patches, and stops at a chewed edge
	float edge = skin_top + (f2(uvm * vec2(0.9, 0.35) + 13.0) - 0.5) * 2.6;
	float on = 0.0;
	gloss = 0.0;
	if (skin > 0) {
		on = smoothstep(edge, edge - 0.12, uvm.y) * smoothstep(0.0, 0.06, f2(uvm * 0.75 + 31.0) - (0.62 - skin_left * 0.42));
		vec3 c = skin_a;
		float sh = 0.6;
		float sj = 0.0;
		if (skin == 1) {
			vec3 t = courses(uvm + vec2(0.0, 0.02), vec2(0.42, 0.42), 0.022);
			vec2 cell = floor(uvm / 0.42);
			c = mix(skin_a * (0.65 + 0.6 * t.z), skin_b, step(0.80, h2(cell + 2.0)) * 0.85);
			vec2 f = fract(uvm / 0.42) - 0.5;
			c = mix(c, skin_b, 0.55 * smoothstep(0.03, 0.0, abs(length(f) - 0.30)) * step(0.4, h2(cell + 5.0)));
			sj = t.y;
			sh = 0.55 + t.x * 0.4;
			gloss = on * (1.0 - sj) * 0.8;
		} else if (skin == 2) {
			vec2 q = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * uvm / 0.62;
			vec2 f = abs(fract(q) - 0.5);
			float line = smoothstep(0.455, 0.475, max(f.x, f.y));
			float bud = smoothstep(0.13, 0.10, length(fract(q) - 0.5)) * step(0.35, h2(floor(q)));
			c = mix(skin_a * (0.8 + 0.4 * grit), skin_b, clamp(line * 0.8 + bud * 0.9, 0.0, 1.0));
			float rail = smoothstep(0.05, 0.03, abs(uvm.y - 1.12)) + smoothstep(0.05, 0.03, abs(uvm.y - 0.98));
			c = mix(c, skin_b, clamp(rail, 0.0, 1.0));
			c = mix(c * 0.55, c, smoothstep(0.98, 1.02, uvm.y));
		} else if (skin == 3) {
			vec3 t = courses(p * vec2(1.0, 1.0), vec2(0.46, 0.17), 0.020);
			c = mix(skin_a, skin_b, t.z) * (0.75 + 0.5 * grit);
			sj = t.y;
			sh = 0.45 + t.x * 0.35;
		} else {
			float st = smoothstep(0.42, 0.46, abs(fract(uvm.x / 0.9) - 0.5));
			float leaf = smoothstep(0.10, 0.06, abs(fract(uvm.x / 0.9) - 0.5 - 0.16 * sin(uvm.y * 4.0)));
			c = mix(skin_a * (0.85 + 0.3 * grit), skin_b, clamp(st * 0.7 + leaf * 0.55, 0.0, 1.0));
		}
		c = mix(c, c * 0.25, sj * 0.8);
		float scorch = smoothstep(0.0, 0.30, f2(uvm * 0.75 + 31.0) - (0.62 - skin_left * 0.42));
		c = mix(c * 0.28, c, scorch);
		col = mix(col, c, on);
		hgt = mix(hgt, sh + 0.35, on);
		joint = mix(joint, sj, on);
	}
	col = mix(col, dark * 0.30, joint * 0.85);
	// where the stone ran it is smooth, dark and wet-looking
	float glass = run * (1.0 - on * 0.7);
	col = mix(col, mix(dark * 0.7, light_ * 0.55, n2(uvm * vec2(5.0, 0.5))), glass * 0.75);
	hgt = mix(hgt, 0.5 + 0.35 * n2(uvm * vec2(4.0, 0.4)), glass);
	gloss = max(gloss, glass * 0.7);
	// soot: tongues of it up from the floor and a pall under the roof
	float tongue = smoothstep(0.35, 0.75, f2(vec2(uvm.x * 0.8, uvm.y * 0.22) + 17.0) + 0.10 * sin(uvm.y * 0.7));
	float pall = smoothstep(3.6, 7.5, uvm.y);
	col *= 1.0 - soot * clamp(tongue * 0.62 + pall * 0.55, 0.0, 0.85);
	ALBEDO = col * COLOR.rgb;
	float h = hgt * 0.13;
	vec3 dpx = dFdx(VERTEX);
	vec3 dpy = dFdy(VERTEX);
	vec3 r1 = cross(dpy, NORMAL);
	vec3 r2 = cross(NORMAL, dpx);
	float det = dot(dpx, r1);
	vec3 g = sign(det) * (dFdx(h) * r1 + dFdy(h) * r2);
	float far = smoothstep(24.0, 7.0, -VERTEX.z);
	NORMAL = normalize(abs(det) * NORMAL - g * bump * far);
	shade_n = grit;
	// embers that never went out, down in the cracks
	float ck = crack_at(uvm * vec2(1.0, 0.72) + 41.0, 0.42);
	float crack = 1.0 - smoothstep(0.012, 0.030, ck);
	float live = smoothstep(0.50, 0.66, n2(uvm * 0.31 + 3.0)) * smoothstep(0.30, 0.55, n2(uvm * 1.3 + 8.0));
	float breath = 0.65 + 0.35 * sin(TIME * 0.9 + uvm.x * 0.8 + uvm.y * 1.3);
	ALBEDO = mix(ALBEDO, vec3(0.02, 0.01, 0.01), crack * 0.8);
	EMISSION = ember * (crack * 1.7 + 0.28 * exp(-ck * 11.0)) * live * ember_amount * breath;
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
