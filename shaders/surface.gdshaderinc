// What things are made of, drawn: boards with nails and knots, courses of stone, trowelled plaster, thatch, woven cloth, beaten
// iron. toon.gdshader is compiled once for each KIND that is used (Mats.toon), so each pays only for its own drawing.
//
// Other shaders may include it too (keep_stone, ashlands_dust): `#define KIND 99` first, `#include` surface_vertex.gdshaderinc in
// vertex(), and call what they want.
//
// Everything is laid out in metres in the piece's own frame (MeshKit: UV2 along and across the face, CUSTOM0 what sort of face),
// so it runs the way the piece runs, is never stretched, and goes along when the piece moves. Meshes without a frame are drawn
// by where they are. Lines are crisp near to and are let go before they would shimmer.

#define WOOD 1
#define PAINT 2
#define STONE 3
#define MASONRY 4
#define FLAGS 5
#define PLASTER 6
#define ROOF 7
#define SLATE 8
#define THATCH 9
#define STRAW 10
#define CLOTH 11
#define RUG 12
#define WICKER 13
#define ROPE 14
#define LEATHER 15
#define METAL 16
#define POTTERY 17
#define EARTH 18
#define SAND 19
#define TURF 20
#define BARK 21
#define NET 22
#define CHAR 23
#define GROUND 24

uniform float unit = 0.0;          // the size of one board, course, tile, layer (0: whatever is usual)
uniform float relief = 1.0;        // how strongly it is drawn

varying vec2 sp;                   // metres along and across the face
varying flat vec4 face;            // sort (0 none, 1 flat, 2 cut end, 3 round), the piece's own number, width, length
varying vec3 run;                  // which way it runs, in the world
varying vec3 lp;                   // where it is on the thing itself, in metres
varying vec3 ln;

// `groove` comes out of some of these: where the moss likes to sit.

float h11(float p) {
	p = fract(p * 0.1031);
	p *= p + 33.33;
	p *= p + p;
	return fract(p);
}

float h21(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

vec2 h22(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.xx + q.yz) * q.zy);
}

vec3 h33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

float vn2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1, 0)), f.x), mix(h21(i + vec2(0, 1)), h21(i + vec2(1, 1)), f.x), f.y);
}

// 1 inside a line `w` wide at distance d from its middle; `px` is the size of a pixel there. Thin lines grow faint, not broken.
float ink(float d, float w, float px) {
	return (1.0 - smoothstep(w, w + px, d)) * clamp(w * 2.2 / max(px, 0.0001), 0.0, 1.0);
}

// How much of a detail `size` across can still be seen.
float seen(float size, float px) {
	return 1.0 - smoothstep(0.30, 0.75, px / size);
}

// Nearest and next nearest of scattered points: x = distance to the border between them, yz = from the point, w = its number.
vec4 cells(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	float a = 9.0;
	float b = 9.0;
	vec2 to = vec2(0.0);
	vec2 id = vec2(0.0);
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 g = vec2(float(x), float(y));
			vec2 r = g + 0.12 + 0.76 * h22(i + g) - f;
			float d = dot(r, r);
			if (d < a) {
				b = a;
				a = d;
				to = r;
				id = i + g;
			} else if (d < b) {
				b = d;
			}
		}
	}
	return vec4(sqrt(b) - sqrt(a), -to, h21(id + 0.5));
}

// The same in space, for things with no frame that are seen from every side.
vec2 cells3(vec3 p) {
	vec3 i = floor(p - 0.5);
	float a = 9.0;
	float b = 9.0;
	float id = 0.0;
	for (int k = 0; k < 8; k++) {
		vec3 g = i + vec3(float(k & 1), float((k >> 1) & 1), float((k >> 2) & 1));
		vec3 h = h33(g);
		vec3 r = g + 0.2 + 0.6 * h - p;
		float d = dot(r, r);
		if (d < a) {
			b = a;
			a = d;
			id = h.x;
		} else if (d < b) {
			b = d;
		}
	}
	return vec2(sqrt(b) - sqrt(a), id);
}

// Without a frame: the side of the thing we are looking at, upright things running upward.
vec2 bare_frame() {
	vec3 a = abs(ln);
	return a.y > max(a.x, a.z) ? lp.xz : (a.x > a.z ? lp.yz : lp.yx);
}

// ------------------------------------------------------------------------------------------------ wood

vec3 rings_(vec3 base, vec2 q, vec2 px) {
	vec2 c = q - vec2(face.w, face.z) * 0.5 + (vec2(h11(face.y), h11(face.y + 9.0)) - 0.5) * 0.10 * face.z;
	float r = length(c);
	float a = atan(c.y, c.x);
	float p = max(px.x, px.y);
	float w = r * 62.0 + 0.9 * vn2(vec2(a * 1.6, face.y)) + 0.5 * vn2(q * 30.0);
	float ring = ink(abs(fract(w) - 0.5), 0.14 + 0.10 * h11(floor(w) + face.y), p * 62.0) * seen(1.0 / 62.0, p);
	vec3 col = base * vec3(1.20, 1.14, 1.04);
	col *= 1.0 - 0.34 * ring * relief;
	// it has split from the heart outward as it dried
	float ray = abs(fract(a / 6.2832 * 3.0 + h11(face.y + 3.0)) - 0.5) / 3.0 * 6.2832 * r;
	col *= 1.0 - 0.50 * ink(ray, 0.003 * smoothstep(0.0, 0.05, r), p) * step(h11(floor(a / 6.2832 * 3.0 + h11(face.y + 3.0)) + face.y), 0.6);
	return col;
}

