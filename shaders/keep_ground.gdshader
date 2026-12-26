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

void fragment() {
	vec2 p = wp.xz;
	float soft = fbm(p * 0.8);
	float grit = fbm(p * 5.0);
	vec3 col = COLOR.rgb * mix(0.74, 1.18, smoothstep(0.32, 0.66, soft)) * mix(0.86, 1.10, grit);
	float drift = 0.0;
	// cobbles: rounded stones packed any way they would go, sunk where the ash has filled them
	float laid = smoothstep(0.30, 0.62, COLOR.a + (fbm(p * 1.3 + 30.0) - 0.5) * 0.7);
	if (laid > 0.0) {
		vec2 g = p * 3.1 + (vec2(soft, grit) - 0.5) * 0.5;
		vec2 ig = floor(g);
		vec2 fg = fract(g);
		float d1 = 9.0;
		float d2 = 9.0;
		float id = 0.0;
		for (int y = -1; y <= 1; y++) {
			for (int x = -1; x <= 1; x++) {
				vec2 o = vec2(float(x), float(y));
				vec2 c = o + vec2(hash12(ig + o), hash12(ig + o + 57.0)) * 0.75 + 0.12 - fg;
				float d = length(c * vec2(1.0, 1.15));
				if (d < d1) {
					d2 = d1;
					d1 = d;
					id = hash12(ig + o + 11.0);
				} else if (d < d2) {
					d2 = d;
				}
			}
		}
		float gap = smoothstep(0.03, 0.16, d2 - d1);
		vec3 stone = mix(cobble_a, cobble_b, id) * mix(0.84, 1.1, grit) * mix(1.12, 0.86, smoothstep(0.0, 0.55, d1));
		vec3 laid_col = mix(vec3(0.15, 0.135, 0.135), stone, gap);
		col = mix(col, laid_col, laid);
		drift = (1.0 - gap) * laid * 0.22;
	}
	// ash lies in the hollows and blows into long soft ripples
	float lie = fbm(p * vec2(0.22, 0.30) + 80.0) + sin(p.x * 1.6 + p.y * 2.6 + soft * 5.0) * 0.045;
	float ashy = smoothstep(0.40, 0.78, lie + (grit - 0.5) * 0.10 + (soft - 0.5) * 0.22) * ash_amount;
	col = mix(col, ash * mix(0.80, 1.06, soft), clamp(ashy * (1.0 - laid * 0.55) * 1.15 + drift * ash_amount, 0.0, 0.85));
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
