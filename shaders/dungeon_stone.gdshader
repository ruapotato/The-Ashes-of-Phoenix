// The stone of the first three dungeons, each in a language of its own (Dungeon.stone_mat puts "#define STYLE n" in):
//   1 the Sanctum: dressed temple stone. Square flags with a small inset stone at every corner, worn and veined; walls of
//     drafted ashlar in tall and short courses; trim of pale veined stone in voussoirs and drums.
//   2 the Shrine: a temple the lake came into. Glazed fish-scale tiles; walls of pillowed, water-worn blocks with the tide
//     line on them, algae running down from the joints and shells at the foot; trim of shell-stone.
//   3 the Forge: soot-black brick in English bond, floors of riveted iron plates and herringbone brick; trim of riveted iron.
// part: 0 the floor stone (and the pillars and blocks made of it), 1 the walls (and corridor floors), 2 trim.
// Cel-shaded like toon.gdshader; everything is laid out in metres by where it is, or by the piece's own frame (MeshKit).
shader_type spatial;
//RENDER_MODE
//STYLE
#ifndef STYLE
#define STYLE 1
#endif

uniform vec3 albedo : source_color = vec3(0.7, 0.6, 0.45);
uniform int part = 0;
uniform vec3 moss : source_color = vec3(0.24, 0.36, 0.16);
uniform float moss_amount = 0.0;
uniform float moss_turn = 0.0;     // 1 on a wall that runs along x = -z (see Dungeon.across)
uniform float shade_soft = 0.06;
uniform float rim = 0.0;
uniform float detail = 1.0;        // 0 (Low graphics): the finest work is left out

#define KIND 99
#include "res://shaders/surface.gdshaderinc"

varying vec3 wp;
varying vec3 wn;
varying float gloss;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
#include "res://shaders/surface_vertex.gdshaderinc"
}

// How far inside a rounded box a point is: p from its middle, h half its size, r how round its corners are.
float inside(vec2 p, vec2 h, float r) {
	vec2 e = abs(p) - h + r;
	return r - length(max(e, 0.0)) - min(max(e.x, e.y), 0.0);
}

// Courses of blocks, alternately `tall` and `low` high, the blocks of each about `lt` and `ls` long (every two split at
// random). p: from the block's middle, h: half its size. `around`: how many fit round a column.
float lay(vec2 q, float tall, float low, float lt, float ls, float around, out vec2 p, out vec2 h) {
	float per = tall + low;
	float pr = floor(q.y / per);
	float fr = q.y - pr * per;
	float up = step(tall, fr);
	float row = pr * 2.0 + up;
	float hy = 0.5 * mix(tall, low, up);
	float y = fr - up * tall - hy;
	float l = mix(lt, ls, up);
	float u = q.x / (2.0 * l) + h11(row * 5.7 + 1.3);
	float pc = floor(u);
	float key = mod(pc, around);
	float cut = 0.5 + (h21(vec2(key, row)) - 0.5) * 0.36;
	float rt = step(cut, u - pc);
	float hx = l * mix(cut, 1.0 - cut, rt);
	p = vec2((u - pc) * 2.0 * l - rt * cut * 2.0 * l - hx, y);
	h = vec2(hx, hy);
	return h21(vec2(key * 2.0 + rt, row + 17.0));
}

// How many blocks go round a column, if this is one.
float round_count(float l) {
	return face.x == 3.0 && abs(run.y) > 0.7 ? max(1.0, floor(face.z / (2.0 * l) + 0.5)) : 100000.0;
}

// The joint between two pieces of trim: 0..1, drawn across the piece's length every `l` metres.
float piece_joint(float s, float l, float px) {
	return ink(abs(fract(s / l + 0.5) - 0.5) * l, 0.006, px);
}

// Where a trim piece is cut, and how long its pieces are: drums up a column, voussoirs round an arch, blocks along a beam.
vec2 trim_cut(vec3 p3) {
	if (face.x == 3.0) {
		return abs(run.y) > 0.7 ? vec2(p3.y, 0.72) : vec2(sp.x, 0.58);
	}
	if (face.x == 1.0) {
		// along the piece's longer side
		bool along = face.w >= face.z;
		bool up = along ? abs(run.y) > 0.7 : abs(run.y) < 0.3 && abs(wn.y) < 0.6;
		return vec2(along ? sp.x : sp.y, up ? 0.62 : 1.15);
	}
	return vec2(0.0, 0.0);
}