vec3 wood(vec3 base, vec2 q, vec2 px, bool painted, inout float groove) {
	float wide = face.z;
	float long_ = face.w;
	if (face.x == 2.0 && !painted) {
		return rings_(base, q, px);
	}
	float own = face.y;
	float bw0 = unit == 0.0 ? 0.23 : unit;
	bool split = unit >= 0.0 && ((face.x == 1.0 && wide > 0.34) || (face.x == 3.0 && wide > 1.85));
	float n = split ? max(1.0, floor(wide / bw0 + 0.5)) : 1.0;
	float bw = face.x > 0.5 ? wide / n : 0.24;
	float b = q.y / max(bw, 0.001);
	float id = face.x > 0.5 ? clamp(floor(b), 0.0, n - 1.0) : 0.0;
	float f = b - id;
	float edge = face.x > 0.5 ? min(f, 1.0 - f) * bw : 9.0;
	float sd = h11(id * 7.31 + own * 1.73 + 0.5);
	float ends = face.x > 0.5 ? min(q.x, long_ - q.x) : 9.0;
	float joint = 9.0;
	if (n > 2.5 && long_ > 2.8 && face.x == 1.0) {
		// long floors and walls are not laid with boards ten metres long
		float bl = 1.75 + 0.35 * h11(own + 2.0);
		float t = q.x / bl + sd * 5.0;
		float k = floor(t);
		joint = min(t - k, 1.0 - t + k) * bl;
		sd = h11(sd * 91.0 + k * 3.7);
	}
	float y = (f - 0.5) * bw;
	vec2 g = vec2(q.x * 0.55 + sd * 37.0, y + sd * 11.0);
	// the grain: contour lines of something very long and narrow, bending round the knots
	float line = g.y * 30.0 + (vn2(vec2(g.x * 1.5, g.y * 8.0)) - 0.5) * 3.0 + (vn2(vec2(g.x * 0.5, sd * 50.0)) - 0.5) * 3.0;
	float kx = q.x / 0.85 + sd * 17.0;
	float ki = floor(kx);
	vec2 kh = h22(vec2(ki, sd * 91.0));
	vec2 kd = vec2((kx - ki - 0.3 - 0.4 * kh.x) * 0.85, y - (kh.y - 0.5) * bw * 0.45);
	float kr = min(0.013 + 0.013 * h11(kh.x * 71.0), bw * 0.16);
	float k_ = length(kd * vec2(0.62, 1.0)) / kr;
	float has = step(0.74, h11(ki * 3.1 + sd * 53.0)) * step(0.045, bw);
	line += 2.6 * exp(-k_ * k_ * 0.10) * has * sign(kd.y + 0.0001);
	float fw = 30.0 * px.y + 1.3 * px.x;
	float lk = floor(line + 0.5);
	float thick = 0.05 + 0.13 * vn2(vec2(q.x * 1.9 + sd * 9.0, lk * 1.7));
	float dark = ink(abs(line - lk), thick, fw) * step(0.30, vn2(vec2(q.x * 2.6 + sd * 5.0, lk * 5.3 + 3.0))) * seen(1.0, fw);
	float streak = smoothstep(0.55, 0.58 + px.y * 20.0, vn2(vec2(g.x * 1.3 + 9.0, g.y * 24.0))) * seen(0.04, px.y);
	float amount = relief * (painted ? 0.45 : 1.0);
	float tone = split ? 1.0 : 0.5;
	vec3 col = base * (1.0 + (sd - 0.5) * 0.30 * tone * (painted ? 0.5 : 1.0));
	col *= mix(vec3(1.0), mix(vec3(1.05, 0.99, 0.90), vec3(0.95, 1.0, 1.07), h11(sd * 37.0)), tone * (painted ? 0.3 : 0.8));
	col *= 1.0 - 0.09 * streak * amount;
	col *= 1.0 - 0.34 * dark * amount;
	if (!painted) {
		float p = max(px.x * 0.62, px.y) / kr;
		col = mix(col, base * vec3(0.46, 0.42, 0.40), (1.0 - smoothstep(0.80, 0.90 + p, k_)) * has * seen(1.0, p * 0.5));
		col *= 1.0 - 0.30 * ink(abs(k_ - 1.25), 0.10, p) * has;
	}
	// a long edge catches the light and is worn pale; paint is knocked off it
	if (face.x == 1.0) {
		float worn = 1.0 - smoothstep(0.010, 0.010 + px.y, edge);
		if (painted) {
			float chip = step(0.66, vn2(q * vec2(9.0, 26.0) + own)) * (1.0 - smoothstep(0.012, 0.030, edge + 0.02 * vn2(q * 40.0))) * seen(0.03, max(px.x, px.y));
			col = mix(col, vec3(0.34, 0.22, 0.13), chip * 0.8);
		}
		col *= 1.0 + 0.12 * worn * seen(0.02, px.y);
	}
	if (split) {
		float seam = ink(edge, 0.0045, px.y);
		if (joint < 8.0) {
			seam = max(seam, ink(joint, 0.004, px.x));
		}
		if (face.x == 1.0 || id > 0.5 || f > 0.5) {
			col = mix(col, base * vec3(0.24, 0.20, 0.20), seam * 0.86);
			groove = seam;
		}
		// two nails at each end of each board
		vec2 nd = vec2(min(joint, ends) - 0.05, abs(y) - bw * 0.28);
		float np = max(px.x, px.y);
		float nail = length(nd);
		col = mix(col, vec3(0.10, 0.085, 0.085), (1.0 - smoothstep(0.009, 0.009 + np, nail)) * seen(0.03, np) * step(face.x, 1.5));
		col = mix(col, vec3(0.42, 0.38, 0.36), (1.0 - smoothstep(0.003, 0.003 + np, length(nd - vec2(-0.002, 0.003)))) * seen(0.012, np) * step(face.x, 1.5));
	}
	return col;
}

vec3 bark(vec3 base, vec2 q, vec2 px, inout float groove) {
	// long plates, split from each other by dark furrows that run up the trunk
	float w = (vn2(q * vec2(1.6, 5.0)) - 0.5) * 0.10;
	vec4 c = cells(vec2(q.x * 3.1 + 3.0 * w, (q.y + w) * 17.0) + face.y * 3.7);
	float p = max(px.x * 3.1, px.y * 17.0);
	vec3 col = base * (0.88 + 0.26 * c.w);
	col *= 1.0 + 0.16 * smoothstep(0.05, 0.08 + p, c.z) * seen(1.0, p) * relief;
	float fur = ink(c.x, 0.09 + 0.10 * vn2(q * vec2(3.0, 9.0)), p) * seen(1.0, p * 0.7);
	groove = fur;
	col = mix(col, base * vec3(0.42, 0.38, 0.38), fur * 0.85 * relief);
	float nick = ink(abs(fract(q.x * 13.0 + c.w * 7.0 + vn2(q * 14.0)) - 0.5), 0.06, px.x * 13.0) * step(0.62, vn2(q * vec2(9.0, 21.0) + 5.0)) * seen(1.0, px.x * 13.0);
	return col * (1.0 - 0.22 * nick);
}

vec3 charred(vec3 base, vec2 q, vec2 px, inout float groove) {
	vec4 c = cells(q * vec2(9.0, 15.0) + face.y);
	float p = max(px.x * 9.0, px.y * 15.0);
	vec3 col = base * (0.82 + 0.40 * c.w);
	col += vec3(0.050, 0.047, 0.050) * smoothstep(0.10, 0.16 + p, dot(c.yz, vec2(0.5, 0.8))) * seen(1.0, p);
	float crack = ink(c.x, 0.07, p) * seen(1.0, p * 0.7);
	groove = crack;
	return mix(col, base * 0.30, crack);
}

// ------------------------------------------------------------------------------------------------ stone

// Which way up a wall is: metres round it or along it, and height.
vec2 wall_frame(vec3 wp, vec3 n, float block) {
	if (abs(n.y) > 0.6) {
		return wp.xz;
	}
	if (face.x < 0.5 || face.x == 2.0) {
		return abs(n.x) > abs(n.z) ? wp.zy : wp.xy;
	}
	if (abs(run.y) > 0.7) {
		float u = sp.y;
		if (face.x == 3.0 && block > 0.0) {
			u *= max(1.0, floor(face.z / block + 0.5)) * block / max(face.z, 0.001);          // the last stone meets the first
		}
		return vec2(u, wp.y);
	}
	return face.x == 3.0 ? sp : vec2(sp.x, wp.y);
}

