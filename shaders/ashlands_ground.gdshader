// The Ashlands underfoot. The heights come from textures, because the ash moves: `firm` is the ground that stays, `was` and
// `next` how deep the ash lies on it before and after, `k` how far it has got. Where ash is thin the old ground shows
// through: baked clay split into plates, a paved road, glass where lightning struck, and black round the Snag.
// Vertex colour: r road, g glass, b ash that stays, a burnt black.
shader_type spatial;

uniform sampler2D firm : filter_nearest, repeat_disable;
uniform sampler2D was : filter_nearest, repeat_disable;
uniform sampler2D next : filter_nearest, repeat_disable;
uniform float k = 1.0;
uniform bool moving_land = true;     // false: the far country, which is drawn where its mesh says
uniform vec2 pull = vec2(0.42, 0.91);     // which way the ripples run
uniform float stir = 0.0;            // the ash is on the move
uniform vec3 her = vec3(0.0, -999.0, 0.0);
uniform float listening = 0.0;       // she has been standing still for a while
uniform float day = 1.0;
uniform vec3 marks[3];              // where somebody stood: x, z, and whether it is there to be seen

varying vec3 wp;
varying vec3 wn;
varying float deep;
varying float pn;

const int N = 193;
const float CELL = 2.0;

float hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
float fbm(vec2 p) { return vn(p) * 0.55 + vn(p * 2.3 + 7.1) * 0.30 + vn(p * 5.1 + 3.7) * 0.15; }

vec2 cells(vec2 p) {
	vec2 ip = floor(p);
	vec2 fp = fract(p);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 c = o + vec2(hash2(ip + o), hash2(ip + o + 57.0)) * 0.8 + 0.1 - fp;
			float d = dot(c, c);
			if (d < d1) { d2 = d1; d1 = d; id = hash2(ip + o + 11.0); }
			else if (d < d2) { d2 = d; }
		}
	}
	return vec2(sqrt(d2) - sqrt(d1), id);
}

float ash_at(ivec2 g) {
	g = clamp(g, ivec2(0), ivec2(N - 1));
	return mix(texelFetch(was, g, 0).r, texelFetch(next, g, 0).r, k);
}
float high_at(ivec2 g) {
	return texelFetch(firm, clamp(g, ivec2(0), ivec2(N - 1)), 0).r + ash_at(g);
}