// Thin veins that wander through a stone.
float veins(vec2 q, float seed, float px) {
	float v = vn2(q * 1.1 + seed) * 0.7 + vn2(q * 3.1 + seed * 2.0) * 0.3;
	return ink(abs(v - 0.5), 0.008, px * 1.6) * seen(0.02, px);
}

// ============================================================================================ 1: the Sanctum
#if STYLE == 1
vec3 sanctum_floor(vec3 base, vec2 q, float p, inout float groove, inout float gl) {
	if (part == 1) {
		// the corridors: long flags in a running bond
		vec2 bp;
		vec2 bh;
		float id = lay(q.yx, 0.9, 0.9, 0.85, 0.85, 100000.0, bp, bh);
		float d = inside(bp, bh, 0.03);
		vec3 col = stone_face(base, bp, bh, d, id, q, p, 1.0, groove);
		float j = (1.0 - smoothstep(-p * 0.5, p * 0.5, d - 0.010)) * clamp(0.05 / max(p, 0.0001), 0.35, 1.0);
		groove = max(groove, j);
		return mix(col, base * 0.42, j);
	}
	// the halls: square flags, and at every corner a small stone set in on the diagonal, red and dark by turns
	float s = 1.5;
	vec2 g = (q + (vec2(vn2(q * 0.9), vn2(q * 0.9 + 17.0)) - 0.5) * 0.035) / s;
	vec2 cell = floor(g);
	vec2 f = (g - cell - 0.5) * s;
	vec2 cn = (fract(g + 0.5) - 0.5) * s;
	float dia = (abs(cn.x) + abs(cn.y)) * 0.7071;
	float r = 0.23;
	float df = min(inside(f, vec2(0.5 * s), 0.05), dia - r);
	float di = r - dia;
	bool set_in = di > 0.0;
	vec2 corner = floor(g + 0.5);
	float id = set_in ? h21(corner + 40.0) : h21(cell);
	vec3 col;
	if (set_in) {
		bool red = mod(corner.x + corner.y, 2.0) < 0.5;
		vec3 c2 = red ? base * vec3(0.78, 0.46, 0.36) : base * vec3(0.44, 0.44, 0.50);
		col = stone_face(c2, cn, vec2(r), di, id, q, p, 0.6, groove);
	} else {
		col = stone_face(base, f, vec2(0.5 * s), df, id, q, p, 1.2, groove);
		if (detail > 0.5 && id > 0.45) {
			col *= 1.0 - 0.16 * veins(q + id * 9.0, id * 31.0, p);
		}
		// feet have worn the middle of each flag smooth and a little paler
		col *= 1.0 + 0.05 * smoothstep(0.55 * s, 0.1, length(f));
	}
	float d = set_in ? di : df;
	float j = (1.0 - smoothstep(-p * 0.5, p * 0.5, d - 0.009)) * clamp(0.045 / max(p, 0.0001), 0.35, 1.0);
	groove = max(groove, j);
	return mix(col, base * vec3(0.42, 0.38, 0.36), j);
}

vec3 sanctum_wall(vec3 base, vec2 q, float p, inout float groove, inout float gl) {
	// drafted ashlar: a tooled margin round every block and a pecked face inside it; columns are built of drums
	bool drums = part == 0 && face.x == 3.0;
	float lt = drums ? 40.0 : 0.82;
	vec2 bp;
	vec2 bh;
	float id = lay(q, 0.58, 0.30, lt, drums ? 40.0 : 0.56, round_count(lt), bp, bh);
	float d = inside(bp, bh, 0.025);
	vec3 col = base * (0.88 + 0.22 * id);
	col *= mix(vec3(1.0), id < 0.5 ? vec3(1.05, 0.99, 0.92) : vec3(0.95, 0.99, 1.04), 0.6 * step(0.6, h11(id * 77.0)));
	float m = 0.055;
	float margin = 1.0 - smoothstep(m - p * 0.5, m + p * 0.5, d);
	float pecked = vn2(q * 34.0 + id * 5.0);
	col *= mix(0.95 + 0.09 * mix(0.5, pecked, seen(0.03, p)), 1.04, margin);
	col *= 1.0 - 0.10 * ink(abs(d - m), 0.004, p) * seen(0.02, p);
	// light on the upper edge, shade under the lower one
	float lip = 1.0 - smoothstep(0.02, 0.02 + p, d);
	col *= 1.0 + lip * (bp.y > 0.0 ? 0.10 : -0.14) * seen(0.03, p);
	if (detail > 0.5 && p < 0.03) {
		vec2 dir = vec2(cos(id * 40.0), sin(id * 40.0));
		float cr = abs(dot(bp, dir) + 0.12 * (vn2(q * 5.0 + id * 31.0) - 0.5) + 0.03 * (vn2(q * 17.0) - 0.5));
		float crack = ink(cr, 0.0035, p) * step(0.93, h11(id * 13.0)) * step(0.03, d) * step(dot(bp, vec2(-dir.y, dir.x)), 0.0);
		groove = max(groove, crack);
		col = mix(col, base * 0.45, crack * 0.8);
	}
	float j = (1.0 - smoothstep(-p * 0.5, p * 0.5, d - 0.007)) * clamp(0.04 / max(p, 0.0001), 0.35, 1.0);
	groove = max(groove, j);
	return mix(col, base * vec3(0.44, 0.40, 0.38), j);
}

