// Pictures that tell what their words say (WorldProps.story). Drawn by arithmetic, in one of five hands.
// scene: 0 a traveller on the road, 1 the girl at the gate and soldiers kneeling, 2 three finger-paintings, 3 a girl asleep round an
// egg in a nest, 4 a girl laying a sword in a box, 5 people with lamps on a stair, 6 a child's drawing of the Roost, 7 the Quiet Man.
// hand: 0 paint on plaster, 1 fingers on rock, 2 cut in stone, 3 crayon on paper, 4 chalk on slate.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

uniform int scene = 0;
uniform int hand = 0;
uniform vec2 size = vec2(1.0);              // metres: only its shape matters
uniform vec3 ground : source_color = vec3(0.88, 0.78, 0.58);
uniform float age = 0.6;
uniform float seed_ = 0.0;
uniform bool extra = false;                 // scene 6: with the grey man at the foot of the tree; scene 7: he smiles and is small

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	return noise(p) * 0.5 + noise(p * 2.1 + 3.7) * 0.3 + noise(p * 4.3 + 9.1) * 0.2;
}

float limb(vec2 p, vec2 a, vec2 b, float r0, float r1) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - ab * t) - mix(r0, r1, t);
}

float oval(vec2 p, vec2 c, vec2 r) {
	vec2 q = (p - c) / r;
	return (length(q) - 1.0) * min(r.x, r.y);
}