// One dressed stone's face: `p` from its middle, `h` half its size, `d` how far inside its edge.
vec3 stone_face(vec3 base, vec2 p, vec2 h, float d, float id, vec2 q, float px, float s, inout float groove) {
	float a = h11(id * 57.0);
	float b = h11(id * 131.0 + 7.0);
	vec3 col = base * (0.86 + 0.26 * id);
	col *= mix(vec3(1.0), a < 0.5 ? vec3(1.06, 0.99, 0.91) : vec3(0.93, 0.99, 1.06), 0.75 * step(0.55, b));
	if (px > 0.05 * s) {
		return col;                    // too far off for the rest
	}
	// it was split, not sawn: one corner lies a little deeper
	vec2 dir = vec2(cos(id * 40.0), sin(id * 40.0));
	col *= 1.0 - 0.085 * relief * smoothstep(0.0, px + 0.004, dot(p, dir) - (0.05 + 0.5 * a) * min(h.x, h.y) + 0.03 * s * (vn2(q * 7.0 / s) - 0.5));
	// light on its upper edge, shade under its lower one
	float lip = 1.0 - smoothstep(0.030 * s, 0.030 * s + px, d);
	col *= 1.0 + lip * relief * (p.y > 0.0 ? 0.13 : -0.17) * smoothstep(0.0, 0.02 * s, abs(p.y) - h.y + 0.10 * s) * seen(0.05 * s, px);
	if (px > 0.03 * s) {
		return col;
	}
	// the marks of the chisel on some, a crack in a few, and pits
	float ch = (p.x * dir.y + p.y * abs(dir.x) + p.x * 0.6) * 24.0 / s;
	col *= 1.0 - 0.13 * relief * ink(abs(fract(ch) - 0.5), 0.10, px * 26.0 / s) * step(0.62, b) * step(0.42, vn2(q * 9.0 / s + id * 9.0)) * seen(1.0, px * 26.0 / s);
	float cr = abs(p.x * dir.x + p.y * dir.y * 0.7 + 0.10 * s * (vn2(q * 5.0 / s + id * 31.0) - 0.5) + 0.03 * s * (vn2(q * 19.0 / s) - 0.5));
	float crack = ink(cr, 0.0035 * s, px) * step(0.84, a);
	groove = max(groove, crack);
	col = mix(col, base * 0.40, crack * 0.8);
	vec2 pg = q * 13.0 / s;
	vec2 ph = h22(floor(pg) + 3.0);
	float pit = 1.0 - smoothstep(0.10, 0.10 + px * 13.0 / s, length((fract(pg) - 0.25 - 0.5 * ph) * vec2(1.0, 1.5)));
	return col * (1.0 - 0.24 * pit * step(0.80, h11(ph.x * 91.0)) * seen(0.05 * s, px));
}

vec3 masonry(vec3 base, vec2 q, vec2 px, float t, inout float groove) {
	// two courses to a `unit`, never quite equal, each stone as long as its neighbour lets it be
	float s = clamp(t / 0.8, 0.45, 2.0);
	float p = max(px.x, px.y);
	bool near_ = p < 0.05 * s;
	if (near_) {
		q += (vec2(vn2(q * 1.3 / t), vn2(q * 1.3 / t + 31.7)) - 0.5) * 0.07 * t * (1.0 - p / (0.05 * s));
	}
	float v = q.y / t;
	float pr = floor(v);
	float cut = 0.5 + (h11(pr * 3.1 + 0.7) - 0.5) * 0.24;
	float up = step(cut, v - pr);
	float row = pr * 2.0 + up;
	float hy = 0.5 * t * (up > 0.5 ? 1.0 - cut : cut);
	float y = (v - pr) * t - (up > 0.5 ? cut * t : 0.0) - hy;
	float u = q.x / (2.0 * t) + (face.x == 3.0 ? up * 0.25 : h11(row * 5.7 + face.y * 0.31) * 0.6 + up * 0.25);
	float pc = floor(u);
	float around = face.x == 3.0 && abs(run.y) > 0.7 ? max(1.0, floor(face.z / (2.0 * t) + 0.5)) : 100000.0;
	float key = mod(pc, around);
	float cut2 = 0.5 + (h21(vec2(key, row)) - 0.5) * 0.36;
	float rt = step(cut2, u - pc);
	float hx = t * (rt > 0.5 ? 1.0 - cut2 : cut2);
	float x = (u - pc) * 2.0 * t - (rt > 0.5 ? cut2 * 2.0 * t : 0.0) - hx;
	float id = h21(vec2(key * 2.0 + rt, row + 17.0));
	vec2 h = vec2(hx, hy);
	float joint = (0.011 + 0.006 * h11(id * 9.0)) * s;
	float r = 0.045 * s;
	vec2 e = abs(vec2(x, y)) - h + joint + r;
	float d = r - length(max(e, 0.0)) - min(max(e.x, e.y), 0.0);
	if (near_) {
		d += (vn2(q * 14.0 / s) - 0.5) * 0.012 * s * (1.0 - p / (0.05 * s));
	}
	vec3 col = stone_face(base, vec2(x, y), h, d, id, q, p, s, groove);
	float mortar = (1.0 - smoothstep(-p * 0.5, p * 0.5, d)) * clamp(joint * 5.0 / max(p, 0.0001), 0.35, 1.0);
	groove = max(groove, mortar);
	vec3 lime = base * vec3(0.47, 0.44, 0.45) * (0.9 + 0.2 * h21(floor(q * 60.0)));
	return mix(col, lime, mortar);
}

vec3 flags(vec3 base, vec2 q, vec2 px, float t, inout float groove) {
	// broken slabs fitted together, or cobbles if `unit` is small
	float p = max(px.x, px.y);
	vec4 c = cells(q / t + (vec2(vn2(q * 3.0 / t), vn2(q * 3.0 / t + 9.0)) - 0.5) * 0.10);
	float d = c.x * 0.5 * t - 0.035 * t;
	float round_ = smoothstep(0.25, 0.12, t);
	d = mix(d, min(d, (0.60 - length(c.yz)) * t), round_);
	vec3 col = stone_face(base, c.yz * t, vec2(0.42 * t), d, c.w, q, p, clamp(t, 0.25, 1.2), groove);
	col *= 1.0 + 0.14 * round_ * smoothstep(0.0, 0.03 + p / t, dot(c.yz, vec2(0.4, 0.8)) - 0.05) * seen(0.5, p / t);
	float gap = (1.0 - smoothstep(-p * 0.5, p * 0.5, d)) * clamp(0.10 * t / max(p, 0.0001), 0.3, 1.0);
	groove = max(groove, gap);
	return mix(col, base * vec3(0.44, 0.40, 0.38) * (0.85 + 0.3 * h21(floor(q * 70.0))), gap);
}