void vertex() {
	if (moving_land) {
		ivec2 g = ivec2(int(round(UV.x)), int(round(UV.y)));
		deep = ash_at(g);
		VERTEX.y = texelFetch(firm, g, 0).r + deep;
		NORMAL = normalize(vec3(high_at(g - ivec2(1, 0)) - high_at(g + ivec2(1, 0)), CELL * 2.0, high_at(g - ivec2(0, 1)) - high_at(g + ivec2(0, 1))));
	} else {
		deep = 0.0;
	}
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(wn);
	vec2 p = wp.xz;
	float far_ = length(wp - CAMERA_POSITION_WORLD);
	float near = 1.0 - smoothstep(16.0, 60.0, far_);
	float big = fbm(p * 0.045 + 3.0);
	float mid = fbm(p * 0.42 + 20.0);
	float fine = fbm(p * 2.6);
	float grit = vn(p * 17.0);

	// ---- the old ground: clay baked into plates, the plates curling at their edges
	vec2 pl = cells(p * 0.85 + (fine - 0.5) * 0.25);
	vec2 pl2 = cells(p * 2.9 + 8.0);
	vec3 clay = mix(vec3(0.345, 0.310, 0.295), vec3(0.455, 0.412, 0.385), pl.y * 0.6 + big * 0.5) * mix(0.86, 1.10, fine);
	clay = mix(clay, clay * 1.16, smoothstep(0.05, 0.13, pl.x) * smoothstep(0.26, 0.15, pl.x) * 0.8);
	clay *= mix(1.0, 0.82, smoothstep(0.06, 0.02, pl2.x) * near);
	clay = mix(clay, vec3(0.13, 0.118, 0.122), smoothstep(0.065, 0.02, pl.x));
	// ---- the road: big worn setts, a good many of them missing
	vec2 rs = cells(p * 1.35 + 40.0);
	vec3 sett = mix(vec3(0.33, 0.325, 0.345), vec3(0.47, 0.452, 0.440), rs.y) * mix(0.84, 1.08, fine);
	sett = mix(vec3(0.165, 0.155, 0.16), sett, smoothstep(0.04, 0.14, rs.x));
	float laid = smoothstep(0.30, 0.55, COLOR.r + (mid - 0.5) * 0.7) * step(0.18, rs.y);
	vec3 col = mix(clay, sett, laid);
	// ---- burnt: black, and shining a little where it is blackest
	vec3 black = mix(vec3(0.165, 0.155, 0.17), vec3(0.30, 0.28, 0.29), fine) * mix(0.8, 1.1, grit);
	float char_ = smoothstep(0.15, 0.75, COLOR.a + (mid - 0.5) * 0.7);
	col = mix(col, black, char_ * 0.85);

	// ---- ash: pale where it is dry and deep, darker in the hollows, combed into ripples
	vec2 way = normalize(pull);
	vec2 at_her = wp.xz - her.xz;
	float hd = length(at_her);
	float heed = listening * smoothstep(11.0, 1.5, hd);
	float wob = fbm(p * 0.20) * 9.0 + fbm(p * 0.9) * 1.6;
	float along = dot(p, way);
	float r1 = sin(along * 2.6 + wob - TIME * stir * 3.0);
	// small ripples, steep on one side, that run together and part again; only where one could see them
	float ph = along * 8.5 + fbm(p * 0.45) * 7.0 + fbm(p * 1.7 + 30.0) * 1.8 - TIME * stir * 6.0;
	float saw = fract(ph / 6.2832);
	float r2 = (smoothstep(0.0, 0.72, saw) - smoothstep(0.72, 1.0, saw)) * 2.0 - 1.0;
	float close_ = 1.0 - smoothstep(9.0, 34.0, far_);
	float where_ = smoothstep(0.30, 0.58, fbm(p * 0.11 + 70.0));
	float ripple = r1 * 0.40 * mix(0.45, 1.0, near) + r2 * 0.95 * close_ * where_;
	// and where she has stood a while, it all runs in toward her
	float spokes = sin(atan(at_her.y, at_her.x) * 23.0 + fbm(p * 1.3) * 2.0) * 0.8 + sin(hd * 5.0 + TIME * 1.6) * 0.35;
	ripple = mix(ripple, spokes, heed);
	vec3 pale = mix(vec3(0.385, 0.378, 0.392), vec3(0.510, 0.493, 0.484), smoothstep(0.25, 0.75, big + (fine - 0.5) * 0.35));
	// old burnings, one on another: long smears of soot and of nearly white
	float smear = fbm(vec2(dot(p, way) * 0.05, dot(p, vec2(-way.y, way.x)) * 0.26) + 60.0);
	pale = mix(pale, vec3(0.265, 0.258, 0.278), smoothstep(0.52, 0.70, smear) * 0.72);
	pale = mix(pale, vec3(0.655, 0.632, 0.612), smoothstep(0.42, 0.27, smear) * 0.60);
	vec3 ash = pale * (1.0 + ripple * 0.17) * mix(0.90, 1.07, grit) * mix(0.90, 1.08, fine);
	// charcoal, gathered in drifts in the troughs; it is never spread evenly
	float drifted = smoothstep(0.56, 0.70, fbm(p * 0.55 + 90.0) * 0.8 + mid * 0.2 - ripple * 0.05);
	float flake = smoothstep(0.64, 0.74, vn(p * 19.0 + 3.0) * 0.7 + vn(p * 41.0) * 0.36);
	ash = mix(ash, vec3(0.13, 0.123, 0.13), flake * (0.18 + 0.82 * drifted) * near * 0.80);
	ash = mix(ash, ash * 0.72, drifted * 0.45);
	// right underfoot, every grain
	float feet = 1.0 - smoothstep(3.0, 13.0, far_);
	ash *= mix(1.0, mix(0.78, 1.17, vn(p * 38.0) * 0.6 + vn(p * 71.0) * 0.4), feet);
	float cover = smoothstep(0.10, 0.65, deep + (mid - 0.45) * 0.7);
	cover = max(cover, smoothstep(0.22, 0.62, COLOR.b + (mid - 0.5) * 0.8) * 0.94);
	cover = max(cover, smoothstep(0.52, 0.62, mid + (big - 0.5) * 0.6) * 0.55 * (1.0 - COLOR.g));     // it gets everywhere
	col = mix(col, ash, cover);
	// steep faces are where it has just slid: smoother, and darker
	float slip = smoothstep(0.90, 0.76, n.y);
	col = mix(col, mix(vec3(0.335, 0.325, 0.340), vec3(0.440, 0.425, 0.430), fbm(vec2(dot(p, vec2(-way.y, way.x)) * 2.2, wp.y * 0.6))), slip * 0.75 * max(cover, 0.6));

	// ---- the places that the ash has drawn back from
	float lip = 0.0;
	for (int m = 0; m < 3; m++) {
		if (marks[m].z < 0.5) { continue; }
		vec2 o = p - marks[m].xy;
		float r = length(o) + (vn(p * 1.5) - 0.5) * 0.26 + (fine - 0.5) * 0.10;
		vec3 bare = mix(vec3(0.085, 0.080, 0.090), vec3(0.175, 0.165, 0.175), fine);
		if (m == 2) {                     // two pairs of prints: one long, and one the size of hers, tried over and over
			for (int f = 0; f < 8; f++) {
				float ff = float(f);
				bool his = f < 2;
				vec2 c = his ? vec2(-0.55 + 0.34 * ff, 0.05 + 0.10 * ff) : vec2(0.24 + 0.19 * mod(ff, 2.0) + 0.035 * ff, -0.42 + 0.13 * (ff - 2.0));
				float s = his ? 1.0 : 0.56;
				vec2 q = (o - c) / s;
				q.x += (his ? 0.12 : 0.05 * sin(ff * 5.0)) * q.y;
				float sole = length((q - vec2(0.0, -0.10)) / vec2(0.098, 0.165));
				float heel = length((q - vec2(0.0, 0.165)) / vec2(0.072, 0.082));
				float d = min(sole, heel) + (vn(p * 21.0) - 0.5) * 0.35;
				bare = mix(bare, vec3(0.46, 0.445, 0.44) * mix(0.80, 1.1, grit), smoothstep(1.15, 0.80, d) * (his ? 0.85 : 0.62));
			}
		}
		col = mix(col, bare, smoothstep(1.16, 0.98, r));
		lip = smoothstep(0.98, 1.16, r) * smoothstep(1.75, 1.22, r);
		col = mix(col, vec3(0.60, 0.585, 0.575) * mix(0.90, 1.06, grit), lip * 0.75);
	}
	// ---- glass
	float gl = smoothstep(0.35, 0.62, COLOR.g + (mid - 0.5) * 0.5) * (1.0 - smoothstep(0.3, 1.0, deep));
	vec2 gc = cells(p * 0.55 + (mid - 0.5) * 1.2);
	vec3 glass = mix(vec3(0.075, 0.105, 0.098), vec3(0.205, 0.265, 0.235), gc.y * 0.7 + big * 0.4);
	glass = mix(glass, vec3(0.50, 0.56, 0.52), smoothstep(0.035, 0.0, gc.x) * 0.55);
	glass = mix(glass, vec3(0.33, 0.33, 0.325), smoothstep(0.48, 0.70, mid) * 0.55);          // scum and smoke in it
	glass *= mix(0.80, 1.15, fine);
	col = mix(col, glass, gl);

	ALBEDO = pow(col, vec3(1.8));
	pn = fine * 0.6 + ripple * 0.12 * cover;
	NORMAL = normalize((VIEW_MATRIX * vec4(n + vec3(way.x, 0.0, way.y) * ripple * 0.17 * cover * near, 0.0)).xyz);
	ROUGHNESS = mix(1.0, 0.42, gl);
	SPECULAR = mix(0.0, 0.22, gl);
	// a few coals, deep down, that nobody has told
	float coal = step(0.997, hash2(floor(p * 7.0) + 3.0)) * smoothstep(0.34, 0.10, length(fract(p * 7.0) - 0.5)) * cover * near;
	EMISSION = vec3(0.85, 0.20, 0.03) * coal * (0.35 + 0.65 * heed) * (0.6 + 0.4 * sin(TIME * 1.3 + p.x * 3.0));
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (pn - 0.3) * 0.30;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(-0.10, 0.62, ndl) * ATTENUATION;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += LIGHT_COLOR * pow(max(dot(NORMAL, h), 0.0), 70.0) * (1.0 - ROUGHNESS) * 0.22 * ATTENUATION;
}