vec3 sanctum_trim(vec3 base, vec2 q, vec3 p3, float p, inout float groove, inout float gl) {
	// pale stone with a cloud and a vein in it, cut in drums, voussoirs and blocks
	vec3 col = base * (1.06 + 0.10 * (vn2(q * 0.9 + 3.0) - 0.5));
	if (detail > 0.5) {
		col *= 1.0 - 0.13 * veins(q, face.y * 3.0, p);
	}
	vec2 c = trim_cut(p3);
	if (c.y > 0.0) {
		float j = piece_joint(c.x, c.y, p) * clamp(0.03 / max(p, 0.0001), 0.4, 1.0);
		groove = max(groove, j);
		col = mix(col, base * 0.48, j);
	}
	return col;
}
#endif

// ============================================================================================ 2: the Shrine
#if STYLE == 2
// Fish-scale tiles, `r` across each, rows overlapping: the nearer row lies on the one behind.
vec3 scales(vec3 base, vec2 q, float p, float r, inout float groove, inout float gl) {
	vec2 g = q / r;
	float row = floor(g.y);
	// the circle of this row and of the one below, each centred on its row's foot, every other row shifted half a tile
	float o0 = mod(row, 2.0) * 0.5;
	float o1 = mod(row + 1.0, 2.0) * 0.5;
	vec2 c1 = vec2((floor(g.x * 0.5 + o1) + 0.5 - o1) * 2.0, row);
	vec2 c0 = vec2((floor(g.x * 0.5 + o0) + 0.5 - o0) * 2.0, row + 1.0);
	float d1 = length(g - c1);
	float d0 = length(g - c0);
	bool front = d1 < 1.0;
	float d = (front ? 1.0 - d1 : min(1.0 - d0, d1 - 1.0)) * r;
	vec2 c = front ? c1 : c0;
	float id = h21(c + 7.0);
	// three glazes, not quite even; the glaze pools darker at the rim
	vec3 glaze = id < 0.45 ? base * vec3(0.78, 1.04, 1.10) : (id < 0.85 ? base * vec3(0.60, 0.86, 0.84) : base * vec3(1.12, 1.10, 0.98));
	glaze *= 0.92 + 0.16 * h11(id * 71.0);
	vec2 from = (g - c) * r;
	glaze *= 1.0 - 0.18 * smoothstep(0.25 * r, 0.0, d) * seen(0.05, p);
	glaze *= 1.0 + 0.10 * smoothstep(0.0, r, from.y) * seen(0.05, p);
	// a few are cracked or lost, and the stone shows
	float lost = step(0.955, h11(id * 39.0));
	glaze = mix(glaze, base * 0.55, lost);
	float j = (1.0 - smoothstep(-p * 0.5, p * 0.5, d - 0.010)) * clamp(0.04 / max(p, 0.0001), 0.3, 1.0);
	groove = max(groove, j);
	gl = (1.0 - j) * (1.0 - lost) * 0.9;
	float far = smoothstep(0.35, 0.8, p / (0.2 * r));
	vec3 col = mix(glaze, base * vec3(0.46, 0.54, 0.54), j);
	return mix(col, base * vec3(0.74, 0.96, 0.96), far);
}

