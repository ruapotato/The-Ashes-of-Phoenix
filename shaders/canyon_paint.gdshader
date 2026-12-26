// Paintings on rock: red earth, soot, chalk and blue clay, put on with fingers a very long time ago.
// kind 0: four pipes, the river of wind behind them, and a girl at each. 1: the girl who flew. 2: hands and birds.
shader_type spatial;
render_mode depth_draw_opaque, cull_back;

uniform int kind = 0;
uniform float aspect = 2.0;

varying vec3 wp;

float h2(vec2 p) { vec3 a = fract(vec3(p.xyx) * 0.1031); a += dot(a, a.yzx + 33.33); return fract((a.x + a.y) * a.z); }
float vn(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float seg(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a; vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0)) - r;
}
float box(vec2 p, vec2 c, vec2 b, float r) { vec2 d = abs(p - c) - b + r; return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r; }
float tri(vec2 p, vec2 a, vec2 b, vec2 c) {
	vec2 e0 = b - a, e1 = c - b, e2 = a - c; vec2 v0 = p - a, v1 = p - b, v2 = p - c;
	vec2 q0 = v0 - e0 * clamp(dot(v0, e0) / dot(e0, e0), 0.0, 1.0);
	vec2 q1 = v1 - e1 * clamp(dot(v1, e1) / dot(e1, e1), 0.0, 1.0);
	vec2 q2 = v2 - e2 * clamp(dot(v2, e2) / dot(e2, e2), 0.0, 1.0);
	float s = sign(e0.x * e2.y - e0.y * e2.x);
	vec2 d = min(min(vec2(dot(q0, q0), s * (v0.x * e0.y - v0.y * e0.x)), vec2(dot(q1, q1), s * (v1.x * e1.y - v1.y * e1.x))), vec2(dot(q2, q2), s * (v2.x * e2.y - v2.y * e2.x)));
	return -sqrt(d.x) * sign(d.y);
}

// pc: the paint so far, and how much of the rock it covers
void lay(inout vec4 pc, float d, vec3 c, float n) {
	float a = smoothstep(0.012, -0.008, d + (n - 0.5) * 0.035);
	pc.rgb = mix(pc.rgb, c, a);
	pc.a = max(pc.a, a);
}

const vec3 RED = vec3(0.46, 0.085, 0.035);
const vec3 HAIR = vec3(0.80, 0.17, 0.03);
const vec3 SOOT = vec3(0.045, 0.03, 0.03);
const vec3 CHALK = vec3(0.80, 0.72, 0.58);
const vec3 BLUE = vec3(0.10, 0.28, 0.33);
const vec3 GOLD = vec3(0.86, 0.46, 0.09);