vec3 stone(vec3 base, vec2 px, inout float groove) {
	// one stone, hewn: flat facets that meet in edges, a crack here and there, pits
	float s = unit > 0.0 ? unit : 0.42;
	vec3 q = lp / s + face.y * 1.7;
	q += (vec3(vn2(lp.xy * 2.3 / s), vn2(lp.yz * 2.3 / s), vn2(lp.zx * 2.3 / s)) - 0.5) * 0.30;
	vec2 c = cells3(q);
	float p = max(px.x, px.y) / s;
	vec3 col = base * (0.90 + 0.19 * c.y);
	float line = ink(c.x, 0.018, p);
	float open = step(0.60, vn2(lp.xz * 1.1 / s + lp.y * 1.3 / s));
	groove = line * open;
	col *= 1.0 + 0.06 * relief * (1.0 - smoothstep(0.05, 0.05 + p, c.x)) * seen(0.12, p);
	col = mix(col, base * 0.45, line * open * 0.8 * relief);
	if (p * s > 0.05) {
		return col;
	}
	vec2 f = face.x > 0.5 ? sp : bare_frame();
	vec2 pg = f * 11.0;
	vec2 ph = h22(floor(pg) + 3.0);
	float pp = max(px.x, px.y) * 11.0;
	float pit = (1.0 - smoothstep(0.10, 0.10 + pp, length((fract(pg) - 0.25 - 0.5 * ph) * vec2(1.0, 1.5)))) * step(0.72, h11(ph.x * 91.0)) * seen(0.6, pp);
	col *= 1.0 - 0.22 * pit;
	if (face.x == 1.0) {
		// the edges of a dressed block are worn, and chipped
		float e = min(min(sp.y, face.z - sp.y), min(sp.x, face.w - sp.x));
		float chip = 0.018 + 0.03 * step(0.70, vn2(sp * 9.0 + face.y)) * vn2(sp * 30.0);
		col *= 1.0 + 0.13 * relief * (1.0 - smoothstep(chip, chip + px.x + px.y, e)) * seen(0.05, max(px.x, px.y));
	}
	return col;
}

vec3 slate(vec3 base, vec2 q, vec2 px) {
	// it comes apart in leaves: each step down has an edge
	float p = max(px.x, px.y);
	float v = (vn2(q * vec2(3.0, 5.5) + face.y * 3.1) * 0.7 + vn2(q * vec2(9.0, 15.0) + 4.0) * 0.3) * 4.0;
	float k = floor(v);
	float near_ = seen(0.10, p);
	vec3 col = base * (1.0 + 0.10 * (h11(k + face.y) - 0.5) * near_ * 2.0);
	col *= 1.0 - 0.34 * relief * ink(v - k, 0.05, p * 16.0) * near_;
	float e = min(min(q.y, face.z - q.y), min(q.x, face.w - q.x));
	return col * (face.x == 1.0 ? 1.0 + 0.16 * (1.0 - smoothstep(0.012, 0.012 + p, e)) * seen(0.03, p) : 1.0);
}

// ------------------------------------------------------------------------------------------------ walls and roofs

vec3 plaster(vec3 base, vec2 px, vec3 wp, vec3 n) {
	vec2 q;
	float up = 9.0;
	if (face.x < 0.5 || abs(n.y) > 0.7) {
		q = abs(n.y) > 0.7 ? wp.xz : (abs(n.x) > abs(n.z) ? wp.zy : wp.xy);
	} else if (abs(run.y) > 0.7) {
		up = run.y > 0.0 ? sp.x : face.w - sp.x;
		q = vec2(sp.y + face.y * 0.71, up);
	} else {
		up = sp.y;
		q = vec2(sp.x + face.y * 0.71, up);
	}
	if (face.x == 1.0 && abs(n.y) < 0.5) {          // (the panels of a round room are all alike but for the way they face)
		vec2 way = floor(n.xz * 6.0 + 0.5);
		q.x += h21(way + 30.0) * 60.0;
	}
	float p = max(px.x, px.y);
	vec3 col = base;
	if (p < 0.03) {
		// the sweep of the trowel: fans of three or four strokes, each wall a different hand
		for (int k = 0; k < 2; k++) {
			vec2 g = q / 0.62 + float(k) * vec2(0.47, 0.53);
			vec2 id = floor(g);
			vec2 h = h22(id + float(k) * 19.0);
			vec2 c = (g - id - 0.5) * 0.62;
			float a = h.x * 6.2832;
			vec2 d = vec2(c.x * cos(a) - c.y * sin(a), c.x * sin(a) + c.y * cos(a));
			float r = length(d + vec2(0.0, 0.34)) - 0.34;
			float mask = step(abs(r), 0.085) * smoothstep(0.26, 0.20, abs(d.x) + 0.6 * abs(r) + 0.05 * h.y) * step(0.25, h.y);
			float s = r * 34.0 + h.y * 3.0;
			float l = abs(fract(s) - 0.5);
			col *= 1.0 - 0.11 * relief * mask * ink(l, 0.07 + 0.05 * h11(floor(s) + h.x * 9.0), p * 34.0) * seen(1.0, p * 34.0);
			col *= 1.0 + 0.04 * relief * mask * step(0.0, r) * seen(0.1, p);
		}
		// hairlines where it has dried or the house has settled
		float w = vn2(q * 1.5 + 3.0) + 0.22 * vn2(q * 7.0) + 0.08 * vn2(q * 23.0);
		float where_ = smoothstep(0.66, 0.74, vn2(q * 0.55 + 21.0));
		float crack = ink(abs(w - 0.62), 0.0045, p * 2.6) * where_;
		col = mix(col, base * vec3(0.52, 0.46, 0.42), crack * 0.75);
		// here and there a piece has come away from the laths (unit -1: there are none, it is mud or stone underneath)
		vec2 hg = q / 1.55;
		vec2 hi = floor(hg);
		vec2 hh = h22(hi + 5.0);
		vec2 hc = (hg - hi - 0.3 - 0.4 * hh) * 1.55;
		float ha = atan(hc.y, hc.x);
		float hr = length(hc * vec2(0.8, 1.15)) - (0.085 + 0.075 * hh.y) * (1.0 + 0.42 * (vn2(vec2(ha * 1.9 + 9.0, hh.x * 40.0)) - 0.5) * 2.0);
		if (h11(hh.x * 77.0) > 0.90 && unit >= 0.0 && up > 0.25 && face.x > 0.5) {
			float lath = q.y * 24.0;
			vec3 under = vec3(0.40, 0.28, 0.18) * (0.85 + 0.3 * h11(floor(lath)));
			under = mix(under, vec3(0.13, 0.09, 0.07), ink(abs(fract(lath) - 0.5), 0.13, p * 24.0) * seen(1.0, p * 24.0));
			under = mix(under, base * 0.62, (1.0 - smoothstep(0.020, 0.020 + p, -hr)));
			col = mix(col, under, 1.0 - smoothstep(0.0, p, hr));
			col *= 1.0 + 0.07 * (1.0 - smoothstep(0.014, 0.014 + p, abs(hr - 0.014)));
		}
	}
	// boots, brooms and rain have been at the foot of it
	float foot = up + 0.10 * (vn2(vec2(q.x * 4.0, 2.0)) - 0.5) + 0.05 * (vn2(vec2(q.x * 15.0, 7.0)) - 0.5);
	col *= mix(vec3(1.0), vec3(0.90, 0.86, 0.81), 1.0 - smoothstep(0.50, 0.50 + p, foot));
	col *= mix(vec3(1.0), vec3(0.88, 0.83, 0.78), 1.0 - smoothstep(0.24, 0.24 + p, foot));
	vec2 sg = q * 16.0;
	vec2 sh = h22(floor(sg));
	float spot = 1.0 - smoothstep(0.16, 0.16 + p * 16.0, length(fract(sg) - 0.3 - 0.4 * sh));
	return col * (1.0 - 0.16 * spot * step(up * 1.3, h11(sh.x * 33.0) * 0.9) * seen(0.05, p));
}