vec3 shrine_floor(vec3 base, vec2 q, float p, inout float groove, inout float gl) {
	if (part == 1) {
		// corridors and the tops of walls: big worn squares set on the diagonal
		vec2 d2 = vec2(q.x + q.y, q.x - q.y) * 0.7071;
		vec2 g = d2 / 1.1;
		vec2 f = (fract(g) - 0.5) * 1.1;
		float id = h21(floor(g) + 3.0);
		float d = inside(f, vec2(0.55), 0.06);
		vec3 col = stone_face(base, f, vec2(0.55), d, id, q, p, 0.9, groove);
		float j = (1.0 - smoothstep(-p * 0.5, p * 0.5, d - 0.014)) * clamp(0.05 / max(p, 0.0001), 0.35, 1.0);
		groove = max(groove, j);
		gl = 0.35 * (1.0 - j);
		return mix(col, base * vec3(0.40, 0.46, 0.44), j);
	}
	return scales(base, q, p, 0.27, groove, gl);
}

vec3 shrine_wall(vec3 base, vec2 q, float p, float y, inout float groove, inout float gl) {
	// blocks of uneven courses, their edges eaten and worn round by the water
	bool drums = part == 0 && face.x == 3.0;
	float lt = drums ? 40.0 : 0.62;
	vec2 bp;
	vec2 bh;
	float id = lay(q, 0.52, 0.38, lt, drums ? 40.0 : 0.48, round_count(lt), bp, bh);
	float d = inside(bp, bh, 0.07);
	d += (vn2(q * 9.0) - 0.5) * 0.035 * seen(0.03, p) + (vn2(q * 27.0) - 0.5) * 0.012 * seen(0.01, p);
	vec3 col = base * (0.84 + 0.28 * id);
	col *= mix(vec3(1.0), vec3(0.93, 1.02, 1.03), step(0.5, h11(id * 23.0)));
	// the face swells to its middle, and the light lies on its upper side
	float swell = smoothstep(0.0, 0.10, d);
	col *= 0.90 + 0.10 * swell + 0.06 * bp.y / max(bh.y, 0.01) * seen(0.05, p);
	col *= 1.0 + 0.05 * (vn2(q * 14.0 + id * 3.0) - 0.5) * seen(0.02, p);
	// on the walls, the tide line: a crust of lime on it, and below it the stone darker and greener
	float under = 0.0;
	if (part == 1) {
		float line = 1.15 + 0.05 * sin(q.x * 1.3) + 0.025 * sin(q.x * 4.1 + 1.0);
		under = smoothstep(line + 0.015, line - 0.015, y);
		col = mix(col, col * vec3(0.72, 0.84, 0.80), under);
		float crust = ink(abs(y - line - 0.02), 0.018 + 0.010 * vn2(q * 6.0), p);
		col = mix(col, base * vec3(1.30, 1.32, 1.22), crust * 0.7 * seen(0.02, p));
	}
	// water ran down from the joints and left dark streaks, narrow, one here and there
	if (detail > 0.5) {
		float slot = floor(q.x * 5.0);
		float hs = h11(slot * 7.3 + floor(q.y / 0.9) * 3.1);
		float xin = abs(fract(q.x * 5.0) - 0.5) / 5.0;
		float wide = 0.010 + 0.016 * hs;
		float top = 0.9 * (floor(q.y / 0.9) + 1.0);
		float len_ = 0.25 + 0.6 * h11(hs * 91.0);
		float along = clamp((top - q.y) / len_, 0.0, 1.0);
		float streak = ink(xin, wide * (1.0 - along * 0.8), p) * step(0.62, hs) * step(q.y, top) * (1.0 - smoothstep(0.7, 1.0, along));
		col = mix(col, mix(moss, base, 0.35) * 0.55, streak * 0.75 * seen(0.03, p));
		// limpets in the lowest courses, in little colonies
		if (part == 1) {
			vec2 sg = q * 8.0;
			vec2 sh = h22(floor(sg) + 2.0);
			float rr = length(fract(sg) - 0.3 - 0.4 * sh);
			float colony = step(0.55, vn2(q * 1.7 + 4.0)) * smoothstep(0.75, 0.35, y);
			float lim = (1.0 - smoothstep(0.12, 0.12 + p * 8.0, rr)) * step(0.55, sh.x) * colony * step(0.02, d);
			vec3 shellc = base * vec3(1.15, 1.10, 0.95) * (1.0 - 0.35 * smoothstep(0.04, 0.12, rr));
			col = mix(col, shellc, lim * seen(0.05, p));
		}
	}
	float j = (1.0 - smoothstep(-p * 0.5, p * 0.5, d - 0.012)) * clamp(0.05 / max(p, 0.0001), 0.35, 1.0);
	groove = max(groove, j);
	gl = under * 0.45 * (1.0 - j);
	return mix(col, base * vec3(0.30, 0.38, 0.38), j);
}