float box(vec2 p, vec2 c, vec2 h) {
	vec2 d = abs(p - c) - h;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

// A skirt or coat: narrow at the shoulders, wide at the hem.
float coat(vec2 p, float top, float bottom, float w0, float w1) {
	float t = clamp((top - p.y) / (top - bottom), 0.0, 1.0);
	return max(abs(p.x) - mix(w0, w1, t), max(p.y - top, bottom - p.y));
}

// Lays a shape down the way this hand does it. col.a gathers what is cut or drawn, for stone.
vec4 lay(vec4 col, vec3 ink, float d) {
	float px = 0.007;
	if (hand == 2) {
		float rim = smoothstep(0.022, 0.004, abs(d));
		col.a = max(col.a, rim);
		col.rgb = mix(col.rgb, mix(col.rgb, ink, 0.34), smoothstep(px, -px, d));
		return col;
	}
	if (hand == 0) {
		col.rgb = mix(col.rgb, ink * 0.34, smoothstep(px, -px, d - 0.013));
	}
	float fill = smoothstep(px, -px, d);
	col.rgb = mix(col.rgb, ink, fill);
	col.a = max(col.a, fill);
	return col;
}

// Somebody standing, feet at the origin, one unit tall. `hair` long red if it is her.
vec4 person(vec4 col, vec2 p, vec3 robe, vec3 hair, bool her) {
	vec3 skin = vec3(0.92, 0.69, 0.53);
	if (her) {
		col = lay(col, hair, min(oval(p, vec2(0.0, 0.80), vec2(0.125, 0.17)), coat(p - vec2(0.0, 0.0), 0.82, 0.46, 0.10, 0.135)));
	}
	col = lay(col, vec3(0.28, 0.17, 0.11), min(limb(p, vec2(-0.05, 0.16), vec2(-0.06, 0.02), 0.034, 0.036), limb(p, vec2(0.05, 0.16), vec2(0.07, 0.02), 0.034, 0.036)));
	col = lay(col, robe, coat(p, 0.66, 0.14, 0.095, 0.20));
	col = lay(col, skin, oval(p, vec2(0.0, 0.80), vec2(0.075, 0.092)));
	if (hand != 1) {
		vec3 ink = vec3(0.13, 0.08, 0.06);
		float eyes = min(oval(vec2(abs(p.x), p.y), vec2(0.028, 0.800), vec2(0.0095, 0.0125)), limb(p, vec2(-0.016, 0.752), vec2(0.016, 0.752), 0.0035, 0.0035));
		col.rgb = mix(col.rgb, ink, smoothstep(0.004, -0.002, eyes));
		col.a = max(col.a, smoothstep(0.004, -0.002, eyes));
	}
	col = lay(col, hair, max(oval(p, vec2(0.0, 0.835), vec2(0.088, 0.080)), 0.815 - p.y + abs(p.x) * 0.25));
	return col;
}

vec4 kneeling(vec4 col, vec2 p, float turn, vec3 steel) {
	p.x *= turn;
	col = lay(col, steel * 0.8, limb(p, vec2(-0.16, 0.05), vec2(0.04, 0.07), 0.055, 0.065));
	col = lay(col, steel, limb(p, vec2(-0.03, 0.12), vec2(0.05, 0.36), 0.105, 0.085));
	col = lay(col, steel * 0.9, limb(p, vec2(0.04, 0.32), vec2(0.21, 0.22), 0.042, 0.032));
	col = lay(col, steel * 1.1, oval(p, vec2(0.11, 0.47), vec2(0.080, 0.090)));
	col = lay(col, vec3(0.62, 0.12, 0.08), limb(p, vec2(0.07, 0.56), vec2(-0.05, 0.60), 0.026, 0.008));
	return col;
}

vec4 fire_wings(vec4 col, vec2 p, vec3 ink) {
	for (int s = 0; s < 2; s++) {
		vec2 q = vec2(abs(p.x), p.y);
		for (int k = 0; k < 4; k++) {
			float f = float(k);
			col = lay(col, ink, limb(q, vec2(0.02, 0.0), vec2(0.34 - f * 0.05, 0.20 - f * 0.11), 0.034, 0.010));
		}
	}
	col = lay(col, ink, oval(p, vec2(0.0, -0.02), vec2(0.045, 0.10)));
	return col;
}

void fragment() {
	float asp = size.x / size.y;
	vec2 p = (vec2(UV.x, 1.0 - UV.y) - 0.5) * 2.0;
	p.x *= asp;
	float shaky = hand == 1 ? 0.075 : (hand == 3 || hand == 4 ? 0.05 : 0.018);
	p += (vec2(noise(p * 4.0 + seed_), noise(p * 4.0 + 20.0 + seed_)) - 0.5) * shaky;
	vec4 col = vec4(ground * (0.92 + 0.14 * fbm(p * 2.2 + seed_)), 0.0);
	vec3 red = vec3(0.84, 0.17, 0.04);
	vec3 gold = vec3(0.92, 0.66, 0.22);
	vec3 grey = vec3(0.44, 0.44, 0.47);

	if (scene == 0) {
		col = lay(col, vec3(0.94, 0.76, 0.36), length(p - vec2(asp * 0.45, 0.50)) - 0.24);
		col = lay(col, vec3(0.46, 0.58, 0.52), p.y + 0.12 - 0.20 * sin(p.x * 2.1 + 1.0));
		col = lay(col, vec3(0.44, 0.54, 0.24), p.y + 0.38 - 0.06 * sin(p.x * 3.0));
		float bend = 0.18 * sin(p.y * 3.4 + 1.0);
		col = lay(col, vec3(0.80, 0.66, 0.42), max(abs(p.x - bend) - mix(0.05, 0.42, smoothstep(-0.36, -1.0, p.y)), p.y + 0.37));
		vec2 q = (p - vec2(-0.04, -0.86)) / 1.42;
		col = lay(col, vec3(0.40, 0.26, 0.15), limb(q, vec2(0.27, 0.02), vec2(0.23, 0.92), 0.014, 0.014));
		col = person(col, q, vec3(0.30, 0.38, 0.52), red, true);
		col = lay(col, vec3(0.30, 0.38, 0.52) * 1.15, limb(q, vec2(0.08, 0.60), vec2(0.23, 0.50), 0.040, 0.030));
		col = lay(col, vec3(0.92, 0.69, 0.53), length(q - vec2(0.24, 0.50)) - 0.028);
		col = lay(col, vec3(0.90, 0.74, 0.36), oval(q, vec2(0.0, 0.885), vec2(0.225, 0.040)));
		col = lay(col, vec3(0.90, 0.74, 0.36), max(oval(q, vec2(0.0, 0.90), vec2(0.10, 0.095)), 0.895 - q.y));
		col = lay(col, red, max(oval(q, vec2(0.0, 0.905), vec2(0.104, 0.030)), 0.900 - q.y));
	} else if (scene == 1) {
		col = lay(col, vec3(0.70, 0.60, 0.44), p.y + 0.42);
		col = lay(col, vec3(0.52, 0.46, 0.42), box(p, vec2(0.0, 0.16), vec2(0.66, 0.84)));
		float arch = min(box(p, vec2(0.0, -0.10), vec2(0.40, 0.58)), oval(p, vec2(0.0, 0.46), vec2(0.40, 0.34)));
		col = lay(col, vec3(0.94, 0.70, 0.30), arch);
		col = lay(col, vec3(0.36, 0.23, 0.14), max(arch, 0.16 - p.x));
		if (p.x > 0.16 && arch < -0.02) {
			col.rgb = mix(col.rgb, vec3(0.16, 0.12, 0.10), step(abs(fract(p.y * 3.0) - 0.5), 0.07));
		}
		vec2 q = (p - vec2(-0.06, -0.64)) / 1.12;
		col = person(col, q, vec3(0.62, 0.65, 0.70), red, true);
		col = lay(col, vec3(0.74, 0.77, 0.82), min(oval(q, vec2(-0.12, 0.62), vec2(0.075, 0.055)), oval(q, vec2(0.12, 0.62), vec2(0.075, 0.055))));
		col = lay(col, vec3(0.74, 0.77, 0.82), limb(q, vec2(0.12, 0.60), vec2(0.30, 0.52), 0.036, 0.028));
		for (int k = 0; k < 4; k++) {
			float f = float(k);
			float side = k < 2 ? -1.0 : 1.0;
			col = kneeling(col, (p - vec2(side * (0.60 + 0.42 * mod(f, 2.0)), -0.88 + 0.10 * mod(f, 2.0))) / 0.92, -side, vec3(0.50, 0.53, 0.58));
		}
	} else if (scene == 2) {
		float w = asp * 2.0 / 3.0;
		int part = int(clamp(floor((p.x + asp) / w), 0.0, 2.0));
		vec2 q = vec2(mod(p.x + asp, w) - w * 0.5, p.y);
		vec3 ochre = vec3(0.50, 0.18, 0.08);
		if (part < 2) {
			for (int k = 0; k < 9; k++) {
				float a = TAU * float(k) / 9.0;
				vec2 at = vec2(cos(a) * w * 0.40, sin(a) * 0.56 - 0.06);
				vec2 d = q - at;
				col = lay(col, ochre, min(length(d - vec2(0.0, 0.10)) - 0.040, min(limb(d, vec2(0.0, 0.06), vec2(0.0, -0.06), 0.022, 0.022), min(limb(d, vec2(0.0, -0.05), vec2(-0.05, -0.15), 0.016, 0.014), limb(d, vec2(0.0, -0.05), vec2(0.05, -0.15), 0.016, 0.014)))));
				col = lay(col, ochre, limb(d, vec2(-0.075, 0.03), vec2(0.075, 0.03), 0.014, 0.014));
			}
		}
		if (part != 1) {
			float s = part == 0 ? 1.0 : 0.62;
			vec2 d = (q - vec2(0.0, -0.10)) / s;
			col = lay(col, vec3(0.20, 0.12, 0.09), min(limb(d, vec2(0.0, 0.10), vec2(0.0, -0.12), 0.040, 0.050), min(limb(d, vec2(0.0, -0.10), vec2(-0.08, -0.30), 0.026, 0.022), limb(d, vec2(0.0, -0.10), vec2(0.08, -0.30), 0.026, 0.022))));
			col = lay(col, vec3(0.20, 0.12, 0.09), min(limb(d, vec2(0.0, 0.06), vec2(-0.15, -0.02), 0.022, 0.018), limb(d, vec2(0.0, 0.06), vec2(0.15, -0.02), 0.022, 0.018)));
			col = lay(col, red, oval(d, vec2(0.0, 0.22), vec2(0.085, 0.115)));
			if (part == 2) {        // gone over so many times that it has a halo of old fingers
				float again = abs(oval(d, vec2(0.0, 0.0), vec2(0.27, 0.46)));
				col = lay(col, mix(col.rgb, red, 0.45), again - 0.030 * noise(d * 9.0));
			}
		} else {
			col = fire_wings(col, (q - vec2(0.0, 0.66)) / 0.85, red);
		}
		col = lay(col, ochre, abs(abs(p.x) - w * 0.5) - 0.010);
	} else if (scene == 3) {
		for (int k = 0; k < 16; k++) {
			float a = TAU * float(k) / 16.0;
			vec2 c = vec2(cos(a) * asp * 0.66, sin(a) * 0.66);
			vec2 t = vec2(-sin(a), cos(a) * 0.9);
			col = lay(col, vec3(0.42, 0.28, 0.16), limb(p, c - t * 0.30, c + t * 0.34 + c * 0.12, 0.030, 0.012));
		}
		col = lay(col, vec3(0.74, 0.62, 0.42), length(p / vec2(asp * 0.58, 0.56)) - 1.0);
		// curled on her side: back, hips and drawn-up legs making a ring about the egg
		vec3 robe = vec3(0.36, 0.42, 0.34);
		col = lay(col, robe, min(limb(p, vec2(-0.20, 0.26), vec2(0.22, 0.24), 0.11, 0.13), min(limb(p, vec2(0.24, 0.22), vec2(0.30, -0.16), 0.13, 0.10), limb(p, vec2(0.30, -0.18), vec2(-0.04, -0.26), 0.085, 0.060))));
		col = lay(col, vec3(0.92, 0.69, 0.53), min(limb(p, vec2(-0.20, 0.18), vec2(-0.10, -0.06), 0.045, 0.035), limb(p, vec2(-0.04, -0.27), vec2(-0.16, -0.27), 0.045, 0.030)));
		col = lay(col, vec3(1.0, 0.82, 0.46), oval(p, vec2(0.04, 0.0), vec2(0.115, 0.150)));
		col = lay(col, vec3(0.92, 0.69, 0.53), oval(p, vec2(-0.33, 0.16), vec2(0.100, 0.115)));
		for (int k = 0; k < 6; k++) {
			float f = float(k);
			col = lay(col, red, limb(p, vec2(-0.38, 0.26), vec2(-0.50 + f * 0.085, 0.42 - abs(f - 2.0) * 0.05), 0.050, 0.014));
		}
		col = lay(col, red, limb(p, vec2(-0.42, 0.22), vec2(-0.48, -0.10), 0.050, 0.014));
		col = lay(col, vec3(0.16, 0.10, 0.08), limb(p, vec2(-0.34, 0.145), vec2(-0.28, 0.140), 0.006, 0.006));
	} else if (scene == 4) {
		vec3 st = vec3(0.60, 0.52, 0.42);
		col = lay(col, st * 0.75, box(p, vec2(asp * 0.38, -0.60), vec2(asp * 0.42, 0.26)));
		col = lay(col, vec3(0.16, 0.13, 0.12), box(p, vec2(asp * 0.38, -0.40), vec2(asp * 0.37, 0.05)));
		vec2 q = (p - vec2(-asp * 0.36, -0.88)) / 1.62;
		col = person(col, q, vec3(0.50, 0.40, 0.30), red, true);
		col = lay(col, vec3(0.56, 0.46, 0.36), min(limb(q, vec2(0.06, 0.58), vec2(0.27, 0.42), 0.040, 0.030), limb(q, vec2(0.02, 0.54), vec2(0.20, 0.36), 0.040, 0.030)));
		col = lay(col, gold, limb(p, vec2(-asp * 0.02, -0.20), vec2(asp * 0.70, -0.26), 0.034, 0.012));
		col = lay(col, gold * 0.8, limb(p, vec2(asp * 0.075, -0.09), vec2(asp * 0.060, -0.33), 0.022, 0.022));
	} else if (scene == 5) {
		for (int k = 0; k < 7; k++) {
			float f = float(k);
			col = lay(col, vec3(0.50, 0.46, 0.44) * (1.0 - f * 0.05), max(p.x - (-asp + (f + 1.0) * asp * 0.29), p.y - (0.40 - f * 0.20)) );
		}
		for (int k = 0; k < 5; k++) {
			float f = float(k);
			vec2 at = vec2(-asp * 0.86 + f * asp * 0.29, 0.40 - f * 0.20);
			vec2 q = (p - at) / 0.66;
			if (k == 4) {
				q = (p - vec2(asp * 0.50, -0.60)) / 0.86;
				col = person(col, q, vec3(0.40, 0.14, 0.14), red, true);
				col = lay(col, vec3(0.14, 0.09, 0.07), min(length(q - vec2(-0.045, 0.80)) - 0.010, length(q - vec2(0.010, 0.80)) - 0.010));
			} else {
				col = person(col, q, mix(vec3(0.34, 0.40, 0.50), vec3(0.56, 0.44, 0.26), hash(vec2(f, 3.0))), vec3(0.24, 0.17, 0.12), false);
				vec2 l = q - vec2(0.20, 0.46);
				col.rgb = mix(col.rgb, vec3(1.0, 0.84, 0.44), smoothstep(0.26, 0.03, length(l)) * 0.7);
				col = lay(col, vec3(0.34, 0.40, 0.50), limb(q, vec2(0.07, 0.58), vec2(0.19, 0.54), 0.030, 0.022));
				col = lay(col, vec3(1.0, 0.86, 0.46), box(l, vec2(0.0), vec2(0.035, 0.055)));
			}
		}
	} else {
		// a child's hand: a brown trunk, a scribble of leaves, and whoever stands about in it
		bool slate = scene == 7;
		vec3 leaf = slate ? vec3(0.60, 0.78, 0.56) : vec3(0.30, 0.56, 0.20);
		vec2 t = vec2(slate ? -asp * 0.25 : 0.0, 0.0);
		col = lay(col, vec3(0.46, 0.28, 0.14), max(abs(p.x - t.x) - 0.10 - 0.10 * smoothstep(-0.4, -0.9, p.y), max(p.y - 0.15, -0.86 - p.y)));
		float crown = min(oval(p, t + vec2(0.0, 0.32), vec2(0.46, 0.30)), min(oval(p, t + vec2(-0.30, 0.18), vec2(0.28, 0.22)), oval(p, t + vec2(0.30, 0.18), vec2(0.28, 0.22))));
		float scribble = abs(fract((p.x + p.y * 0.35) * 9.0 + 0.8 * noise(p * 5.0)) - 0.5);
		if (scribble < 0.36) {
			col = lay(col, leaf, crown);
		}
		col = lay(col, leaf * 0.8, limb(p, vec2(-asp, -0.87), vec2(asp, -0.84), 0.022, 0.022));
		int birds = slate ? 7 : 3;
		for (int k = 0; k < 7; k++) {
			if (k >= birds) {
				break;
			}
			float f = float(k);
			vec2 b = p - vec2(-asp * 0.80 + 1.6 * asp * hash(vec2(f, 5.0 + seed_)), 0.62 + 0.28 * hash(vec2(f, 9.0 + seed_)));
			col = lay(col, vec3(1.0, 0.52, 0.10), min(limb(b, vec2(0.0), vec2(-0.09, 0.06), 0.020, 0.014), limb(b, vec2(0.0), vec2(0.09, 0.06), 0.020, 0.014)));
		}
		if (!slate) {
			vec2 q = p - vec2(0.0, 0.62);
			col = lay(col, vec3(0.86, 0.14, 0.08), min(coat(q, 0.12, -0.08, 0.03, 0.09), min(length(q - vec2(0.0, 0.17)) - 0.055, limb(q, vec2(-0.17, 0.12), vec2(0.17, 0.12), 0.018, 0.018))));
		}
		if (slate || extra) {
			float tall = slate ? (extra ? 0.62 : 1.15) : 0.62;
			vec2 q = (p - vec2(slate ? asp * 0.40 : asp * 0.60, -0.84)) / tall;
			vec3 g = slate ? vec3(0.74, 0.75, 0.80) : grey;
			col = lay(col, g, min(coat(q, 0.72, 0.0, 0.07, 0.13), oval(q, vec2(0.0, 0.83), vec2(0.085, 0.10))));
			col = lay(col, g * 0.75, min(box(q, vec2(0.0, 0.94), vec2(0.14, 0.018)), box(q, vec2(0.0, 1.0), vec2(0.075, 0.07))));
			if (slate) {
				col = lay(col, ground, min(length(q - vec2(0.0, 0.58)) - 0.018, min(length(q - vec2(0.0, 0.44)) - 0.018, length(q - vec2(0.0, 0.30)) - 0.018)));
				if (extra) {
					col = lay(col, ground, max(abs(length(q - vec2(0.0, 0.84)) - 0.045) - 0.010, q.y - 0.83));
					vec2 h = (p - vec2(asp * 0.40 - 0.24, -0.84)) / 0.5;
					col = lay(col, vec3(1.0, 0.36, 0.20), min(coat(h, 0.62, 0.0, 0.06, 0.18), oval(h, vec2(0.0, 0.78), vec2(0.12, 0.14))));
				}
			} else {        // somebody has tried to rub him out
				col.rgb = mix(col.rgb, ground * 0.94, 0.55 * smoothstep(0.30, 0.60, noise(p * vec2(3.0, 9.0) + 4.0)) * smoothstep(0.24, 0.10, abs(q.x)));
			}
		}
	}

	// ---- what it is done with, and what time has done to it
	float weave = fbm(p * 9.0 + seed_);
	if (hand == 0) {
		col.rgb = mix(col.rgb, vec3(dot(col.rgb, vec3(0.3, 0.6, 0.1))) * vec3(1.05, 0.98, 0.86), age * 0.30);
		col.rgb *= 0.82 + 0.30 * weave;
		float crack = abs(fbm(p * 2.4 + 11.0 + seed_) - 0.5);
		col.rgb = mix(col.rgb, vec3(0.22, 0.17, 0.13), smoothstep(0.009, 0.002, crack) * 0.7 * age);
		vec2 e = vec2(asp, 1.0) - abs(p);
		float edge = min(e.x, e.y);
		col.rgb = mix(col.rgb, vec3(0.50, 0.14, 0.08), smoothstep(0.075, 0.065, edge));
		col.rgb = mix(col.rgb, vec3(0.88, 0.62, 0.20), smoothstep(0.012, 0.004, abs(edge - 0.070)));
		float lost = smoothstep(0.70 - age * 0.06, 0.715 - age * 0.06, fbm(p * 6.5 + 31.0 + seed_) + 0.13 * smoothstep(0.22, 0.0, edge) - 0.20 * smoothstep(0.95, 0.45, length(p)));
		col.rgb = mix(col.rgb, vec3(0.62, 0.57, 0.50) * (0.8 + 0.3 * weave), lost);
	} else if (hand == 1) {
		float dry = smoothstep(0.30, 0.52, noise(p * vec2(26.0, 9.0) + seed_) * 0.6 + noise(p * 6.0) * 0.4);
		vec3 bare = ground * (0.86 + 0.24 * weave);
		col.rgb = mix(bare, col.rgb, col.a * mix(0.55, 1.0, dry));
	} else if (hand == 2) {
		vec3 bare = col.rgb * (0.84 + 0.28 * weave);
		col.rgb = bare * (1.0 - 0.62 * col.a);
	} else {
		float wax = smoothstep(0.24, 0.50, noise(p * 34.0));
		col.rgb = mix(ground, col.rgb, col.a * mix(hand == 4 ? 0.35 : 0.60, 1.0, wax));
	}
	ALBEDO = pow(col.rgb, vec3(1.9));
	ROUGHNESS = 1.0;
}
