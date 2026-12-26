// A painted wall panel, drawn by arithmetic: the same red-haired girl in the dress of another age, a low sun behind
// her, and sometimes a tall grey figure at her shoulder. Flaked, cracked and faded like something very old.
// thing: 0 open hands, 1 wings of flame, 2 a wand over water, 3 a smith's hammer in the fire, 4 an egg held in both
// hands, 5 both hands on a gate, 6 patched sails, 7 a lamp held up on a stair.
shader_type spatial;
render_mode diffuse_toon, specular_disabled;

uniform vec3 robe : source_color = vec3(0.7, 0.1, 0.1);
uniform int thing = 0;
uniform bool grey = false;          // the figure that did not come back
uniform float age : hint_range(0.0, 1.0) = 0.5;
uniform float seed_ = 0.0;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	return vnoise(p) * 0.5 + vnoise(p * 2.1 + 3.7) * 0.3 + vnoise(p * 4.3 + 9.1) * 0.2;
}

// a limb from a to b, r0 thick at a and r1 at b
float limb(vec2 p, vec2 a, vec2 b, float r0, float r1) {
	vec2 ab = b - a;
	float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
	return length(p - a - ab * t) - mix(r0, r1, t);
}

float oval(vec2 p, vec2 c, vec2 r) {
	vec2 q = (p - c) / r;
	return (length(q) - 1.0) * min(r.x, r.y);
}

float box2(vec2 p, vec2 c, vec2 h) {
	vec2 d = abs(p - c) - h;
	return length(max(d, vec2(0.0))) + min(max(d.x, d.y), 0.0);
}

// a flame-shaped lock: from a, curving by `bend`, to a point
float lock_(vec2 p, vec2 a, vec2 dir, float len, float wide, float bend) {
	vec2 n = vec2(-dir.y, dir.x);
	float t = clamp(dot(p - a, dir) / len, 0.0, 1.0);
	vec2 c = a + dir * len * t + n * bend * sin(t * 3.0) * t;
	float w = wide * (sin(min(t * 2.6 + 0.35, 1.57)) * (1.0 - t * t));
	return length(p - c) - w;
}

vec3 lay(vec3 under, vec3 ink, float d, float line) {
	// a flat of colour with a darker drawn edge, as a careful hand would do it
	float px = 0.006;
	under = mix(under, ink * 0.34, smoothstep(px, -px, d - line));
	return mix(under, ink, smoothstep(px, -px, d));
}

