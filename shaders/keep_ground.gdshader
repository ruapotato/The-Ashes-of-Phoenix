// The ground of the keep: trodden char and drifted ash, with cobbles where the vertex colour's alpha says so.
shader_type spatial;

uniform vec3 cobble_a : source_color = vec3(0.43, 0.41, 0.41);
uniform vec3 cobble_b : source_color = vec3(0.27, 0.26, 0.29);
uniform vec3 ash : source_color = vec3(0.58, 0.565, 0.58);
uniform float ash_amount = 0.5;
uniform float ember = 0.0;

varying vec3 wp;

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
	return vnoise(p) * 0.5 + vnoise(p * 2.2 + 5.0) * 0.3 + vnoise(p * 4.9 + 9.0) * 0.2;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// distance to the nearest edge between scattered cells, how far from the middle of this one, and which it is
vec3 cells(vec2 g, float tall) {
	vec2 ig = floor(g);
	vec2 fg = fract(g);
	float d1 = 9.0;
	float d2 = 9.0;
	float id = 0.0;
	for (int y = -1; y <= 1; y++) {
		for (int x = -1; x <= 1; x++) {
			vec2 o = vec2(float(x), float(y));
			vec2 c = o + vec2(hash12(ig + o), hash12(ig + o + 57.0)) * 0.75 + 0.12 - fg;
			float d = length(c * vec2(1.0, tall));
			if (d < d1) {
				d2 = d1;
				d1 = d;
				id = hash12(ig + o + 11.0);
			} else if (d < d2) {
				d2 = d;
			}
		}
	}
	return vec3(d2 - d1, d1, id);
}

float line_(float d, float w, float px) {
	return (1.0 - smoothstep(w, w + px, d)) * clamp(w * 2.0 / px, 0.0, 1.0);
}

void fragment() {
	vec2 p = wp.xz;
	float px = max(length(dFdx(wp)), length(dFdy(wp))) + 0.0005;
	float soft = fbm(p * 0.8);
	float grit = fbm(p * 5.0);
	vec3 col = COLOR.rgb * mix(0.74, 1.18, smoothstep(0.32, 0.66, soft)) * mix(0.86, 1.10, grit);
	// burnt earth: a crust baked hard and cracked into plates, each a little lighter or darker, with cinders lying on it
	vec3 pl = cells(p * 0.95 + (vec2(soft, grit) - 0.5) * 0.6, 1.0);
	col *= 0.88 + 0.24 * pl.z;
	col *= 1.0 + 0.10 * smoothstep(0.05, 0.12, pl.x) * smoothstep(0.30, 0.14, pl.x);
	col = mix(col, COLOR.rgb * 0.34, line_(pl.x / 0.95, 0.012 + 0.030 * vnoise(p * 0.7 + 9.0), px) * 0.85);
	vec3 cn = cells(p * 7.5, 1.0 + 0.6 * hash12(floor(p * 7.5)));
	float cinder = step(0.80, cn.z) * (1.0 - smoothstep(0.16, 0.16 + px * 7.5, cn.y / (0.5 + 0.9 * fract(cn.z * 31.0)))) * smoothstep(0.40, 0.55, fbm(p * 0.6 + 44.0) + 0.12);
	col = mix(col, mix(vec3(0.055, 0.05, 0.055), vec3(0.075, 0.068, 0.07), step(0.93, cn.z)) * (0.8 + 0.5 * grit), cinder * 0.85 * smoothstep(0.09, 0.03, px));
	float drift = 0.0;
	// cobbles: rounded stones packed any way they would go, sunk where the ash has filled them
	float laid = smoothstep(0.30, 0.62, COLOR.a + (fbm(p * 1.3 + 30.0) - 0.5) * 0.7);
	if (laid > 0.0) {
		vec3 cb = cells(p * 3.1 + (vec2(soft, grit) - 0.5) * 0.5, 1.15);
		float gap = smoothstep(0.03, 0.16, cb.x);
		vec3 stone = mix(cobble_a, cobble_b, cb.z) * mix(0.84, 1.1, grit) * mix(1.12, 0.86, smoothstep(0.0, 0.55, cb.y));
		vec3 laid_col = mix(vec3(0.15, 0.135, 0.135), stone, gap);
		col = mix(col, laid_col, laid);
		drift = (1.0 - gap) * laid * 0.22;
	}
	// ash lies in the hollows: a thin dusting first, then a drift with an edge to it, combed by the wind into small ripples
	float lie = fbm(p * vec2(0.22, 0.30) + 80.0) + sin(p.x * 1.6 + p.y * 2.6 + soft * 5.0) * 0.045 + (grit - 0.5) * 0.10 + (soft - 0.5) * 0.22;
	float dust = smoothstep(0.40, 0.62, lie) * 0.45;
	float deep = smoothstep(0.585, 0.60 + px * 0.6, lie + (vnoise(p * 3.3) - 0.5) * 0.05);
	float ph = (p.x * 0.8 + p.y * 1.9) * 3.4 + fbm(p * 0.45) * 7.0 + fbm(p * 1.7 + 30.0) * 1.8;
	float saw = fract(ph / 6.2832);
	float ripple = (smoothstep(0.0, 0.70, saw) - smoothstep(0.70, 0.74 + px * 1.2, saw)) * smoothstep(0.10, 0.03, px);
	vec3 ash_col = ash * mix(0.80, 1.06, soft) * (0.90 + 0.14 * ripple) * (0.95 + 0.10 * vnoise(p * 23.0));
	float ashy = max(dust, deep) * ash_amount;
	col = mix(col, ash_col, clamp(ashy * (1.0 - laid * 0.55) * 1.15 + drift * ash_amount, 0.0, 0.88));
	ALBEDO = col;
	if (ember > 0.0) {
		float seed = hash12(floor(p * 3.0));
		vec2 f = fract(p * 3.0) - 0.5;
		float coal = step(0.985, seed) * smoothstep(0.24, 0.05, length(f)) * smoothstep(0.55, 0.7, fbm(p * 0.12 + 14.0));
		EMISSION = vec3(1.8, 0.45, 0.06) * coal * ember * (0.5 + 0.5 * sin(TIME * 1.3 + seed * 900.0));
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(-0.30, 0.38, ndl) * ATTENUATION;
}