// On a slab of roof x has to run up the slope, whichever its long side is.
vec2 up_slope(vec2 q, vec3 wp, vec3 n) {
	if (face.x == 1.0 && n.y < 0.97) {
		vec2 g = vec2(dFdx(sp.y), dFdy(sp.y)) * vec2(dFdx(wp.y), dFdy(wp.y));
		if (abs(run.y) < 0.12) {
			return vec2(g.x + g.y < 0.0 ? face.z - sp.y : sp.y, sp.x);
		}
		if (run.y < 0.0) {
			return vec2(face.w - sp.x, sp.y);
		}
	}
	return q;
}

vec3 roof(vec3 base, vec2 q, vec2 px) {
	// q.x runs up the slope. Round-ended tiles, each row lying over the one below
	float t = unit > 0.0 ? unit : 0.30;
	float n = face.x == 3.0 ? max(3.0, floor(face.z / t + 0.5)) : 0.0;
	float tw = n > 0.0 ? face.z / n : t;
	float p = max(px.x, px.y);
	float v = q.x / t;
	float row = floor(v);
	float fv = v - row;
	float u = q.y / tw + 0.5 * mod(row, 2.0);
	float fu = fract(u);
	float bow = fu * 2.0 - 1.0;
	float hem = 0.30 * bow * bow * bow * bow + 0.10 * bow * bow + 0.05 * (h21(vec2(floor(u), row)) - 0.5);
	bool under = fv < hem;
	if (under) {                       // the row below shows between the round ends, in their shadow
		row -= 1.0;
		u += 0.5;
	}
	float id = h21(vec2(n > 0.0 ? mod(floor(u), n) : floor(u), row));
	vec3 col = base * (0.80 + 0.36 * id);
	col *= mix(vec3(1.0), vec3(1.10, 0.96, 0.84), step(0.80, h11(id * 71.0)));
	float vis = seen(0.8, p / t);
	if (under) {
		return col * mix(0.84, 0.46, vis);
	}
	float side = min(fu, 1.0 - fu) * tw;
	col = mix(col, base * 0.34, ink(side, 0.006, px.y) * 0.8);
	col *= 1.0 + 0.20 * relief * (1.0 - smoothstep(0.07, 0.07 + p / t, fv - hem)) * vis;
	col *= 1.0 - 0.14 * smoothstep(0.80, 0.80 + p / t, fv) * vis;
	col *= 1.0 - 0.12 * ink(abs(fract(fu * 5.0 + id * 3.0) - 0.5), 0.05, px.y / tw * 5.0) * step(0.55, vn2(vec2(floor(fu * 5.0) + id * 91.0, v * 2.5))) * seen(1.0, px.y / tw * 5.0);
	return col;
}

vec3 thatch(vec3 base, vec2 q, vec2 px) {
	// q.x runs up the slope: straws, laid in layers with a ragged hem and a shadow under it
	float t = unit > 0.0 ? unit : 0.36;
	vec3 col = base;
	float lean = (vn2(q * vec2(1.3, 2.2)) - 0.5) * 0.05;
	float y = q.y + lean + (vn2(vec2(q.x * 4.0, q.y * 9.0)) - 0.5) * 0.012;
	float tuft = floor(y * 16.0);
	float tx = fract(y * 16.0) - 0.5;
	float row = 0.0;
	if (unit >= 0.0) {
		float v = q.x / t + 0.5 * tx * tx + 0.24 * h11(tuft * 1.9 + floor(q.x / t) * 7.0) + 0.10 * vn2(vec2(y * 70.0, 1.0));
		row = floor(v);
		float f = (v - row) * t;
		float p = px.x;
		col *= 1.0 - 0.46 * smoothstep(0.80, 0.80 + p / t, v - row) * seen(t * 0.4, p);
		col *= 1.0 + 0.15 * (1.0 - smoothstep(0.07, 0.07 + p, f)) * seen(t * 0.4, p);
	}
	float s = y * 78.0;
	float id = h21(vec2(floor(s), row + floor(q.x * 2.7 + h11(floor(s)) * 5.0) * 3.0));
	float vis = seen(1.0, px.y * 60.0);
	col *= 1.0 + relief * (0.46 * (id - 0.5)) * vis;
	col = mix(col, base * vec3(0.44, 0.38, 0.34), ink(min(fract(s), 1.0 - fract(s)), 0.10, px.y * 78.0) * step(0.45, id) * 0.75 * vis);
	// the bundles it was laid in, which can be told apart from across the green
	float b = y * 19.0 + 0.5 * vn2(vec2(q.x * 2.0, y * 5.0));
	float bid = h21(vec2(floor(b), row + floor(q.x * 1.6 + h11(floor(b)) * 7.0)));
	float bp = px.y * 19.0;
	col *= 1.0 + 0.20 * relief * (bid - 0.5) * seen(1.0, bp);
	col *= 1.0 - 0.30 * relief * ink(min(fract(b), 1.0 - fract(b)), 0.045 + 0.05 * bid, bp) * step(0.35, bid) * seen(1.0, bp);
	return col;
}

// Loose stalks lying anyhow: three layers of them, each at its own slant.
vec3 straw(vec3 base, vec2 q, vec2 px) {
	float t = unit > 0.0 ? unit : 0.30;          // how long they are
	float p = max(px.x, px.y);
	vec3 col = base * 0.60;
	float vis = seen(t * 0.22, p);
	for (int k = 0; k < 4; k++) {
		float a = 0.5 + float(k) * 0.83;
		vec2 g = vec2(q.x * cos(a) + q.y * sin(a), q.y * cos(a) - q.x * sin(a));
		float wide = t * 0.13;
		float row = floor(g.y / wide);
		float u = g.x / t + h11(row + float(k) * 31.0);
		float id = h21(vec2(floor(u), row + float(k) * 57.0));
		float d = abs(fract(g.y / wide) - 0.5) * wide;
		float half_ = wide * 0.40 * smoothstep(0.0, 0.10, min(fract(u), 1.0 - fract(u)));
		float on = (1.0 - smoothstep(half_, half_ + p, d)) * step(0.52, id);
		vec3 stalk = base * (0.60 + 0.52 * id) * (1.0 + 0.10 * step(0.0, fract(g.y / wide) - 0.5));
		col = mix(col, stalk, on);
		col *= 1.0 - 0.30 * ink(abs(d - half_), wide * 0.10, p) * on;
	}
	return mix(base * 0.93, col, vis);
}

// ------------------------------------------------------------------------------------------------ soft things

