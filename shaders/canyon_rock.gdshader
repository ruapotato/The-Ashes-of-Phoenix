// The Rising Canyon's sandstone, all of it worked out from where it is in the world, so that walls, stacks, arches and
// caves are cut from the same beds: thick bands of red, ochre and cream, thin ones inside them, cross-bedding, the
// green-grey seam, dark streaks where rain has run, sand lying on whatever is flat, and the bleached top.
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
	if (h < 0.20) return vec3(0.50, 0.155, 0.075);    // rust
	if (h < 0.40) return vec3(0.66, 0.30, 0.11);      // ochre
	if (h < 0.56) return vec3(0.76, 0.53, 0.29);      // cream
	if (h < 0.74) return vec3(0.60, 0.215, 0.11);     // salmon
	if (h < 0.86) return vec3(0.30, 0.095, 0.065);    // liver
	return vec3(0.70, 0.40, 0.19);                    // buff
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
	// beds dip a little to the south and wander
	float y = wp.y + wp.z * 0.02 + (big - 0.5) * 5.0 + (fine - 0.5) * 0.35;
	float thick = y / 3.4;
	float k = floor(thick);
	float f = fract(thick);
	vec3 col = mix(bed_colour(k), bed_colour(k + 1.0), smoothstep(0.90, 0.97, f + (fine - 0.5) * 0.1));
	// thin beds inside the thick ones
	float thin = y / (0.38 + 0.4 * hash1(k * 5.1));
	float tk = floor(thin);
	col *= 0.80 + 0.42 * hash1(tk * 1.3 + k * 11.0);
	float seam = smoothstep(0.10, 0.0, fract(thin)) * step(0.45, hash1(tk + 7.0));
	col *= 1.0 - seam * 0.40;
	// cross-bedding: old dunes, cut off and laid over each other
	float slant = (hash1(k + 20.0) - 0.5) * 1.6;
	float cross_ = sin((y * 5.0 + (wp.x + wp.z) * slant * 2.0) * 2.2 + fine * 4.0);
	col *= 1.0 + 0.10 * cross_ * smoothstep(0.4, 0.7, hash1(k + 31.0));
	// the seam everybody in the canyon steers by
	float green = smoothstep(23.2, 23.7, y) * smoothstep(26.6, 26.0, y) * (1.0 - small);
	col = mix(col, vec3(0.25, 0.36, 0.20) * (0.75 + 0.5 * hash1(tk)), green * 0.85);
	// where rain and rust have run down
	float streak = fbm(vec3(wp.x * 0.75, wp.y * 0.05, wp.z * 0.75) + 40.0);
	float steep = 1.0 - smoothstep(0.25, 0.6, n.y);
	col = mix(col, col * vec3(0.42, 0.34, 0.36), smoothstep(0.56, 0.74, streak + (fine - 0.5) * 0.15) * steep * 0.75);
	col *= mix(0.84, 1.13, smoothstep(0.3, 0.68, fine)) * mix(0.94, 1.05, grit);
	// the top has had the sun on it for longer than there have been people to look at it
	float high = max(bleach, smoothstep(50.0, 61.0, wp.y + (big - 0.5) * 7.0));
	float lum = dot(col, vec3(0.35, 0.45, 0.2));
	col = mix(col, mix(vec3(0.76, 0.63, 0.44), vec3(0.86, 0.78, 0.62), hash1(tk + 3.0)) * (0.55 + lum * 1.1), high * 0.86);
	// sand on the flat
	float flat_ = smoothstep(0.62, 0.86, n.y + (fine - 0.5) * 0.22);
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
	// what grows
	float grow = clamp((1.0 - COLOR.r) + moss * (0.35 + 0.65 * smoothstep(0.1, 0.7, n.y)), 0.0, 1.0);
	float patchy = smoothstep(0.62 - grow * 0.42, 0.72 - grow * 0.30, fbm(wp * 0.9 + 60.0) * 0.7 + fine * 0.3);
	col = mix(col, mix(vec3(0.10, 0.20, 0.055), vec3(0.24, 0.34, 0.09), fine) * (0.75 + 0.5 * grit), patchy * step(0.01, grow) * 0.92);
	// trodden
	col = mix(col, vec3(0.62, 0.42, 0.24) * mix(0.86, 1.08, fine), (1.0 - COLOR.b) * 0.7);
	if (violet > 0.0) {
		// what colour is left when the only light has come off red rock four times
		float l2 = dot(col, vec3(0.4, 0.45, 0.15));
		vec3 v = mix(vec3(0.36, 0.18, 0.44), vec3(0.70, 0.54, 0.86), smoothstep(0.08, 0.42, l2)) * (0.45 + l2 * 1.5);
		v = mix(v, vec3(0.80, 0.42, 0.30) * (0.4 + l2 * 1.4), 0.55 * smoothstep(0.35, 0.8, vnoise(vec3(wp.x * 0.2, y * 0.42, wp.z * 0.2) + 5.0)));
		col = mix(col, v * 0.46, violet * 0.92);
	}
	col = mix(col, vec3(0.055, 0.04, 0.045), smoke * smoothstep(0.45, 0.8, fbm(wp * 0.6 + 14.0) + n.y * -0.25));
	col *= 1.0 - (1.0 - COLOR.g) * 0.75;
	col *= 1.0 - smoothstep(0.1, -0.8, n.y) * 0.32;
	ALBEDO = col * 0.84;
	EMISSION = glow * (0.6 + 0.4 * fine);
	pn = fine;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (pn - 0.5) * 0.45;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(-0.12, 0.16, ndl) * ATTENUATION;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * vec3(1.0, 0.8, 0.6) * fres * 0.14 * ATTENUATION;
}