vec3 shrine_trim(vec3 base, vec2 q, vec3 p3, float p, inout float groove, inout float gl) {
	// shell-stone: broken shells packed together and turned to rock
	vec3 col = base * (1.08 + 0.08 * (vn2(q * 1.3) - 0.5));
	if (detail > 0.5 && p < 0.02) {
		vec4 c = cells(q * 11.0);
		float bit = step(0.55, c.w);
		float edge = 1.0 - smoothstep(0.05, 0.05 + p * 11.0, c.x);
		col *= 1.0 + (bit * 0.12 - edge * 0.10) * seen(0.09, p);
		vec2 pg = q * 23.0;
		vec2 ph = h22(floor(pg) + 5.0);
		float pit = (1.0 - smoothstep(0.12, 0.12 + p * 23.0, length(fract(pg) - 0.25 - 0.5 * ph))) * step(0.70, ph.y);
		col *= 1.0 - 0.22 * pit * seen(0.04, p);
	}
	vec2 c2 = trim_cut(p3);
	if (c2.y > 0.0) {
		float j = piece_joint(c2.x, c2.y, p) * clamp(0.03 / max(p, 0.0001), 0.4, 1.0);
		groove = max(groove, j);
		col = mix(col, base * 0.45, j);
	}
	return col;
}
#endif

// ============================================================================================ 3: the Forge
#if STYLE == 3
// One brick's face: p from its middle, h half its size, d how far inside its edge. Fired unevenly: red, brown, grey and a few
// burnt nearly black.
vec3 brick(vec3 base, vec2 p, vec2 h, float d, float id, vec2 q, float px) {
	float kind = h11(id * 53.0);
	vec3 tone = kind < 0.35 ? vec3(1.22, 0.86, 0.74) : (kind < 0.70 ? vec3(1.00, 0.86, 0.80) : (kind < 0.90 ? vec3(0.80, 0.78, 0.82) : vec3(0.48, 0.44, 0.48)));
	vec3 col = base * tone * (0.84 + 0.30 * id);
	col *= 1.0 - 0.12 * smoothstep(0.018, 0.0, d) * seen(0.02, px);
	col *= 1.0 + 0.10 * (vn2(q * 21.0 + id * 7.0) - 0.5) * seen(0.03, px);
	return col;
}

vec3 forge_wall(vec3 base, vec2 q, float p, float y, inout float groove, inout float gl) {
	// English bond: a course of stretchers, a course of headers
	float c = 0.125;
	float row = floor(q.y / c);
	float head = mod(row, 2.0);
	float l = head > 0.5 ? 0.18 : 0.36;
	float around = face.x == 3.0 && abs(run.y) > 0.7 ? max(1.0, floor(face.z / l + 0.5)) : 100000.0;
	float u = q.x / l + head * 0.5;
	float cx = mod(floor(u), around);
	vec2 bp = vec2((fract(u) - 0.5) * l, (q.y / c - row - 0.5) * c);
	vec2 bh = vec2(0.5 * l, 0.5 * c);
	float id = h21(vec2(cx, row) + 11.0);
	float d = inside(bp, bh, 0.010);
	vec3 col = brick(base, bp, bh, d, id, q, p);
	// soot: a film over everything, thicker the higher it goes, and climbing in tongues from the fires
	float tongue = vn2(vec2(q.x * 0.45, y * 0.10 + 3.0)) * 0.65 + vn2(vec2(q.x * 1.7, y * 0.3)) * 0.35;
	float black = smoothstep(0.0, 0.08, tongue - 0.62 + (y - 2.6) * 0.10) * 0.75 + smoothstep(1.0, 6.5, y) * 0.25;
	col = mix(col, col * vec3(0.24, 0.22, 0.23), clamp(black, 0.0, 1.0));
	// the heat has been at the bottom courses
	col = mix(col, col * vec3(0.80, 0.68, 0.82), smoothstep(0.9, 0.0, y) * 0.5);
	float j = (1.0 - smoothstep(-p * 0.5, p * 0.5, d - 0.011)) * clamp(0.035 / max(p, 0.0001), 0.3, 1.0);
	groove = max(groove, j);
	vec3 mortar = base * vec3(0.34, 0.32, 0.32) * mix(1.0, 0.55, clamp(black, 0.0, 1.0));
	return mix(col, mortar, j);
}