vec3 cloth(vec3 base, vec2 q, vec2 px) {
	float p = max(px.x, px.y);
	// threads over and under, close to; folds; and a hem with its stitches
	vec2 w = q * 95.0;
	vec2 wi = floor(w);
	float over = mod(wi.x + wi.y, 2.0);
	vec2 wf = abs(fract(w) - 0.5);
	vec3 col = base * (1.0 + (0.10 * (over - 0.5) - 0.10 * step(0.36, over > 0.5 ? wf.y : wf.x)) * relief * seen(1.0, p * 60.0));
	float slub = step(0.86, h11(wi.y * 0.37 + 5.0)) * step(0.45, vn2(vec2(q.x * 6.0, wi.y)));
	col *= 1.0 - 0.07 * slub * seen(0.02, p);
	float f = vn2(vec2(q.x * 0.9 + face.y, q.y * 4.6 + (vn2(q * 1.4) - 0.5) * 2.0));
	float fp = p * 7.0;
	col *= 1.0 - 0.11 * relief * smoothstep(0.62, 0.62 + 0.02 + fp, f);
	col *= 1.0 + 0.07 * relief * smoothstep(0.34, 0.34 - 0.02 - fp, f);
	if (face.x == 1.0 || face.x == 3.0) {
		float e = min(q.x, face.w - q.x);
		if (face.x == 1.0) {
			e = min(e, min(q.y, face.z - q.y));
		}
		float big = step(0.25, face.w) * step(0.12, face.z);
		col *= 1.0 - 0.10 * big * (1.0 - smoothstep(0.030, 0.030 + p, e));
		float dash = step(0.45, fract((q.x + q.y) * 32.0));
		col = mix(col, base * 0.55, big * dash * ink(abs(e - 0.030), 0.0025, p) * seen(0.012, p));
	}
	return col;
}

vec3 rug(vec3 base, vec2 q, vec2 px) {
	// a plait of rags, wound round and round and sewn to itself
	vec2 h = vec2(face.w, face.z) * 0.5;
	vec2 c = q - h;
	float k = h.y / max(h.x, 0.01);
	float r = length(c * vec2(k, 1.0));
	float a = atan(c.y, c.x * k);
	float p = max(px.x, px.y);
	float wide = unit > 0.0 ? unit : 0.055;
	float ring = floor(r / wide);
	float f = r / wide - ring;
	float girth = 6.2832 * (ring + 0.5) * wide;
	float n = max(4.0, floor(girth / (wide * 1.05)));
	float s = a / 6.2832 * n + abs(f - 0.5) * 1.1 + ring * 0.37;
	float id = h21(vec2(mod(floor(s), n), ring));
	float vis = seen(wide * 0.7, p);
	vec3 col = base * (1.0 + (id - 0.5) * 0.34 * relief * vis);
	col *= mix(vec3(1.0), vec3(1.12, 1.06, 0.92), step(0.82, id) * vis);
	float sf = fract(s);
	col *= 1.0 - 0.36 * relief * ink(min(sf, 1.0 - sf) * wide, wide * 0.055, p) * vis;
	col *= 1.0 - 0.52 * relief * ink(min(f, 1.0 - f) * wide, wide * 0.08, p);
	return col * (1.0 + 0.10 * smoothstep(0.25, 0.32, sf) * smoothstep(0.62, 0.55, sf) * vis);
}

vec3 wicker(vec3 base, vec2 q, vec2 px) {
	float t = unit > 0.0 ? unit : 0.045;
	vec2 g = vec2(q.x / t, q.y / (t * 1.7));
	vec2 id = floor(g);
	vec2 f = g - id - 0.5;
	float over = mod(id.x + id.y, 2.0);
	float p = max(px.x, px.y) / t;
	float vis = seen(1.0, p);
	// thin rods woven across, stakes that show between them
	vec3 col = base * (0.84 + 0.30 * h21(id));
	if (over > 0.5) {
		col *= 1.0 + 0.16 * smoothstep(0.02, 0.10 + p, f.x) * vis - 0.20 * smoothstep(0.30, 0.38 + p, abs(f.y)) * vis;
	} else {
		col *= 0.80 + 0.10 * vis * smoothstep(0.30, 0.24, abs(f.y));
	}
	return mix(col, base * 0.36, ink(0.5 - abs(f.x), 0.07, p) * 0.9 * vis);
}

vec3 net(vec3 base, vec2 q, vec2 px) {
	float t = unit > 0.0 ? unit : 0.085;
	vec2 g = vec2(q.x + q.y, q.x - q.y) / t;
	g += (vec2(vn2(q * 5.0), vn2(q * 5.0 + 7.0)) - 0.5) * 0.5;
	vec2 f = abs(fract(g) - 0.5);
	float p = max(px.x, px.y) / t * 1.4;
	float line = max(ink(f.x, 0.07, p), ink(f.y, 0.07, p));
	float knot = 1.0 - smoothstep(0.13, 0.13 + p, length(f));
	return mix(base * mix(0.62, 0.30, seen(1.0, p)), base * 1.12, max(line, knot));
}

vec3 rope(vec3 base, vec2 q, vec2 px) {
	float girth = max(face.x > 0.5 ? face.z : 0.12, 0.02);
	float s = q.x / (girth * 0.9) + q.y / girth;          // three strands, laid to the right
	s *= max(1.0, floor(girth / 0.12 + 0.5)) * 1.0;
	float p = (px.x / 0.9 + px.y) / girth;
	float f = fract(s);
	float vis = seen(1.0, p);
	vec3 col = base * (0.92 + 0.14 * h11(floor(s)) * vis);
	col *= 1.0 + 0.16 * smoothstep(0.30, 0.40, f) * smoothstep(0.75, 0.65, f) * vis;
	float y = fract(s * 4.0 + q.x * 9.0);
	col *= 1.0 - 0.14 * ink(abs(y - 0.5), 0.10, p * 4.0) * seen(1.0, p * 4.0);
	return mix(col, base * vec3(0.42, 0.36, 0.32), ink(min(f, 1.0 - f), 0.10, p) * 0.9 * vis);
}

vec3 leather(vec3 base, vec2 q, vec2 px) {
	float p = max(px.x, px.y);
	vec4 c = cells(q * 26.0 + face.y);
	vec3 col = base * (0.97 + 0.07 * c.w);
	col *= 1.0 - 0.16 * relief * ink(c.x, 0.05, p * 26.0) * seen(1.0, p * 26.0);
	float w = vn2(q * vec2(2.2, 5.0) + 3.0 + face.y) + 0.20 * vn2(q * 13.0);
	float crease = ink(abs(fract(w * 3.0) - 0.5), 0.035, p * 16.0) * step(0.45, vn2(q * 3.0 + 9.0));
	col *= 1.0 - 0.36 * relief * crease;
	col *= 1.0 + 0.12 * relief * smoothstep(0.66, 0.70 + p * 6.0, w);
	if (face.x == 1.0) {
		float e = min(min(q.y, face.z - q.y), min(q.x, face.w - q.x));
		col = mix(col, vec3(0.80, 0.68, 0.46), ink(abs(e - 0.018), 0.0028, p) * step(0.4, fract((q.x + q.y) * 36.0)) * seen(0.012, p) * step(0.10, face.z));
	}
	return col;
}

