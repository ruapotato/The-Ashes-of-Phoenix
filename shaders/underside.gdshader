// What a floor looks like to somebody standing under it: slabs lying on ribs of stone, boards nailed over joists, the grain of the
// tree, or plain rock. (The floors' own shaders are drawn from above, and only smear when they are looked at from below.)
shader_type spatial;

uniform vec3 col_lo : source_color = vec3(0.15, 0.13, 0.13);
uniform vec3 col_hi : source_color = vec3(0.52, 0.47, 0.43);
uniform int how = 0;             // 0 slabs on ribs, 1 boards over joists, 2 grown wood, 3 rock

#define KIND 99
#include "res://shaders/surface.gdshaderinc"

varying vec3 wp;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	lp = VERTEX;
	ln = NORMAL;
	run = vec3(1.0, 0.0, 0.0);
	sp = vec2(0.0);
	face = vec4(1.0, 3.0, 2000.0, 2000.0);
}

void fragment() {
	vec2 q = wp.xz;
	vec2 px = max(abs(dFdx(q)), abs(dFdy(q))) + 0.00001;
	float p = max(px.x, px.y);
	float patch_ = vn2(q * 0.35 + 3.0) * 0.6 + vn2(q * 1.3) * 0.4;
	vec3 base = mix(col_lo, col_hi, 0.30 + 0.34 * patch_) * 0.80;
	float groove = 0.0;
	vec3 col;
	float tilt = 0.0;
	if (how == 2) {
		col = bark(base, q, px, groove);
	} else if (how == 3) {
		col = flags(base, q, px, 1.9, groove);
	} else {
		float gap = how == 1 ? 1.6 : 3.4;
		float half_ = how == 1 ? 0.11 : 0.30;
		float t = q.x / gap;
		float k = floor(t + 0.5);
		float x = (t - k) * gap;
		float e = abs(x) - half_;
		if (e < 0.0) {
			// a joist, or a rib: it stands out below the rest, one side of it lit
			float along = q.y / (how == 1 ? 400.0 : 0.95) + h11(k + 40.0);
			vec3 b = base * (how == 1 ? 0.86 : 1.16);
			if (how == 1) {
				float own = h11(k + 9.0);
				float line = abs(fract((x + 0.05 * vn2(vec2(q.y * 0.8, k))) * 26.0 + own) - 0.5);
				col = b * (0.90 + 0.2 * own) * (1.0 - 0.26 * ink(line, 0.10, p * 26.0) * seen(1.0, p * 26.0));
			} else {
				float id = h21(vec2(k, floor(along)));
				float f = (fract(along) - 0.5) * 0.95;
				float d = min(-e, 0.475 - abs(f)) - 0.012;
				col = stone_face(b, vec2(f, x), vec2(0.475, half_), d, id, q, p, 0.8, groove);
				col = mix(col, b * 0.42, 1.0 - smoothstep(-p * 0.5, p * 0.5, d));
			}
			tilt = smoothstep(half_ * 0.55, half_, abs(x)) * sign(x);
		} else {
			if (how == 1) {
				col = wood(base, q + 1000.0, px, false, groove);
			} else {
				float row = floor(q.y / 1.15);
				vec2 h = vec2(gap * 0.5 - half_, 0.575);
				vec2 at = vec2(x - sign(x) * gap * 0.5, (q.y / 1.15 - row - 0.5) * 1.15);
				float bay = floor(t);
				float d = min(h.x - abs(at.x), h.y - abs(at.y)) - 0.014;
				col = stone_face(base, at, h, d, h21(vec2(bay, row)), q, p, 1.1, groove);
				col = mix(col, base * 0.42, (1.0 - smoothstep(-p * 0.5, p * 0.5, d)));
			}
			// the shade beside it
			col *= 1.0 - 0.45 * (1.0 - smoothstep(0.0, how == 1 ? 0.12 : 0.26, e));
		}
	}
	// smoke and damp have been at it
	col *= 1.0 - 0.34 * smoothstep(0.50, 0.72, vn2(q * 0.6 + 17.0) * 0.7 + vn2(q * 2.7) * 0.3);
	ALBEDO = col * COLOR.rgb;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(tilt * 0.8, 0.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * mix(smoothstep(-0.08, 0.14, ndl), clamp(ndl, 0.0, 1.0), 0.5) * ATTENUATION;
}