// Herringbone: bricks twice as long as wide, `w` wide.
vec3 herring(vec3 base, vec2 q, float p, float w, inout float groove, inout float gl) {
	vec2 g = q / w;
	vec2 cc = floor(g);
	float t = mod(cc.x - cc.y, 4.0);
	vec2 lo;
	vec2 sz;
	if (t < 0.5) {
		lo = cc;
		sz = vec2(2.0, 1.0);
	} else if (t < 1.5) {
		lo = cc - vec2(1.0, 0.0);
		sz = vec2(2.0, 1.0);
	} else if (t < 2.5) {
		lo = cc - vec2(0.0, 1.0);
		sz = vec2(1.0, 2.0);
	} else {
		lo = cc;
		sz = vec2(1.0, 2.0);
	}
	vec2 bp = (g - lo - sz * 0.5) * w;
	vec2 bh = sz * 0.5 * w;
	float id = h21(lo + 5.0);
	float d = inside(bp, bh, 0.012);
	vec3 col = brick(base * vec3(1.05, 0.90, 0.85), bp, bh, d, id, q, p);
	float j = (1.0 - smoothstep(-p * 0.5, p * 0.5, d - 0.010)) * clamp(0.035 / max(p, 0.0001), 0.3, 1.0);
	groove = max(groove, j);
	float far = smoothstep(0.35, 0.8, p / (0.15 * w));
	return mix(mix(col, base * 0.40, j), base * 0.86, far);
}

// Cast-iron deck plates with a rim and a row of rivets round each.
vec3 plates(vec3 base, vec2 q, float p, inout float groove, inout float gl) {
	float s = 1.25;
	vec2 g = q / s;
	vec2 cell = floor(g);
	vec2 f = (g - cell - 0.5) * s;
	float id = h21(cell + 9.0);
	float d = inside(f, vec2(0.5 * s), 0.02);
	float lum = dot(base, vec3(0.30, 0.55, 0.15));
	vec3 iron = mix(base, vec3(lum) * vec3(0.95, 0.96, 1.02), 0.6) * (0.70 + 0.16 * id);
	// cast with a raised diamond grid for the feet, worn flat and bright in a path here and there
	iron *= 1.0 + 0.10 * (vn2(q * 7.0 + id * 9.0) - 0.5) * seen(0.02, p);
	float worn = smoothstep(0.55, 0.75, vn2(q * 0.45 + 3.0));
	vec2 dg = vec2(q.x + q.y, q.x - q.y) * 0.7071 / 0.11;
	vec2 dd = abs(fract(dg) - 0.5);
	float ridge = (1.0 - smoothstep(0.08, 0.08 + p / 0.11, min(dd.x, dd.y))) * seen(0.03, p) * smoothstep(0.08, 0.12, d);
	iron *= 1.0 + ridge * mix(0.16, 0.05, worn) * (dd.x < dd.y ? 1.0 : -0.6);
	iron *= 1.0 + 0.06 * worn;
	// rust only where the wet stood: along the seams, in a crisp-edged crust
	float seam = smoothstep(0.16, 0.0, d);
	float rust = smoothstep(0.48, 0.54, vn2(q * 4.0 + 30.0) * 0.7 + vn2(q * 13.0) * 0.3 - (1.0 - seam) * 0.5);
	iron = mix(iron, base * vec3(1.05, 0.62, 0.38), rust * 0.75);
	// the raised rim
	float rimz = smoothstep(0.075, 0.07, d) * step(0.0, d);
	iron *= 1.0 + rimz * (f.y + f.x > 0.0 ? 0.10 : -0.12) * seen(0.03, p);
	// rivets every fifth of a metre along the rim
	vec2 along = abs(f);
	float side = along.x > along.y ? f.y : f.x;
	float rv = length(vec2((fract(side / 0.2 + 0.5) - 0.5) * 0.2, d - 0.037));
	float rivet = (1.0 - smoothstep(0.016, 0.016 + p, rv)) * seen(0.03, p);
	iron = mix(iron, mix(base, vec3(lum), 0.6) * 1.25, rivet * 0.8);
	iron *= 1.0 - 0.30 * (1.0 - smoothstep(0.0, 0.004 + p, abs(rv - 0.017))) * seen(0.02, p);
	float j = (1.0 - smoothstep(-p * 0.5, p * 0.5, d - 0.008)) * clamp(0.03 / max(p, 0.0001), 0.35, 1.0);
	groove = max(groove, j);
	gl = worn * 0.5 * (1.0 - j) * (1.0 - rust);
	return mix(iron, vec3(0.05, 0.04, 0.04), j);
}