void fragment() {
	vec2 p = (vec2(UV.x, 1.0 - UV.y) - 0.5) * vec2(2.8, 2.5);
	// the hand that drew it was not a ruler
	p += (vec2(vnoise(p * 5.0 + seed_), vnoise(p * 5.0 + 20.0 + seed_)) - 0.5) * 0.028;
	float weave = fbm(p * 9.0 + seed_);
	vec3 col = mix(vec3(0.80, 0.68, 0.48), vec3(0.93, 0.84, 0.66), fbm(p * 2.0 + seed_));
	vec3 gold = vec3(0.90, 0.62, 0.18);
	vec3 skin = vec3(0.93, 0.70, 0.54);
	vec3 hair = vec3(0.86, 0.20, 0.05);

	// ---- the sky: a low sun with hammered rays, and stars in rows
	vec2 sc = vec2(grey ? -0.30 : 0.0, 0.42);
	float sd = length(p - sc);
	float a = atan(p.y - sc.y, p.x - sc.x);
	float rays = smoothstep(0.30, 0.75, abs(fract(a * 24.0 / 6.2832) - 0.5) * 2.0) * smoothstep(1.05, 0.80, sd) * smoothstep(0.62, 0.66, sd);
	col = mix(col, vec3(0.88, 0.50, 0.18), rays * 0.55);
	col = lay(col, vec3(0.94, 0.72, 0.30), sd - 0.60, 0.018);
	col = lay(col, vec3(0.96, 0.80, 0.42), sd - 0.52, 0.008);
	vec2 g = vec2(p.x * 3.2, p.y * 3.2);
	vec2 gi = floor(g);
	vec2 gf = fract(g) - 0.5;
	if (p.y > 0.2 && sd > 1.05) {
		float star = abs(gf.x) + abs(gf.y) - 0.13 - 0.05 * hash12(gi);
		col = lay(col, gold, star * 0.3, 0.004);
	}
	// ---- the ground she stands on
	float hill = p.y + 0.93 - 0.05 * sin(p.x * 2.6 + 1.0 + seed_) - 0.02 * sin(p.x * 9.0);
	col = lay(col, vec3(0.46, 0.38, 0.22), hill, 0.014);
	float furrow = abs(fract((p.y + 0.02 * sin(p.x * 9.0)) * 13.0) - 0.5);
	col = mix(col, vec3(0.34, 0.27, 0.16), smoothstep(0.10, 0.03, furrow) * step(hill, -0.03) * 0.6);

	// ---- the grey one, a head and a half taller, with nothing in its face
	if (grey) {
		vec2 o = p - vec2(0.72, 0.0);
		float body = max(abs(o.x + 0.02 * sin(o.y * 7.0)) - mix(0.44, 0.17, smoothstep(-1.0, 0.75, o.y)), max(o.y - 0.74, -o.y - 0.98 - 0.05 * sin(o.x * 26.0)));
		body = min(body, oval(o, vec2(0.0, 0.70), vec2(0.27, 0.16)));
		float head = oval(o, vec2(-0.02, 0.92), vec2(0.125, 0.165));
		vec3 ash = mix(vec3(0.36, 0.37, 0.40), vec3(0.52, 0.52, 0.54), fbm(vec2(p.x * 9.0, p.y * 2.0)));
		col = lay(col, ash, body, 0.016);
		float fold = abs(fract(o.x * 6.0 / mix(1.6, 0.7, smoothstep(-1.0, 0.7, o.y))) - 0.5);
		col = mix(col, ash * 0.62, smoothstep(0.09, 0.02, fold) * step(body, -0.02) * 0.7);
		for (int k = 0; k < 5; k++) {          // a crown, or what is left of one
			float x = (float(k) - 2.0) * 0.055;
			col = lay(col, vec3(0.30, 0.30, 0.33), limb(o, vec2(x - 0.02, 1.03), vec2(x * 1.5 - 0.02, 1.13 + 0.05 * float(k % 2)), 0.018, 0.004), 0.008);
		}
		col = lay(col, ash * 0.82, head, 0.012);
		col = mix(col, vec3(0.07, 0.07, 0.09), smoothstep(0.008, -0.008, min(oval(o, vec2(-0.07, 0.94), vec2(0.026, 0.038)), oval(o, vec2(0.025, 0.94), vec2(0.026, 0.038)))));
		// one long hand, not quite touching her
		col = lay(col, ash * 0.9, min(limb(o, vec2(-0.20, 0.55), vec2(-0.46, 0.24), 0.055, 0.032), limb(o, vec2(-0.46, 0.24), vec2(-0.60, 0.30), 0.028, 0.008)), 0.010);
	}

	// ---- the girl
	vec2 q = p - vec2(grey ? -0.30 : 0.0, 0.0);
	vec2 hand_l = vec2(-0.52, 0.10);          // (the picture's left)
	vec2 hand_r = vec2(0.52, 0.10);
	vec2 elbow_l = vec2(-0.36, 0.02);
	vec2 elbow_r = vec2(0.36, 0.02);
	if (thing == 1 || thing == 6) { hand_l = vec2(-0.66, 0.44); hand_r = vec2(0.66, 0.44); elbow_l = vec2(-0.40, 0.18); elbow_r = vec2(0.40, 0.18); }
	if (thing == 2) { hand_r = vec2(0.62, 0.24); elbow_r = vec2(0.38, 0.12); hand_l = vec2(-0.30, -0.18); }
	if (thing == 3) { hand_r = vec2(0.50, 0.62); elbow_r = vec2(0.42, 0.24); hand_l = vec2(-0.44, -0.12); }
	if (thing == 4) { hand_l = vec2(-0.13, 0.03); hand_r = vec2(0.13, 0.03); elbow_l = vec2(-0.34, -0.02); elbow_r = vec2(0.34, -0.02); }
	if (thing == 5) { hand_l = vec2(-0.86, 0.30); hand_r = vec2(-0.84, 0.02); elbow_l = vec2(-0.52, 0.26); elbow_r = vec2(-0.40, 0.06); }
	if (thing == 7) { hand_r = vec2(0.44, 0.72); elbow_r = vec2(0.44, 0.34); hand_l = vec2(-0.40, -0.16); }

	if (thing == 1) {                          // wings of flame, five feathers a side
		for (int k = 0; k < 6; k++) {
			float f = float(k);
			for (int s = 0; s < 2; s++) {
				float m = s == 0 ? -1.0 : 1.0;
				vec2 dir = normalize(vec2(m * (0.95 - f * 0.10), 0.62 - f * 0.27));
				col = lay(col, mix(vec3(0.95, 0.66, 0.20), vec3(0.86, 0.28, 0.06), f / 5.0), lock_(q, vec2(m * 0.14, 0.24 - f * 0.03), dir, 1.02 - f * 0.10, 0.085, m * 0.10), 0.010);
			}
		}
	}
	if (thing == 6) {                          // patched sails on a harness
		for (int s = 0; s < 2; s++) {
			float m = s == 0 ? -1.0 : 1.0;
			vec2 w = vec2(q.x * m, q.y);
			float sail = max(max(-(w.x - 0.10), w.y - 0.70 + (w.x - 0.1) * 0.10), -(w.y + 0.42 - (w.x - 0.1) * 0.72 - 0.05 * sin(w.x * 14.0)));
			sail = max(sail, w.x - 1.02);
			vec2 patch_ = floor(vec2(w.x * 4.2, q.y * 3.6 + w.x));
			vec3 silk = mix(vec3(0.90, 0.72, 0.40), mix(vec3(0.42, 0.58, 0.62), vec3(0.80, 0.36, 0.22), hash12(patch_ + 5.0)), step(0.45, hash12(patch_ + float(s) * 3.0)));
			col = lay(col, silk, sail, 0.014);
			vec2 seam = abs(fract(vec2(w.x * 4.2, q.y * 3.6 + w.x)) - 0.5);
			col = mix(col, vec3(0.32, 0.20, 0.12), step(0.47, max(seam.x, seam.y)) * step(sail, -0.01) * 0.7);
		}
	}
	if (thing == 5) {                          // the gate's edge
		float gate = max(abs(q.x + 1.02) - 0.15, -(q.y + 0.97));
		col = lay(col, vec3(0.36, 0.24, 0.16), gate, 0.016);
		col = mix(col, vec3(0.20, 0.17, 0.17), step(abs(fract(q.y * 1.7) - 0.5), 0.09) * step(gate, -0.005));
		float glow_ = max(abs(q.x + 0.845) - 0.018, -(q.y + 0.93));
		col = mix(col, vec3(1.0, 0.72, 0.25), smoothstep(0.05, -0.01, glow_) * 0.8);
	}
	if (thing == 2) {                          // water drawn back from her feet
		float w = q.y + 0.86 + 0.24 * smoothstep(0.75, 0.20, q.x) - 0.03 * sin(q.x * 16.0);
		if (q.x > 0.20) {
			col = lay(col, vec3(0.20, 0.44, 0.56), max(w, -q.x + 0.34), 0.012);
			col = mix(col, vec3(0.66, 0.84, 0.86), smoothstep(0.12, 0.04, abs(fract(q.y * 9.0 + 0.4 * sin(q.x * 9.0)) - 0.5)) * step(w, -0.02) * step(0.36, q.x) * 0.7);
		}
	}
	if (thing == 7) {                          // a stair, going down
		for (int k = 0; k < 6; k++) {
			float f = float(k);
			col = lay(col, vec3(0.44, 0.40, 0.40) * (1.0 - f * 0.08), box2(q, vec2(0.30 + f * 0.20, -0.94 - f * 0.055), vec2(0.13, 0.05)), 0.008);
		}
	}
	// hair behind her: seven locks, standing up like fire
	for (int k = 0; k < 9; k++) {
		float f = float(k) - 4.0;
		vec2 dir = normalize(vec2(f * 0.32, 1.0 - abs(f) * 0.17));
		float len = 0.46 - abs(f) * 0.020 + 0.07 * float(k % 2);
		col = lay(col, mix(hair, vec3(0.96, 0.52, 0.12), float(k % 2) * 0.55), lock_(q, vec2(f * 0.028, 0.55), dir, len, 0.075, f * 0.030 + 0.03), 0.010);
	}
	// boots, skirt, bodice
	col = lay(col, vec3(0.30, 0.17, 0.11), min(limb(q, vec2(-0.09, -0.70), vec2(-0.11, -0.93), 0.055, 0.060), limb(q, vec2(0.09, -0.70), vec2(0.12, -0.93), 0.055, 0.060)), 0.010);
	float hem = -0.78 + 0.018 * sin(q.x * 42.0);
	float skirt = max(abs(q.x) - mix(0.115, 0.36, smoothstep(-0.06, -0.80, q.y)), max(q.y + 0.04, hem - q.y));
	float bodice = max(abs(q.x) - mix(0.115, 0.185, smoothstep(-0.10, 0.28, q.y)), max(q.y - 0.32, -q.y - 0.08));
	col = lay(col, robe, min(skirt, bodice), 0.014);
	float pleat = abs(fract(q.x / mix(0.05, 0.13, smoothstep(-0.05, -0.8, q.y))) - 0.5);
	col = mix(col, robe * 0.62, smoothstep(0.12, 0.03, pleat) * step(skirt, -0.012) * 0.75);
	col = mix(col, gold, step(skirt, -0.006) * step(abs(q.y - hem - 0.065), 0.022));
	col = lay(col, gold * 0.92, box2(q, vec2(0.0, -0.055), vec2(0.128, 0.026)), 0.008);
	col = lay(col, gold, abs(q.x) + abs(q.y - 0.18) - 0.045, 0.006);
	// arms
	vec3 sleeve = mix(robe, vec3(1.0), 0.18);
	col = lay(col, sleeve, min(limb(q, vec2(-0.155, 0.26), elbow_l, 0.066, 0.052), limb(q, vec2(0.155, 0.26), elbow_r, 0.066, 0.052)), 0.010);
	col = lay(col, skin, min(limb(q, elbow_l, hand_l, 0.040, 0.030), limb(q, elbow_r, hand_r, 0.040, 0.030)), 0.010);
	col = lay(col, skin, min(length(q - hand_l) - 0.044, length(q - hand_r) - 0.044), 0.008);
	// neck, face
	col = lay(col, skin, box2(q, vec2(0.0, 0.36), vec2(0.040, 0.06)), 0.008);
	col = lay(col, skin, oval(q, vec2(0.0, 0.52), vec2(0.125, 0.150)), 0.012);
	for (int k = 0; k < 5; k++) {              // a fringe
		float f = float(k) - 2.0;
		col = lay(col, hair, lock_(q, vec2(f * 0.045, 0.665), normalize(vec2(f * 0.22 + 0.10, -1.0)), 0.115 + 0.02 * float(k % 2), 0.036, 0.02), 0.006);
	}
	float eyes = min(oval(q, vec2(-0.048, 0.515), vec2(0.018, 0.026)), oval(q, vec2(0.048, 0.515), vec2(0.018, 0.026)));
	col = mix(col, vec3(0.14, 0.08, 0.06), smoothstep(0.005, -0.005, eyes));
	col = mix(col, vec3(0.62, 0.22, 0.16), smoothstep(0.006, -0.003, abs(length(q - vec2(0.0, 0.470)) - 0.034) - 0.004) * step(q.y, 0.450));
	col = mix(col, vec3(0.92, 0.46, 0.34), smoothstep(0.03, 0.0, length(vec2(abs(q.x) - 0.078, q.y - 0.475))) * 0.5);
	// ---- what she is holding
	if (thing == 2) {
		col = lay(col, vec3(0.42, 0.26, 0.15), limb(q, hand_r - vec2(0.05, 0.05), hand_r + vec2(0.24, 0.20), 0.016, 0.012), 0.006);
		col = lay(col, vec3(1.0, 0.70, 0.22), length(q - hand_r - vec2(0.27, 0.23)) - 0.052, 0.010);
	}
	if (thing == 3) {
		col = lay(col, vec3(0.40, 0.25, 0.15), limb(q, hand_r - vec2(0.02, 0.10), hand_r + vec2(0.04, 0.26), 0.018, 0.018), 0.006);
		col = lay(col, vec3(0.42, 0.42, 0.46), box2(q, hand_r + vec2(0.05, 0.30), vec2(0.13, 0.060)), 0.010);
		for (int k = 0; k < 7; k++) {          // the fire she is standing in
			float f = float(k) - 3.0;
			col = lay(col, mix(vec3(0.90, 0.26, 0.05), vec3(1.0, 0.70, 0.22), float(k % 2)), lock_(q, vec2(f * 0.17, -1.02), normalize(vec2(-f * 0.05, 1.0)), 0.40 + 0.10 * float((k + 1) % 2), 0.080, 0.05), 0.008);
		}
	}
	if (thing == 4) {
		float egg = oval(q, vec2(0.0, 0.09), vec2(0.100, 0.135));
		col = lay(col, vec3(1.0, 0.76, 0.36), egg, 0.012);
		col = mix(col, vec3(1.0, 0.94, 0.72), smoothstep(0.06, 0.0, length(q - vec2(-0.03, 0.13))) * 0.8);
		col = lay(col, skin, min(length(q - vec2(-0.09, 0.015)) - 0.040, length(q - vec2(0.09, 0.015)) - 0.040), 0.008);
	}
	if (thing == 7) {
		vec2 l = hand_r + vec2(0.0, 0.14);
		col = mix(col, vec3(1.0, 0.84, 0.44), smoothstep(0.40, 0.05, length(q - l)) * 0.65);
		col = lay(col, vec3(0.28, 0.24, 0.24), box2(q, l, vec2(0.060, 0.082)), 0.008);
		col = lay(col, vec3(1.0, 0.86, 0.46), box2(q, l, vec2(0.040, 0.058)), 0.004);
	}

	// ---- the border: gold, red, and a running row of little flames
	vec2 e = vec2(1.40, 1.25) - abs((vec2(UV.x, 1.0 - UV.y) - 0.5) * vec2(2.8, 2.5));
	float edge = min(e.x, e.y);
	float along = e.x < e.y ? p.y : p.x;
	if (edge < 0.15) {
		col = vec3(0.48, 0.13, 0.08);
		float tooth = edge - 0.030 - 0.085 * pow(abs(fract(along * 5.5) - 0.5) * 2.0, 1.6);
		col = mix(col, gold, smoothstep(-0.006, 0.006, tooth));
		col = mix(col, vec3(0.30, 0.09, 0.06), smoothstep(0.012, 0.004, abs(edge - 0.142)));
	}

	// ---- time: fading, cracks, and plaster where the paint has let go
	col = mix(col, vec3(dot(col, vec3(0.3, 0.6, 0.1))) * vec3(1.05, 0.98, 0.86), age * 0.34);
	col *= 0.80 + 0.32 * weave;
	float crack = abs(fbm(p * 2.6 + 11.0 + seed_) - 0.5);
	col = mix(col, vec3(0.22, 0.17, 0.13), smoothstep(0.010, 0.002, crack) * 0.75 * age * 1.3);
	float face = length((p - vec2(grey ? -0.30 : 0.0, 0.50)) * vec2(1.0, 0.9));       // (nobody has ever let the face go)
	float flake = fbm(p * 3.4 + 31.0 + seed_ * 1.7) + 0.16 * smoothstep(0.25, 0.0, edge) - 0.30 * smoothstep(0.55, 0.20, face);
	float lost = smoothstep(0.70 - age * 0.10, 0.715 - age * 0.10, flake);
	col = mix(col, vec3(0.66, 0.61, 0.53) * (0.8 + 0.3 * weave), lost);
	ALBEDO = pow(col, vec3(1.9));
	ROUGHNESS = 1.0;
}
