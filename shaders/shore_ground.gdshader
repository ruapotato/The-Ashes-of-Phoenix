// Sand, turf, rock and sea bed. COLOR.rgb is the ground's own colour, COLOR.a how much of it is paved.
// Under the water it goes blue with depth, and nets of sunlight move over it.
shader_type spatial;

uniform float tide = 0.0;
uniform float day = 1.0;
uniform float caustic = 1.0;

varying vec3 wp;

float h2(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * 0.1031);
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

vec2 h22(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	a += dot(a, a.yzx + 33.33);
	return fract((a.xx + a.yz) * a.zy);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

// distance to the nearest cell edge: cobbles, and the net of light on the sea bed
float cell(vec2 p, float t, out float id) {
	vec2 n = floor(p);
	vec2 f = fract(p);
	float a = 8.0;
	float b = 8.0;
	id = 0.0;
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 g = vec2(float(i), float(j));
			vec2 o = h22(n + g);
			o = 0.5 + 0.42 * sin(t + 6.2831 * o);
			float d = length(g + o - f);
			if (d < a) {
				b = a;
				a = d;
				id = h2(n + g + 7.0);
			} else if (d < b) {
				b = d;
			}
		}
	}
	return b - a;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 c = COLOR.rgb;
	float n = vn(wp.xz * 0.6) * 0.5 + vn(wp.xz * 2.7) * 0.3 + vn(wp.xz * 9.0) * 0.2;
	c *= 0.84 + 0.32 * n;
	float under = tide - wp.y;
	// ripples in the sand, where the water has been over it
	float sandy = smoothstep(0.02, 0.10, c.r - c.b) * smoothstep(-0.9, 0.3, under) * smoothstep(5.5, 2.0, under);
	float rib = sin(wp.x * 3.1 + wp.z * 5.3 + vn(wp.xz * 0.45) * 9.0);
	c *= 1.0 + rib * 0.055 * sandy;
	float id;
	if (COLOR.a > 0.05) {
		float e = cell(wp.xz * 1.5, 1.3, id);
		vec3 st = mix(vec3(0.40, 0.41, 0.40), vec3(0.58, 0.55, 0.48), id) * (0.7 + 0.4 * n);
		st *= 0.45 + 0.55 * smoothstep(0.03, 0.14, e);
		c = mix(c, st, COLOR.a * smoothstep(0.25, 0.55, COLOR.a + (n - 0.5) * 0.5));
	}
	float wet = smoothstep(-0.35, 0.05, under);
	c *= mix(1.0, 0.74, wet);
	if (under > 0.0) {
		float k = 1.0 - exp(-under * 0.13);
		c = mix(c, vec3(0.05, 0.25, 0.33) * (0.30 + 0.70 * day), k);
		float e1 = cell(wp.xz * 0.62 + wp.y * 0.2, TIME * 0.75, id);
		float e2 = cell(wp.xz * 0.95 + 11.0, TIME * 0.6 + 2.0, id);
		float net = smoothstep(0.13, 0.0, e1) * 0.6 + smoothstep(0.11, 0.0, e2) * 0.45;
		EMISSION = vec3(0.75, 0.98, 0.80) * net * caustic * day * 0.20 * smoothstep(0.1, 0.9, under) * exp(-under * 0.16);
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.35, 0.35, ndl) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
}
