// Sea cliffs, stacks and the inside of the cave: rock laid down in beds, tide-marked, weedy at the water line.
shader_type spatial;

uniform vec3 pale : source_color = vec3(0.80, 0.72, 0.58);
uniform vec3 dark : source_color = vec3(0.52, 0.44, 0.40);
uniform vec3 seam : source_color = vec3(0.66, 0.42, 0.30);
uniform vec3 turf : source_color = vec3(0.42, 0.56, 0.24);
uniform float turf_amount = 0.0;    // grass on whatever faces up, above turf_from
uniform float turf_from = 1.0;
uniform float guano = 0.0;          // what a great many birds do to a cliff
uniform float guano_from = 8.0;
uniform float tide = 0.0;
uniform float day = 1.0;
uniform float bed = 1.7;            // how thick the beds are
uniform float glow = 0.0;           // the cave: weed that gives off a little light of its own
uniform vec3 glow_color : source_color = vec3(0.15, 0.75, 0.62);
uniform vec3 deep_tint : source_color = vec3(0.05, 0.25, 0.33);
uniform float murk = 0.11;
uniform float caustic = 1.0;

varying vec3 wp;
varying vec3 wn;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vn(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(wn);
	float big = vn(wp * 0.22);
	float mid = vn(wp * vec3(0.9, 1.6, 0.9) + 5.0);
	float fine = vn(wp * 3.3);
	float y = wp.y / bed + big * 1.6 + mid * 0.22;
	float layer = floor(y);
	float in_bed = fract(y);
	float tone = fract(sin(layer * 91.7) * 437.5);
	vec3 c = mix(dark, pale, 0.25 + 0.75 * tone);
	c = mix(c, seam, step(0.80, tone) * 0.7);
	c *= mix(0.66, 1.0, smoothstep(0.0, 0.14, in_bed) * smoothstep(1.0, 0.93, in_bed));   // the shadow line between beds
	c *= 0.80 + 0.40 * (mid * 0.55 + fine * 0.45);
	float crack = smoothstep(0.055, 0.0, abs(vn(vec3(wp.x * 0.7, wp.y * 0.14, wp.z * 0.7) + 20.0) - 0.5)) * step(abs(n.y), 0.75);
	c *= 1.0 - 0.38 * crack;
	float flat_ = smoothstep(0.62, 0.82, n.y + (mid - 0.5) * 0.25);
	float white = guano * smoothstep(guano_from, guano_from + 4.0, wp.y) * smoothstep(0.35, 0.6, vn(vec3(wp.x * 1.3, wp.y * 0.16, wp.z * 1.3)) + 0.18 * flat_);
	c = mix(c, vec3(0.90, 0.89, 0.83), white * 0.8);
	c = mix(c, turf * (0.75 + 0.5 * mid), turf_amount * flat_ * smoothstep(turf_from, turf_from + 0.8, wp.y));
	float up = wp.y - tide;
	// barnacles, then weed, then dark wet rock
	c = mix(c, c * 0.62, smoothstep(1.0, 0.3, up + (mid - 0.5)));
	c = mix(c, vec3(0.20, 0.27, 0.13) * (0.6 + 0.8 * fine), 0.75 * smoothstep(0.45, 0.0, up + (mid - 0.5) * 0.8) * smoothstep(-5.0, -0.5, up) * smoothstep(0.3, 0.6, mid));
	if (up < 0.0) {
		c = mix(c, deep_tint * (0.3 + 0.7 * day), 1.0 - exp(up * murk));
		vec2 q = wp.xz * 0.7 + wp.y * 0.35;
		float net = smoothstep(0.075, 0.0, abs(vn(vec3(q, TIME * 0.4)) - 0.5)) * smoothstep(0.3, 0.7, vn(vec3(q * 0.5, TIME * 0.2 + 9.0)));
		EMISSION += vec3(0.7, 0.95, 0.8) * net * caustic * day * 0.16 * exp(up * 0.15) * (0.4 + 0.6 * max(n.y, 0.0));
	}
	if (glow > 0.0) {
		// a scatter of small lights, thickest in drifts along the walls
		float drift = smoothstep(0.48, 0.78, vn(wp * 0.42 + 40.0)) * (1.0 - 0.75 * smoothstep(0.5, 0.9, n.y));
		float spot = smoothstep(0.66, 0.80, vn(wp * 4.6 + 11.0)) + 0.35 * smoothstep(0.52, 0.8, vn(wp * 1.7));
		EMISSION += glow_color * drift * spot * glow;
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float lit = smoothstep(-0.10, 0.16, dot(NORMAL, LIGHT)) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
}