void girl(inout vec4 pc, vec2 p, vec2 at, float s, float n, float arm) {
	vec2 q = (p - at) / s;
	lay(pc, tri(q, vec2(-0.17, 0.0), vec2(0.17, 0.0), vec2(0.0, 0.62)) * s, SOOT, n);
	lay(pc, seg(q, vec2(-0.06, -0.16), vec2(-0.05, 0.05), 0.035) * s, SOOT, n);
	lay(pc, seg(q, vec2(0.07, -0.16), vec2(0.05, 0.05), 0.035) * s, SOOT, n);
	lay(pc, seg(q, vec2(0.0, 0.46), vec2(0.34, 0.46 + arm), 0.032) * s, SOOT, n);
	lay(pc, seg(q, vec2(0.0, 0.46), vec2(-0.20, 0.30), 0.032) * s, SOOT, n);
	// her hair goes the way the wind does
	lay(pc, seg(q, vec2(0.0, 0.80), vec2(-0.30, 0.90), 0.10) * s, HAIR, n);
	lay(pc, seg(q, vec2(-0.1, 0.72), vec2(-0.46, 0.74), 0.07) * s, HAIR, n);
	lay(pc, (length(q - vec2(0.02, 0.73)) - 0.115) * s, vec3(0.42, 0.19, 0.10), n);
	lay(pc, seg(q, vec2(-0.08, 0.83), vec2(0.10, 0.84), 0.055) * s, HAIR, n);
}

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec2 p = vec2(UV.x * aspect, 1.0 - UV.y);
	float n = vn(p * 26.0) * 0.6 + vn(p * 70.0) * 0.4;
	float wear = vn(p * 5.0 + 3.0) * 0.6 + vn(p * 17.0) * 0.4;
	vec4 pc = vec4(0.68, 0.44, 0.24, 0.0);
	// a rubbed ground of pale earth under it all
	vec2 c = abs(vec2(p.x / aspect, p.y) - 0.5) * 2.0;
	float ground = smoothstep(1.02, 0.88, max(c.x, c.y) + (vn(p * 7.0) - 0.5) * 0.22);
	if (kind == 0) {
		// the breath: a long blue river along the bottom, and four pipes standing in it
		float wave = 0.10 + 0.018 * sin(p.x * 12.0);
		lay(pc, abs(p.y - wave) - 0.030, BLUE, n);
		lay(pc, abs(p.y - wave - 0.075) - 0.010, BLUE, n);
		for (int i = 0; i < 4; i++) {
			float x = aspect * (0.115 + 0.235 * float(i));
			float tall = 0.30 + 0.11 * float(i);
			lay(pc, box(p, vec2(x, 0.16 + tall * 0.5), vec2(0.052, tall * 0.5), 0.03), RED, n);
			lay(pc, box(p, vec2(x, 0.16 + tall * 0.5), vec2(0.022, tall * 0.5 - 0.04), 0.01), SOOT, n);
			vec2 top = vec2(x, 0.16 + tall);
			if (i < 3) {
				lay(pc, seg(p, top + vec2(-0.085, 0.03), top + vec2(0.085, 0.03), 0.022), CHALK, n);        // a lid on it
			}
			if (i == 0) {      // she holds up a hand, and the lid burns
				lay(pc, length(p - top - vec2(0.0, 0.075)) - 0.038, GOLD, n);
				lay(pc, abs(length(p - top - vec2(0.0, 0.05)) - 0.10) - 0.010, GOLD, n);
				girl(pc, p, vec2(x + 0.27, 0.20), 0.30, n, 0.24);
			} else if (i == 1) {      // behind bars, with her hand on a stick
				girl(pc, p, vec2(x + 0.25, 0.20), 0.30, n, 0.0);
				lay(pc, seg(p, vec2(x + 0.37, 0.25), vec2(x + 0.345, 0.40), 0.013), GOLD, n);
				for (int b = 0; b < 5; b++) {
					lay(pc, seg(p, vec2(x + 0.13 + 0.065 * float(b), 0.17), vec2(x + 0.13 + 0.065 * float(b), 0.55), 0.007), CHALK, n);
				}
			} else if (i == 2) {      // nobody there: a round thing in a hanging dish
				vec2 e = vec2(x + 0.23, 0.33);
				lay(pc, seg(p, e + vec2(-0.10, 0.0), e + vec2(0.10, 0.0), 0.016), CHALK, n);
				lay(pc, seg(p, e + vec2(-0.10, 0.0), e + vec2(0.0, 0.26), 0.006), CHALK, n);
				lay(pc, seg(p, e + vec2(0.10, 0.0), e + vec2(0.0, 0.26), 0.006), CHALK, n);
				lay(pc, length((p - e - vec2(0.0, 0.066)) * vec2(1.25, 1.0)) - 0.052, GOLD, n);
				lay(pc, seg(p, vec2(x + 0.12, 0.19), vec2(x + 0.33, 0.19), 0.008), RED, n);
			} else {      // the last is open, and she is at the top of what comes out of it
				for (int w = 0; w < 3; w++) {
					float ox = -0.05 + 0.05 * float(w);
					lay(pc, abs(p.x - x - ox - 0.016 * sin(p.y * 34.0 + float(w) * 2.0)) - 0.007 + step(p.y, top.y + 0.01) + step(0.93, p.y), BLUE, n);
				}
				for (int f = 0; f < 5; f++) {
					float a = -0.9 + 0.45 * float(f);
					lay(pc, seg(p, vec2(x, 0.14), vec2(x, 0.14) + vec2(sin(a), cos(a)) * 0.12, 0.014), GOLD, n);
				}
				girl(pc, p, vec2(x + 0.20, 0.60), 0.28, n, 0.20);
			}
		}
	} else if (kind == 1) {
		vec2 m = vec2(aspect * 0.5, 0.42);
		// wings of cloth, sewn in strips
		for (int s = 0; s < 2; s++) {
			float d = s == 0 ? 1.0 : -1.0;
			lay(pc, tri(p, m + vec2(0.0, 0.16), m + vec2(d * 0.78, 0.36), m + vec2(d * 0.14, -0.12)), CHALK, n);
			for (int k = 0; k < 4; k++) {
				float f = 0.22 + 0.2 * float(k);
				lay(pc, seg(p, m + vec2(d * 0.78 * f, 0.16 + 0.20 * f), m + vec2(d * mix(0.14, 0.78, f * 0.86), mix(-0.12, 0.36, f * 0.86)), 0.010), RED, n);
			}
		}
		girl(pc, p, m - vec2(0.0, 0.16), 0.52, n, 0.12);
		for (int w = 0; w < 5; w++) {
			float x = aspect * (0.12 + 0.19 * float(w));
			lay(pc, abs(p.x - x - 0.03 * sin(p.y * 13.0 + float(w))) - 0.009 + step(0.24, p.y), BLUE, n);
		}
		lay(pc, abs(length(p - vec2(aspect * 0.84, 0.80)) - 0.10) - 0.014, GOLD, n);
	} else {
		for (int k = 0; k < 7; k++) {
			vec2 at = vec2(aspect * (0.10 + 0.13 * float(k)), 0.34 + 0.26 * h2(vec2(float(k), 3.0)));
			float tilt = (h2(vec2(float(k), 8.0)) - 0.5) * 0.9;
			vec2 q = mat2(vec2(cos(tilt), sin(tilt)), vec2(-sin(tilt), cos(tilt))) * (p - at);
			vec3 cc = k % 3 == 0 ? CHALK : (k % 3 == 1 ? RED : SOOT);
			lay(pc, length(q * vec2(1.15, 1.0)) - 0.050, cc, n);
			for (int f = 0; f < 5; f++) {
				float a = -0.75 + 0.36 * float(f);
				vec2 d = vec2(sin(a), cos(a));
				lay(pc, seg(q, d * 0.03, d * (f == 0 ? 0.085 : 0.115 + 0.012 * (2.0 - abs(float(f) - 2.5))), 0.0125), cc, n);
			}
		}
		for (int b = 0; b < 5; b++) {
			vec2 at2 = vec2(aspect * (0.16 + 0.17 * float(b)), 0.80 + 0.07 * sin(float(b) * 2.0));
			lay(pc, seg(p, at2, at2 + vec2(-0.085, 0.045), 0.012), RED, n);
			lay(pc, seg(p, at2, at2 + vec2(0.085, 0.045), 0.012), RED, n);
			lay(pc, seg(p, at2 + vec2(0.0, 0.01), at2 + vec2(0.0, -0.045), 0.012), RED, n);
		}
	}
	float keep = max(ground * 0.75, pc.a * smoothstep(0.12, 0.30, wear));
	ALBEDO = pc.rgb * mix(0.82, 1.08, n) * mix(0.8, 1.05, wear);
	if (keep < 0.30 + 0.45 * vn(p * 31.0)) {
		discard;
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(-0.2, 0.3, dot(NORMAL, LIGHT)) * ATTENUATION;
}
