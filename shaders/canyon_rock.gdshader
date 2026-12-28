// The Rising Canyon's sandstone, all of it worked out from where it is in the world, so that walls, stacks, arches and
// caves are cut from the same rock. It is red all through: what tells one bed from the next is how hard it is. Hard beds stand
// proud, split upright into blocks, with a lit lip and a shadow under them; soft ones between crumble. No two are equally thick,
// they dip, thin out to nothing, and are thrown up or down where the canyon has cracked across. Desert varnish and rain run DOWN
// over all of it; rubble lies at the foot, sand on whatever is flat, and the top is bleached.
// Vertex colour (white = nothing): 1-r green growth, 1-g in shadow, 1-b trodden.
shader_type spatial;
//RENDER_MODE

uniform float violet = 0.0;        // the slot, where no sun has ever been
uniform float moss = 0.0;          // the hanging garden
uniform float bleach = 0.0;
uniform float smoke = 0.0;         // a cave that people have lit fires in
uniform float small = 0.0;         // loose stones: finer pattern
uniform vec3 glow : source_color = vec3(0.0);

varying vec3 wp;
varying vec3 wn;
varying float pn;

float hash1(float n) { return fract(sin(n * 12.9898 + 4.1) * 43758.5453); }

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

float fbm(vec3 p) {
	return vnoise(p) * 0.55 + vnoise(p * 2.3 + 7.1) * 0.30 + vnoise(p * 5.1 + 3.7) * 0.15;
}

vec3 bed_colour(float k) {
	float h = hash1(k * 3.7 + 2.0);
	if (h < 0.30) return vec3(0.52, 0.170, 0.078);    // rust
	if (h < 0.55) return vec3(0.585, 0.235, 0.105);   // the usual red
	if (h < 0.75) return vec3(0.62, 0.300, 0.130);    // ochre
	if (h < 0.90) return vec3(0.42, 0.135, 0.080);    // liver
	return vec3(0.64, 0.375, 0.205);                  // buff
}

float noise1(float x) {
	float i = floor(x);
	float f = x - i;
	return mix(hash1(i), hash1(i + 1.0), f * f * (3.0 - 2.0 * f));
}

