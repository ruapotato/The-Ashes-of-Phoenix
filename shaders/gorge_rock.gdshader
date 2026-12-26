// The gorge's slate, worked out from where it is in the world: thin leaves of blue-grey, green and plum stone lying on a
// slant, quartz in the cracks, black where the river has been at it, moss on whatever faces up and ferny green in the
// damp corners. On the flat it is the floor of the gorge: moss, shingle by the water, and the trodden path.
// painted = 1: vertex colour r trodden, g shingle, b growth, a (walls) how high up.
shader_type spatial;
//RENDER_MODE

uniform float painted = 0.0;
uniform float moss = 0.5;          // how much grows on it
uniform float small = 0.0;         // loose stones: finer pattern, nothing trodden
uniform float cave = 0.0;          // inside: no green, a wet sheen, lime
uniform float dressed = 0.0;       // the old bridge: pale blocks with joints
uniform vec2 course = vec2(1.1, 0.55);
uniform float worked = 0.0;        // a carving: vertex colour r is how much light gets into it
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

vec3 leaf_colour(float k) {
	float h = hash1(k * 3.7 + 2.0);
	if (h < 0.24) return vec3(0.115, 0.150, 0.180);    // blue slate
	if (h < 0.46) return vec3(0.140, 0.180, 0.155);    // green slate
	if (h < 0.62) return vec3(0.165, 0.175, 0.185);    // grey
	if (h < 0.76) return vec3(0.150, 0.125, 0.155);    // plum
	if (h < 0.90) return vec3(0.215, 0.225, 0.195);    // pale
	return vec3(0.200, 0.155, 0.110);                  // rust
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(wn);
	vec4 vc = mix(vec4(0.0, 0.0, 0.0, 1.0), COLOR, painted);
	float big = fbm(wp * 0.10 + 3.0);
	float fine = fbm(wp * 1.8);
	float grit = vnoise(wp * 10.0);
	// leaves of slate, on a slant
	float y = wp.y + wp.z * 0.20 + (big - 0.5) * 3.4 + (fine - 0.5) * 0.30;
	float thick = y / mix(1.9, 0.8, small);
	float k = floor(thick);
	float f = fract(thick);
	vec3 col = mix(leaf_colour(k), leaf_colour(k + 1.0), smoothstep(0.86, 0.98, f + (fine - 0.5) * 0.14));
	float thin = y / (0.17 + 0.20 * hash1(k * 5.1));
	float tk = floor(thin);
	col *= 0.86 + 0.28 * hash1(tk * 1.3 + k * 11.0);
	col *= 1.0 - smoothstep(0.16, 0.0, fract(thin)) * step(0.60, hash1(tk + 7.0)) * 0.40;
	// it breaks across the leaves too
	float joint = abs(fract((wp.x * 0.6 + wp.z * 0.8) * 0.42 + hash1(k) * 3.0 + (big - 0.5) * 1.5) - 0.5);
	col *= 1.0 - smoothstep(0.030, 0.0, joint) * 0.45;
	// quartz
	float vein = abs(fract(dot(wp, vec3(0.11, 0.047, -0.083)) + (vnoise(wp * 0.21 + 5.0) - 0.5) * 0.55 + (fine - 0.5) * 0.05) - 0.5);
	col = mix(col, vec3(0.44, 0.46, 0.44), smoothstep(0.011, 0.004, vein) * smoothstep(0.50, 0.66, vnoise(wp * 0.6 + 13.0)) * 0.40);
	// moss, hanging down in curtains where the damp comes through
	float hang = fbm(vec3(wp.x * 0.42, wp.y * 0.085, wp.z * 0.42) + 71.0) + (fine - 0.5) * 0.22;
	col *= mix(0.82, 1.16, smoothstep(0.3, 0.68, fine)) * mix(0.92, 1.06, grit);
	col = mix(col, vec3(0.185, 0.200, 0.185) * mix(0.72, 1.2, fine) * mix(0.9, 1.08, grit), worked * 0.72);
	if (dressed > 0.0) {
		vec3 an = abs(n);
		vec2 uv = an.y > 0.6 ? wp.xz : (an.x > an.z ? wp.zy : wp.xy);
		uv += (vec2(vnoise(wp * 0.9), vnoise(wp * 0.9 + 31.7)) - 0.5) * 0.12;
		uv /= course;
		uv.x += step(0.5, fract(floor(uv.y) * 0.5)) * 0.5 + hash1(floor(uv.y)) * 0.3;
		vec2 cell = floor(uv);
		vec2 g = abs(fract(uv) - 0.5) * course * 2.0;
		float edge = max(g.x - course.x, g.y - course.y);
		float tint = hash1(cell.x * 7.0 + cell.y * 131.0);
		vec3 st = mix(vec3(0.42, 0.40, 0.34), vec3(0.58, 0.55, 0.47), tint) * mix(0.76, 1.12, fine) * mix(0.94, 1.05, grit);
		st = mix(st, vec3(0.36, 0.38, 0.38), step(0.82, hash1(tint * 71.0)) * 0.6);
		st *= 1.0 - 0.13 * smoothstep(0.35, 0.0, abs(fract((uv.x * course.x + uv.y * course.y) * 5.5 + (grit - 0.5) * 0.35 + tint) - 0.5)) * step(0.35, fine);          // the marks of the chisel
		st *= 1.0 - smoothstep(-0.075, -0.035, edge) * 0.68;
		col = mix(col, st, dressed);
	}
	// the wet: black near the river, and in long tongues where water comes down
	float steep = 1.0 - smoothstep(0.30, 0.65, n.y);
	float tongue = fbm(vec3(wp.x * 0.55, wp.y * 0.045, wp.z * 0.55) + 40.0);
	float wet = smoothstep(0.55, 0.72, tongue + (fine - 0.5) * 0.12) * steep * (1.0 - small);
	wet = max(wet, vc.g * smoothstep(0.35, 0.95, vc.g));
	wet = max(wet, cave * smoothstep(0.42, 0.60, tongue) * steep);
	col = mix(col, col * vec3(0.40, 0.44, 0.48), wet * 0.80);
	// what grows on it: moss where it can sit, green damp lower down, ferny patches on the faces
	float sit = smoothstep(0.42, 0.80, n.y + (fine - 0.5) * 0.35);
	float low = 1.0 - smoothstep(0.0, 1.0, vc.a) * painted;
	float patch_ = smoothstep(0.50, 0.62, fbm(wp * 0.33 + 60.0) * 0.72 + fine * 0.28);
	float curtain = smoothstep(0.47, 0.60, hang) * painted * (0.55 + 0.45 * steep);
	float grow = clamp(moss * (sit * 1.25 + curtain * 1.15 + patch_ * steep * (0.55 + 0.45 * low)) + vc.b * (0.55 + 0.45 * patch_), 0.0, 1.0) * (1.0 - cave * 0.92);
	vec3 green = mix(vec3(0.050, 0.120, 0.045), vec3(0.205, 0.300, 0.070), smoothstep(0.30, 0.70, fine + (big - 0.5) * 0.5));
	green = mix(green, vec3(0.300, 0.330, 0.090), smoothstep(0.60, 0.80, fbm(wp * 0.55 + 90.0)) * 0.6);
	green *= mix(0.80, 1.20, grit) * mix(0.72, 1.26, smoothstep(0.25, 0.75, vnoise(wp * 21.0)));
	green = mix(green, vec3(0.34, 0.42, 0.13), step(0.86, vnoise(wp * 15.0 + 7.0)) * 0.55 * sit);
	float tuft = smoothstep(0.42, 0.60, grow * 0.75 + (fine - 0.5) * 0.9 + (grit - 0.5) * 0.25);
	col = mix(col, green, tuft * (1.0 - 0.45 * wet * steep));
	if (painted > 0.5) {
		// shingle by the water: round stones, no two alike
		vec2 pq = wp.xz * 3.6 + (vec2(vnoise(wp * 5.0), vnoise(wp * 5.0 + 19.0)) - 0.5) * 0.6;
		vec2 cell = floor(pq);
		float ph = hash1(cell.x * 7.0 + cell.y * 131.0);
		vec2 po = fract(pq) - 0.5 - (vec2(hash1(ph * 91.0), hash1(ph * 37.0)) - 0.5) * 0.35;
		float turn = ph * 40.0;
		po = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * po;
		float r = length(po * vec2(1.0, 1.35)) / (0.34 + 0.16 * hash1(ph * 53.0));
		vec3 bed = mix(vec3(0.115, 0.115, 0.105), vec3(0.20, 0.19, 0.165), fine);
		vec3 stone = leaf_colour(floor(ph * 60.0)) * 1.75 * (0.85 + 0.5 * po.y) * mix(0.9, 1.1, grit);
		vec3 shingle = mix(bed, stone, smoothstep(1.0, 0.86, r));
		float s = smoothstep(0.30, 0.62, vc.g + (fine - 0.5) * 0.5) * smoothstep(0.55, 0.8, n.y);
		col = mix(col, shingle * mix(1.0, 0.58, smoothstep(0.72, 1.0, vc.g)), s * vc.a);
		// trodden
		vec3 mud = mix(vec3(0.215, 0.165, 0.110), vec3(0.330, 0.265, 0.180), fine) * mix(0.85, 1.1, grit);
		col = mix(col, mud, smoothstep(0.35, 0.70, vc.r + (fine - 0.5) * 0.5));
	}
	// lime, in a cave
	col = mix(col, vec3(0.50, 0.49, 0.43) * mix(0.8, 1.15, fine), cave * smoothstep(0.58, 0.76, fbm(vec3(wp.x * 0.8, wp.y * 0.12, wp.z * 0.8) + 8.0)) * 0.7);
	col *= mix(1.0, COLOR.r, worked);
	col *= 1.0 - smoothstep(0.1, -0.8, n.y) * 0.34;
	ALBEDO = col;
	EMISSION = glow * (0.6 + 0.4 * fine);
	pn = fine;
	ROUGHNESS = mix(1.0, 0.28, clamp(wet + cave * 0.35, 0.0, 1.0));
	SPECULAR = mix(0.0, 0.45, wet);
}

void light() {
	float sun = LIGHT_IS_DIRECTIONAL && cave > 0.3 ? 0.0 : 1.0;          // (no sun has ever been in there)
	float ndl = dot(NORMAL, LIGHT) + (pn - 0.5) * 0.5;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(-0.14, 0.18, ndl) * ATTENUATION * sun;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * vec3(0.75, 1.0, 0.85) * fres * 0.16 * ATTENUATION * sun;
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += LIGHT_COLOR * smoothstep(0.955, 0.985, dot(NORMAL, h)) * (1.0 - ROUGHNESS) * 0.10 * ATTENUATION * sun;
}