vec3 forge_trim(vec3 base, vec2 q, vec3 p3, float p, inout float groove, inout float gl) {
	// iron: hammered, rusted at the foot, bolted at every joint
	vec3 iron = base * vec3(0.62, 0.62, 0.68) * (0.92 + 0.16 * vn2(q * 3.1 + face.y));
	float rust = smoothstep(0.70, 0.74, vn2(q * 3.0 + 11.0) * 0.6 + vn2(q * 11.0) * 0.4);
	iron = mix(iron, base * vec3(0.95, 0.60, 0.42), rust * 0.45);
	vec2 c = trim_cut(p3);
	if (c.y > 0.0) {
		float s = fract(c.x / c.y + 0.5) - 0.5;
		float j = piece_joint(c.x, c.y, p);
		iron = mix(iron, iron * 0.45, j);
		if (face.x > 0.5) {
			// a ring of bolts beside each joint
			float across_ = face.x == 3.0 ? sp.y : sp.y;
			float bolts = length(vec2((abs(s) * c.y - 0.06), (fract(across_ / 0.16) - 0.5) * 0.16));
			float bolt = (1.0 - smoothstep(0.018, 0.018 + p, bolts)) * seen(0.03, p);
			iron = mix(iron, base * 0.95, bolt * 0.8);
			groove = max(groove, j);
		}
	}
	gl = 0.35 * (1.0 - rust);
	return iron;
}
#endif

void fragment() {
	vec3 n = normalize(wn);
	bool flat_ = abs(n.y) > 0.6;
	vec2 q = flat_ ? wp.xz : wall_frame(wp, n, 1.6);
	vec2 px2 = max(abs(dFdx(q)), abs(dFdy(q))) + 0.00001;
	float p = max(px2.x, px2.y);
	vec3 base = albedo;
	float groove = 0.0;
	float gl = 0.0;
	vec3 col;
	vec2 own = face.x > 0.5 ? sp : bare_frame();
	float po = max(max(abs(dFdx(own.x)), abs(dFdy(own.x))), max(abs(dFdx(own.y)), abs(dFdy(own.y)))) + 0.00001;
#if STYLE == 1
	col = part == 2 ? sanctum_trim(base, own, wp, po, groove, gl) : (flat_ ? sanctum_floor(base, q, p, groove, gl) : sanctum_wall(base, q, p, groove, gl));
#elif STYLE == 2
	col = part == 2 ? shrine_trim(base, own, wp, po, groove, gl) : (flat_ ? shrine_floor(base, q, p, groove, gl) : shrine_wall(base, q, p, wp.y, groove, gl));
#else
	col = part == 2 ? forge_trim(base, own, wp, po, groove, gl) : (flat_ ? (part == 1 ? herring(base, q, p, 0.16, groove, gl) : plates(base, q, p, groove, gl)) : forge_wall(base, q, p, wp.y, groove, gl));
#endif
	gloss = gl;
	if (moss_amount > 0.0) {
		col = mossy(col, wp * vec3(1.0, 1.0, 1.0 - 2.0 * moss_turn), moss, moss_amount, groove);
	}
	col *= 1.0 - smoothstep(0.15, -0.75, n.y) * 0.28;
	ALBEDO = col * COLOR.rgb;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-shade_soft, shade_soft, ndl) * ATTENUATION;
	vec3 l = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += l * lit;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += l * vec3(1.0, 0.85, 0.7) * fres * rim * (0.35 + 0.65 * lit);
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += l * smoothstep(0.93, 0.975, dot(NORMAL, h)) * gloss * 0.35 * lit;
}