float line_(float d, float w, float px) {
	return (1.0 - smoothstep(w, w + px, d)) * clamp(w * 2.0 / px, 0.0, 1.0);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(wn);
	float big = fbm(wp * 0.11 + 3.0);
	float fine = fbm(wp * 1.7);
	float grit = vnoise(wp * 9.0);
	float px = max(length(dFdx(wp)), length(dFdy(wp))) + 0.0005;
	float scale = mix(1.0, 0.34, small);              // loose stones are the same rock, seen closer
	vec3 q = wp / scale;
	float pz = px / scale;
	float steep = 1.0 - smoothstep(0.30, 0.62, n.y);
	// where the canyon has cracked across: everything on one side has dropped
	float strike = q.z + q.x * 0.45 + (q.y - 20.0) * 0.30 + (vnoise(q * 0.13) - 0.5) * 3.0;
	float fk = floor(strike / 31.0 + 0.13);
	float fe = strike / 31.0 + 0.13 - fk;
	float off = 4.6 * fract(hash1(fk + 3.0) * 7.0 + 0.5 * mod(fk, 2.0));
	float fault = min(fe, 1.0 - fe) * 31.0;
	// how high in the rock we are: the beds dip, each block its own way, and sag
	float y = q.y + off + q.z * 0.055 + q.x * 0.075 * (hash1(fk + 11.0) - 0.4) + (big - 0.5) * 6.0 + (vnoise(q * 0.55) - 0.5) * 0.55 + (fine - 0.5) * 0.30;
	// a formation is so thick, and has six beds in it that share it out very unequally; some pinch out along the wall
	const float FORM = 17.0;
	float form = floor(y / FORM);
	float left = y - form * FORM;
	float w[6];
	float sum = 0.0;
	for (int i = 0; i < 6; i++) {
		float h = hash1(form * 17.0 + float(i) * 3.1);
		float thin_out = i == 0 ? 1.0 : smoothstep(0.24, 0.52, noise1((q.z + q.x * 0.6) * 0.05 + form * 5.3 + float(i) * 9.7));
		w[i] = (0.05 + pow(h, 2.2)) * (0.02 + 0.98 * thin_out) * (hash1((form * 6.0 + float(i)) * 5.3 + 1.0) > 0.40 ? 2.0 : 0.75);
		sum += w[i];
	}
	float k = 0.0;
	float tall = 1.0;
	float under = 0.0;                 // is the bed above a hard one
	float over = 0.0;                  // and the one below
	bool found = false;
	for (int i = 0; i < 6; i++) {
		float h = w[i] / sum * FORM;
		if (!found) {
			if (left < h || i == 5) {
				k = form * 6.0 + float(i);
				tall = h;
				found = true;
			} else {
				left -= h;
			}
		}
	}
	float hard = step(0.40, hash1(k * 5.3 + 1.0));
	under = step(0.40, hash1((k + 1.0) * 5.3 + 1.0));
	over = step(0.40, hash1((k - 1.0) * 5.3 + 1.0));
	float top_ = max(tall - left, 0.0);
	vec3 col = bed_colour(k);
	float bump = 0.0;                  // which way this bit of the face is turned, for the light
	if (hard > 0.5) {
		// massive: upright joints, each block a little in front of its neighbour or behind it
		float jw = clamp(tall * 0.75, 1.3, 4.4) * (0.8 + 0.5 * hash1(k + 40.0));
		vec2 j = vec2(q.x * 0.86 + q.z * 0.50, q.z * 0.86 - q.x * 0.50) / jw + vec2(hash1(k * 9.0), hash1(k * 9.0 + 5.0)) * 7.0 + (vnoise(q * 0.8) - 0.5) * 0.24 + (vnoise(q * 3.1) - 0.5) * 0.06;
		vec2 jc = floor(j);
		vec2 jf = min(j - jc, 1.0 - j + jc) * jw;
		vec2 look = abs(vec2(n.x * 0.86 + n.z * 0.50, n.z * 0.86 - n.x * 0.50));
		float block = hash1(jc.x * 7.0 + jc.y * 131.0 + k * 3.0);
		float show = 1.0 - smoothstep(0.35, 0.95, pz / jw * 4.0);
		// some blocks have broken across as well
		float half_ = tall * (0.30 + 0.4 * hash1(block * 91.0));
		float shelf = abs(left - half_ + (vnoise(q * 1.3) - 0.5) * 0.3);
		float broke = step(0.5, hash1(block * 37.0)) * step(1.6, tall);
		block = hash1(block * 53.0 + broke * step(half_, left));
		float crack = max(line_(jf.x, 0.025 + 0.075 * vnoise(q * 0.9), pz) * smoothstep(0.88, 0.60, look.x), line_(jf.y, 0.025 + 0.075 * vnoise(q * 0.9 + 9.0), pz) * smoothstep(0.88, 0.60, look.y));
		crack = max(crack, line_(shelf, 0.028, pz) * broke);
		col *= 1.0 + (block - 0.5) * 0.34 * show;
		bump = (block - 0.5) * 0.7 * show;
		// a face where a slab fell lately is fresh, pale and smooth-edged
		float scar = step(0.86, hash1(block * 71.0)) * show;
		col = mix(col, vec3(0.66, 0.37, 0.20), scar * 0.55);
		col *= 1.0 - 0.62 * crack;
		// chipped facets
		float fa = floor(vnoise(q * vec3(1.1, 0.8, 1.1) + block * 30.0) * 5.0 + block);
		col *= 1.0 + (hash1(fa + block * 9.0) - 0.5) * 0.10;
		// its lip catches the light, and is broken
		float lip = 0.16 + 0.12 * vnoise(q * 1.9);
		col *= 1.0 + 0.24 * (1.0 - smoothstep(lip, lip + 0.05 + pz, top_)) * (1.0 - under) * steep;
		// undercut
		float foot = 0.10 + 0.16 * vnoise(q * 1.4 + 5.0);
		col *= 1.0 - 0.40 * (1.0 - smoothstep(foot, foot + 0.04 + pz, left)) * (1.0 - over) * steep;
	} else {
		// soft: thin leaves of it, mostly crumbled away
		col *= vec3(0.86, 0.83, 0.84);
		float leaf = (left + (vnoise(q * vec3(0.7, 1.4, 0.7)) - 0.5) * 0.55) / (0.20 + 0.26 * hash1(k * 5.1));
		float lk = floor(leaf);
		float here = smoothstep(0.42, 0.58, vnoise(vec3(q.x * 0.33, lk * 1.7, q.z * 0.33)));
		float near_ = 1.0 - smoothstep(0.05, 0.16, pz);
		col *= 1.0 + (hash1(lk + k * 11.0) - 0.5) * 0.18 * here * near_;
		col *= 1.0 - 0.42 * line_((leaf - lk) * 0.3, 0.018, pz) * here;
		// and the wind has eaten holes in it, in swarms
		if (small < 0.5 && steep > 0.0) {
			vec3 hp = q * vec3(1.9, 2.7, 1.9) + (vnoise(q * 1.1 + 8.0) - 0.5) * 1.2;
			float hole = vnoise(hp) * 0.75 + vnoise(hp * 2.3 + 4.0) * 0.25 + 0.16 * smoothstep(0.45, 0.75, vnoise(q * 0.23 + 15.0));
			float rim_ = vnoise(hp + vec3(0.0, 0.16, 0.0)) * 0.75 + vnoise(hp * 2.3 + vec3(4.0, 4.37, 4.0)) * 0.25 + 0.16 * smoothstep(0.45, 0.75, vnoise(q * 0.23 + 15.0));
			float eaten = smoothstep(0.795, 0.815 + pz * 0.4, hole) * (1.0 - small);
			col *= 1.0 + 0.16 * smoothstep(0.795, 0.815 + pz * 0.4, rim_) * (1.0 - small) * (1.0 - eaten) * near_;
			col *= 1.0 - 0.46 * eaten * mix(0.4, 1.0, near_);
		}
		// in the shadow of the ledge above
		float reach = clamp(tall * 0.30, 0.12, 0.75) * (0.7 + 0.7 * vnoise(q * 0.9 + 3.0));
		float shade = 1.0 - smoothstep(reach, reach + 0.05 + pz, top_);
		col *= 1.0 - 0.46 * shade * under * steep;
		bump = -0.12 * under * shade;
	}
	// the crack itself, with broken stuff in it
	if (fault < 0.6 && steep > 0.0) {
		float gouge = line_(fault, 0.10 + 0.22 * vnoise(q * 0.7), pz) * steep;
		col = mix(col, col * vec3(0.36, 0.34, 0.38), gouge * 0.85);
	}
	float tk = k;
	// the seam everybody in the canyon steers by: a bed that will not hold still either
	float ys = q.y + (big - 0.5) * 5.0 + q.z * 0.02 + (vnoise(q * 0.5 + 7.0) - 0.5) * 0.9;
	float width_ = 1.5 * smoothstep(0.25, 0.62, vnoise(vec3(q.x * 0.05, 2.0, q.z * 0.05)));
	float green = smoothstep(width_, width_ - 0.06 - pz, abs(ys - 24.9)) * step(0.05, width_) * (1.0 - small);
	col = mix(col, vec3(0.33, 0.34, 0.215) * (0.72 + 0.5 * fine) * (0.8 + 0.4 * hash1(floor(ys * 2.7))), green * 0.62);
	// rubble at the foot of the cliffs, and wherever it leans enough to hold some
	float heap = smoothstep(3.5, 1.4, wp.y + (vnoise(wp * vec3(0.17, 0.0, 0.17) + 4.0) - 0.40) * 3.6) * smoothstep(0.74, 0.60, n.y) * (1.0 - small) * step(0.5, wp.y);
	if (heap > 0.01) {
		vec3 rp = wp * mix(3.6, 1.9, smoothstep(0.45, 0.60, vnoise(wp * 0.6 + 2.0))) + vnoise(wp * 1.1) * 0.9;
		vec3 rc = floor(rp);
		float a1 = 9.0;
		float a2 = 9.0;
		float rid = 0.0;
		vec3 to = vec3(0.0);
		for (int i = 0; i < 8; i++) {
			vec3 g = floor(rp - 0.5) + vec3(float(i & 1), float((i >> 1) & 1), float((i >> 2) & 1));
			float gh = hash3(g + 0.31);
			vec3 r = rp - g - 0.2 - 0.6 * vec3(gh, fract(gh * 17.0), fract(gh * 53.0));
			float d = dot(r, r);
			if (d < a1) { a2 = a1; a1 = d; rid = gh; to = r; } else if (d < a2) { a2 = d; }
		}
		float gap2 = sqrt(a2) - sqrt(a1);
		vec3 st = mix(col, bed_colour(rid * 90.0), 0.6) * (0.84 + 0.3 * fract(rid * 31.0)) * (1.0 + 0.30 * smoothstep(0.02, 0.10, to.y) - 0.22 * smoothstep(0.10, 0.24, -to.y));
		st = mix(col * 0.48, st, smoothstep(0.03, 0.08 + pz * 2.0, gap2));
		float on = smoothstep(0.42, 0.46, heap + (rid - 0.5) * 0.75);
		col = mix(col, st, on);
		bump = mix(bump, clamp(to.y, -0.4, 0.4), on);
	}
	// desert varnish: near black, let down from the ledges in long ragged tongues; and pale lime beside it
	if (steep * (1.0 - small) > 0.004) {
		float side = vnoise(vec3(wp.x * 0.62, wp.y * 0.035, wp.z * 0.62) + 40.0);
		float hair = vnoise(vec3(wp.x * 3.3, wp.y * 0.075, wp.z * 3.3) + 11.0);
		float reach2 = vnoise(vec3(wp.x * 0.16, wp.y * 0.085, wp.z * 0.16) + 70.0);
		float streak = side * 0.62 + hair * 0.38 + (reach2 - 0.5) * 0.55;
		float dark = smoothstep(0.585, 0.61 + px * 0.5, streak) * 0.55 + smoothstep(0.665, 0.69 + px * 0.5, streak) * 0.45;
		col = mix(col, col * vec3(0.40, 0.34, 0.38) + vec3(0.012, 0.010, 0.018), dark * steep * 0.86 * (1.0 - small));
		float lime = smoothstep(0.665, 0.69 + px * 0.5, hair * 0.55 + (1.0 - side) * 0.45 + (reach2 - 0.5) * 0.35);
		col = mix(col, vec3(0.66, 0.47, 0.33), lime * steep * 0.30 * (1.0 - dark) * (1.0 - small));
	}
	col *= mix(0.92, 1.06, smoothstep(0.3, 0.68, fine)) * mix(0.95, 1.04, grit);
	// the top has had the sun on it for longer than there have been people to look at it
	float high = max(bleach, smoothstep(50.0, 61.0, wp.y + (big - 0.5) * 7.0));
	float lum = dot(col, vec3(0.35, 0.45, 0.2));
	col = mix(col, mix(vec3(0.76, 0.63, 0.44), vec3(0.86, 0.78, 0.62), hash1(tk + 3.0)) * (0.42 + lum * 1.75), high * 0.80);
	// sand on the flat
	float flat_ = smoothstep(0.62, 0.86, n.y + (fine - 0.5) * 0.22);
	if (flat_ * (1.0 - small) > 0.004) {
		float ripple = sin(wp.z * 7.0 + wp.x * 2.2 + fbm(wp * 0.7) * 9.0) * 0.5 + 0.5;
		vec3 sand = mix(vec3(0.66, 0.37, 0.17), vec3(0.76, 0.52, 0.28), smoothstep(0.35, 0.7, big + (fine - 0.5) * 0.3));
		sand = mix(sand, vec3(0.80, 0.71, 0.55), high);
		sand *= mix(0.86, 1.05, ripple * smoothstep(0.45, 0.7, fbm(wp * 0.25 + 9.0))) * mix(0.84, 1.10, fine) * mix(0.90, 1.06, grit);
		sand = mix(sand, sand * vec3(0.52, 0.47, 0.46), smoothstep(0.9, 0.1, wp.y) * step(-6.0, wp.y));    // wet by the river
		// pebbles, in drifts, no two the same shape
		vec2 pq = wp.xz * 5.2 + (vec2(vnoise(wp * 6.0), vnoise(wp * 6.0 + 19.0)) - 0.5) * 0.7;
		vec2 cell = floor(pq);
		float ph = hash1(cell.x * 7.0 + cell.y * 131.0);
		vec2 po = fract(pq) - 0.5 - (vec2(hash1(ph * 91.0), hash1(ph * 37.0)) - 0.5) * 0.4;
		float turn = ph * 40.0;
		po = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * po;
		float peb = step(0.93 - 0.16 * smoothstep(0.5, 0.75, fbm(wp * 0.35 + 77.0)), ph) * smoothstep(0.24, 0.17, length(po * vec2(1.0, 1.55)) / (0.45 + 0.75 * hash1(ph * 53.0)));
		sand = mix(sand, mix(bed_colour(ph * 40.0), sand * 0.62, 0.45 + 0.35 * high) * (0.85 + 0.7 * po.y), peb * 0.75);
		col = mix(col, sand, flat_ * (1.0 - small));
	}
	// what grows
	float grow = clamp((1.0 - COLOR.r) + moss * (0.35 + 0.65 * smoothstep(0.1, 0.7, n.y)), 0.0, 1.0);
	if (grow > 0.004) {
		float patchy = smoothstep(0.62 - grow * 0.42, 0.72 - grow * 0.30, fbm(wp * 0.9 + 60.0) * 0.7 + fine * 0.3);
		col = mix(col, mix(vec3(0.10, 0.20, 0.055), vec3(0.24, 0.34, 0.09), fine) * (0.75 + 0.5 * grit), patchy * step(0.01, grow) * 0.92);
	}
	// trodden
	col = mix(col, vec3(0.62, 0.42, 0.24) * mix(0.86, 1.08, fine), (1.0 - COLOR.b) * 0.7);
	if (violet > 0.0) {
		// what colour is left when the only light has come off red rock four times
		float l2 = dot(col, vec3(0.4, 0.45, 0.15));
		vec3 v = mix(vec3(0.36, 0.18, 0.44), vec3(0.70, 0.54, 0.86), smoothstep(0.08, 0.42, l2)) * (0.45 + l2 * 1.5);
		v = mix(v, vec3(0.80, 0.42, 0.30) * (0.4 + l2 * 1.4), 0.55 * smoothstep(0.35, 0.8, vnoise(vec3(wp.x * 0.2, y * 0.42, wp.z * 0.2) + 5.0)));
		col = mix(col, v * 0.46, violet * 0.92);
	}
	if (smoke > 0.0) {
		col = mix(col, vec3(0.055, 0.04, 0.045), smoke * smoothstep(0.45, 0.8, fbm(wp * 0.6 + 14.0) + n.y * -0.25));
	}
	col *= 1.0 - (1.0 - COLOR.g) * 0.75;
	col *= 1.0 - smoothstep(0.1, -0.8, n.y) * 0.32;
	ALBEDO = col * 0.84;
	EMISSION = glow * (0.6 + 0.4 * fine);
	pn = 0.5 + bump;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (pn - 0.5) * 0.9;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(-0.12, 0.16, ndl) * ATTENUATION;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * vec3(1.0, 0.8, 0.6) * fres * 0.14 * ATTENUATION;
}