// ------------------------------------------------------------------------------------------------ hard things

vec3 metal(vec3 base, vec2 q, vec2 px) {
	float p = max(px.x, px.y);
	float t = unit > 0.0 ? unit : 0.055;
	// the hammer has been over every inch of it
	vec4 c = cells(q / t + face.y);
	float pp = p / t;
	float vis = seen(1.0, pp) * relief;
	vec3 col = base * (1.0 + 0.16 * (c.w - 0.5) * vis);
	col *= 1.0 + 0.20 * vis * smoothstep(0.24, 0.30 + pp, dot(c.yz, vec2(0.45, 0.75)));
	col *= 1.0 - 0.17 * vis * smoothstep(0.24, 0.30 + pp, -dot(c.yz, vec2(0.45, 0.75)));
	// scratches
	float s = q.y * 61.0 + q.x * 9.0;
	col *= 1.0 + 0.20 * ink(abs(fract(s) - 0.5), 0.05, p * 61.0) * step(0.80, vn2(vec2(q.x * 5.0, floor(s) * 3.3))) * seen(1.0, p * 61.0);
	if (face.x == 1.0) {
		float e = min(min(q.y, face.z - q.y), min(q.x, face.w - q.x));
		col = mix(col, base * 1.5 + 0.05, (1.0 - smoothstep(0.006, 0.006 + p, e)) * 0.55 * seen(0.02, p));
		if (face.z > 0.035 && face.z < 0.26 && face.w > face.z * 3.0) {          // a strap: riveted down
			float n = max(1.0, floor(face.w / 0.24 + 0.5));
			float gap = face.w / n;
			vec2 rv = vec2((fract(q.x / gap) - 0.5) * gap, q.y - face.z * 0.5);
			float rr = min(0.016, face.z * 0.20);
			float d = length(rv);
			col = mix(col, base * 0.42, (1.0 - smoothstep(rr * 1.35, rr * 1.35 + p, d)) * seen(rr * 2.0, p));
			col = mix(col, base * 1.25, (1.0 - smoothstep(rr, rr + p, d)) * seen(rr * 2.0, p));
			col = mix(col, base * 2.0 + 0.10, (1.0 - smoothstep(rr * 0.35, rr * 0.35 + p, length(rv - rr * vec2(0.3, 0.3)))) * seen(rr, p));
		}
	}
	return col;
}

vec3 pottery(vec3 base, vec2 px, vec3 wp) {
	// the potter's fingers went round it
	float y = face.x == 3.0 || (face.x > 0.5 && abs(run.y) > 0.7) ? sp.x : lp.y;
	float x = face.x > 0.5 ? sp.y : atan(lp.z, lp.x) * 0.2;
	float p = max(px.x, px.y);
	float h = y * 34.0 + 0.55 * (vn2(vec2(x * 3.0, y * 5.0)) - 0.5);
	float k = floor(h);
	float f = h - k;
	float vis = seen(1.0, p * 34.0);
	float deep = h11(k * 3.1 + face.y);
	vec3 col = base * (1.0 + 0.09 * (deep - 0.5));
	col *= 1.0 - 0.24 * relief * ink(min(f, 1.0 - f), 0.05 + 0.08 * deep, p * 34.0) * vis;
	col *= 1.0 + 0.10 * relief * smoothstep(0.12, 0.2, f) * smoothstep(0.42, 0.34, f) * vis;
	vec2 sg = vec2(x, y) * 26.0;
	vec2 sh = h22(floor(sg));
	float grog = 1.0 - smoothstep(0.10, 0.10 + p * 26.0, length(fract(sg) - 0.3 - 0.4 * sh));
	return col * (1.0 - 0.25 * grog * step(0.78, h11(sh.y * 51.0)) * seen(1.0, p * 26.0));
}

vec3 earth(vec3 base, vec2 q, vec2 px) {
	float p = max(px.x, px.y);
	vec4 c = cells(q * 7.0);
	vec3 col = base * (0.86 + 0.24 * c.w);
	col *= 1.0 + 0.13 * smoothstep(0.10, 0.16 + p * 7.0, dot(c.yz, vec2(0.4, 0.8))) * seen(1.0, p * 7.0);
	col *= 1.0 - 0.36 * ink(c.x, 0.05, p * 7.0) * seen(1.0, p * 7.0);
	vec4 s = cells(q * 3.1 + 40.0);
	float r = length(s.yz * vec2(1.0, 1.4));
	float peb = step(0.66, s.w) * (1.0 - smoothstep(0.13 + 0.1 * h11(s.w * 91.0), 0.15 + 0.1 * h11(s.w * 91.0) + p * 3.1, r));
	vec3 grey = mix(vec3(0.46, 0.42, 0.38), base * 1.5, h11(s.w * 17.0)) * (s.z > 0.0 ? 1.12 : 0.84);
	return mix(col, grey, peb * 0.9);
}

vec3 sand(vec3 base, vec2 q, vec2 px) {
	float p = max(px.x, px.y);
	float w = q.y * 6.5 + (vn2(q * vec2(0.8, 0.5)) - 0.5) * 7.0 + (vn2(q * 2.7) - 0.5) * 1.1;
	float f = fract(w);
	float vis = seen(1.0, p * 8.0);
	vec3 col = base * (1.0 + 0.07 * smoothstep(0.08, 0.20, f) * smoothstep(0.60, 0.40, f) * vis);
	col *= 1.0 - 0.15 * ink(min(f, 1.0 - f), 0.06 + 0.06 * vn2(q * 2.0), p * 8.0) * vis;
	vec2 g = q * 24.0;
	vec2 h = h22(floor(g));
	return col * (1.0 - 0.22 * step(0.86, h.x) * (1.0 - smoothstep(0.14, 0.14 + p * 24.0, length(fract(g) - 0.3 - 0.4 * h))) * seen(1.0, p * 24.0));
}

vec3 turf(vec3 base, vec2 q, vec2 px) {
	float p = max(px.x, px.y);
	vec3 col = base * 0.86;
	for (int k = 0; k < 3; k++) {                // short blades, in rows that lean over each other
		vec2 g = q * vec2(16.0, 7.0) + float(k) * vec2(0.37, 0.41);
		g.x += (h11(floor(g.y) + float(k) * 9.0) - 0.5) + (fract(g.y) - 0.5) * 0.5 * (h21(vec2(floor(g.x), floor(g.y))) - 0.5);
		vec2 id = floor(g);
		vec2 f = g - id;
		float h = h21(id + float(k) * 71.0);
		float w = 0.30 * (1.0 - f.y) * step(0.25, h);
		col = mix(col, base * (0.80 + 0.46 * h), (1.0 - smoothstep(w, w + p * 16.0, abs(f.x - 0.5))) * step(0.01, w));
	}
	return mix(base * 0.95, col, seen(0.12, p));
}

// Land painted by its vertices: where it is green it is short turf, where it is not it has been walked on. The edge between the
// two is ragged, as grass leaves it.
vec3 ground(vec3 base, vec2 q, vec2 px, float slope) {
	float p = max(px.x, px.y);
	float green = base.g - max(base.r, base.b);
	float lump = vn2(q * 0.9) * 0.55 + vn2(q * 4.1) * 0.30 + vn2(q * 13.0) * 0.15 - 0.5;
	float turf_ = smoothstep(-0.006, 0.006 + p * 0.05, green + lump * 0.09 * step(abs(green), 0.07));
	vec3 col = base * (1.0 + 0.10 * lump);
	if (turf_ > 0.01) {
		vec3 g = base;
		float near_ = seen(0.10, p);
		for (int k = 0; k < (near_ > 0.0 ? 2 : 0); k++) {                // tufts, leaning every way
			vec2 w = q * vec2(9.0, 4.2) + float(k) * vec2(0.37, 0.41);
			w.x += (h11(floor(w.y) + float(k) * 9.0) - 0.5) * 2.0;
			vec2 id = floor(w);
			vec2 f = w - id;
			float h = h21(id + float(k) * 71.0);
			float mid = 0.5 + (h - 0.5) * 0.5 * f.y;
			float half_ = 0.24 * (1.0 - f.y);
			g = mix(g, base * (h > 0.5 ? 1.13 : 0.84), (1.0 - smoothstep(half_, half_ + p * 9.0, abs(f.x - mid))) * step(0.42, h) * step(0.03, half_) * near_);
		}
		g *= 1.0 - 0.09 * smoothstep(0.02, 0.05 + p * 0.3, lump) + 0.05 * smoothstep(-0.10, -0.13 - p * 0.3, lump);
		col = mix(col, g, turf_);
	}
	if (turf_ < 0.99) {
		vec3 d = base * (1.0 - 0.08 * smoothstep(0.06, 0.09 + p * 0.3, lump) + 0.05 * smoothstep(-0.08, -0.11 - p * 0.3, lump));
		// stones trodden into it, big ones few and small ones many
		for (int k = 0; k < 2; k++) {
			float t = k == 0 ? 1.7 : 6.0;
			if (seen(0.4, p * t) <= 0.0) {
				break;
			}
			vec4 c = cells(q * t + float(k) * 31.0);
			float r = 0.12 + 0.14 * h11(c.w * 91.0);
			float a = c.w * 40.0;
			vec2 e = vec2(c.y * cos(a) + c.z * sin(a), (c.z * cos(a) - c.y * sin(a)) * 1.4);
			float on = (1.0 - smoothstep(r, r + p * t, length(e))) * step(k == 0 ? 0.80 : 0.66, c.w) * seen(0.4, p * t);
			d *= 1.0 - 0.22 * (1.0 - smoothstep(r + 0.03, r + 0.05 + p * t, length(e + vec2(0.02, 0.05)))) * step(k == 0 ? 0.80 : 0.66, c.w) * seen(0.4, p * t);
			d = mix(d, mix(base, vec3(dot(base, vec3(0.34))), 0.55) * (c.z > 0.02 ? 0.90 : 1.16), on);
		}
		// dried cracks, wheel marks worn into nothing
		float w2 = vn2(q * 1.1 + 5.0) + 0.25 * vn2(q * 5.0);
		d *= 1.0 - 0.20 * ink(abs(w2 - 0.62), 0.006, p * 2.0) * smoothstep(0.52, 0.60, vn2(q * 0.35 + 9.0));
		col = mix(d, col, turf_);
	}
	return mix(base * (1.0 + 0.10 * lump), col, smoothstep(0.55, 0.75, slope));
}

// ------------------------------------------------------------------------------------------------ which it is

vec3 surface(vec3 base, vec3 wp, vec3 n, inout float groove) {
	vec2 q = face.x > 0.5 ? sp : bare_frame();
#if KIND == MASONRY || KIND == FLAGS
	q = wall_frame(wp, n, max(unit, 0.05) * 2.0);
#endif
#if KIND == ROOF || KIND == THATCH
	q = up_slope(q, wp, n);
#endif
#if KIND == EARTH || KIND == SAND || KIND == TURF || KIND == GROUND
	q = abs(n.y) > 0.5 ? wp.xz : (abs(n.x) > abs(n.z) ? wp.zy : wp.xy);
#endif
#if KIND == PLASTER || KIND == STONE || KIND == POTTERY
	vec2 px = vec2(max(length(dFdx(wp)), length(dFdy(wp))));
	px *= 0.6;
#else
	vec2 px = max(abs(dFdx(q)), abs(dFdy(q))) + 0.00001;
#endif
#if KIND == WOOD
	return wood(base, q, px, false, groove);
#elif KIND == PAINT
	return wood(base, q, px, true, groove);
#elif KIND == STONE
	return stone(base, px, groove);
#elif KIND == MASONRY
	return masonry(base, q, px, max(unit, 0.05), groove);
#elif KIND == FLAGS
	return flags(base, q, px, unit > 0.0 ? unit : 0.6, groove);
#elif KIND == PLASTER
	return plaster(base, px, wp, n);
#elif KIND == ROOF
	return roof(base, q, px);
#elif KIND == SLATE
	return slate(base, q, px);
#elif KIND == THATCH
	return thatch(base, q, px);
#elif KIND == STRAW
	return straw(base, q, px);
#elif KIND == CLOTH
	return cloth(base, q, px);
#elif KIND == RUG
	return rug(base, q, px);
#elif KIND == WICKER
	return wicker(base, q, px);
#elif KIND == ROPE
	return rope(base, q, px);
#elif KIND == LEATHER
	return leather(base, q, px);
#elif KIND == METAL
	return metal(base, q, px);
#elif KIND == POTTERY
	return pottery(base, px, wp);
#elif KIND == EARTH
	return earth(base, q, px);
#elif KIND == SAND
	return sand(base, q, px);
#elif KIND == TURF
	return turf(base, q, px);
#elif KIND == BARK
	return bark(base, q, px, groove);
#elif KIND == NET
	return net(base, q, px);
#elif KIND == GROUND
	return ground(base, q, px, n.y);
#else
	return charred(base, q, px, groove);
#endif
}

// Moss from the ground up, in cushions with an edge to them; it starts in the joints.
vec3 mossy(vec3 col, vec3 wp, vec3 moss_, float amount, float groove) {
	float low = smoothstep(1.7, 0.0, wp.y) * amount;
	if (low < 0.02) {
		return col;
	}
	vec2 a = wp.xy * 1.3 + wp.z * 0.9;
	float lump = vn2(a) * 0.62 + vn2(wp.zy * 5.3 + wp.x * 5.0) * 0.26 + vn2(wp.xy * 17.0 + wp.z * 17.0) * 0.12;
	float t = low * 0.62 + groove * 0.10 - lump;
	float on = smoothstep(0.0, 0.025, t);
	vec3 m = moss_ * (0.72 + 0.5 * step(0.5, vn2(wp.xy * 26.0 + wp.z * 26.0)) + 0.25 * smoothstep(0.03, 0.05, t));
	return mix(col, m, on * 0.9);
}
