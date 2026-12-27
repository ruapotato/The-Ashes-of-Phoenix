// What the softer great ones are covered with: lint, feathers, wax and old cloth. Worked out in the piece's own space (or along
// its length), so it goes along with a thing that moves. Its settings have the toon shader's names, so one can stand in for the other.
shader_type spatial;

uniform int kind = 0;                       // 0 lint and down, 1 feather (along the UV), 2 wax, 3 cloth
uniform int detail = 2;                     // the graphics step
uniform vec3 albedo : source_color = vec3(1.0);
uniform vec3 albedo2 : source_color = vec3(1.0);
uniform float gradient = 0.0;
uniform vec3 emission : source_color = vec3(0.0);
uniform float rim = 0.3;
uniform vec3 rim_color : source_color = vec3(1.0, 0.85, 0.7);
uniform float shade_soft = 0.15;
uniform float spec = 0.0;
uniform float size = 1.0;                   // above 1: the whole pattern finer
uniform float strands = 0.5;                // how plainly the fibres show
uniform float threads = 0.0;                // bits of coloured thread in it
uniform vec3 stain : source_color = vec3(0.16, 0.12, 0.12);
uniform float stained = 0.4;
uniform float embers = 0.0;                 // still alight along its burnt ends

varying vec3 at;
varying float up;
varying float tone;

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

void vertex() {
	at = VERTEX * size + vec3(23.0);
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
}

void fragment() {
	vec3 c = mix(albedo, albedo2, UV.y * gradient) * COLOR.rgb;
	float big = vnoise(at * 2.1);
	vec3 hot = vec3(0.0);
	tone = big - 0.5;
	if (kind == 0) {
		c *= 0.80 + 0.36 * big;
		if (detail > 0) {
			// felted: long fibres, two ways across each other, some light and some dark
			vec3 q = at + (big - 0.5) * 0.9;
			float a = vnoise(q * vec3(5.0, 34.0, 7.0));
			float b = vnoise(q.zxy * vec3(6.0, 30.0, 5.0) + 9.0);
			c *= 1.0 + strands * (0.55 * (smoothstep(0.62, 0.86, a) + smoothstep(0.66, 0.90, b)) - 0.50 * (smoothstep(0.36, 0.16, a) + smoothstep(0.32, 0.12, b)));
			tone += (a - 0.5) * 0.6;
			if (threads > 0.0 && detail > 1) {
				float t = abs(vnoise(at * 3.1 + 40.0) - 0.5);
				float some = smoothstep(0.56, 0.62, vnoise(at * 1.3 + 71.0));
				vec3 dye = mix(vec3(0.70, 0.26, 0.24), vec3(0.22, 0.46, 0.56), step(0.5, vnoise(at * 0.9 + 5.0)));
				c = mix(c, dye, threads * some * smoothstep(0.016, 0.007, t));
			}
		}
		c = mix(c, stain, stained * smoothstep(0.35, -0.7, up + (big - 0.5) * 0.8));
	} else if (kind == 1) {
		// a quill down the middle of either face, and barbs that slant off it to the edge
		float side = cos(UV.x * 6.28318);
		float quill = smoothstep(0.17, 0.07, abs(side));
		float barb = sin((UV.y * 21.0 - abs(side) * 3.2) * 6.28318 * 0.8 + big * 3.0);
		c *= 0.84 + 0.30 * big;
		c *= 1.0 - strands * 0.42 * smoothstep(0.1, 0.9, barb) * (1.0 - quill);
		c = mix(c, c * 1.35 + 0.03, quill * 0.8);
		if (detail > 0) {
			// scorched from the end inwards, unevenly
			float burn = UV.y + (vnoise(at * 6.5) - 0.5) * 0.75;
			c = mix(c, stain, stained * smoothstep(0.62, 0.92, burn));
			float edge = smoothstep(0.05, 0.0, abs(burn - 0.93));
			hot = vec3(1.0, 0.34, 0.06) * edge * embers * (0.75 + 0.25 * sin(TIME * 2.3 + at.x * 5.0));
		}
		tone += barb * 0.12;
	} else if (kind == 2) {
		// run, and set, and run over that; soot in it, and lighter where it is thin
		float run = vnoise(at * vec3(8.0, 1.5, 8.0));
		c *= 0.72 + 0.46 * smoothstep(0.25, 0.75, run);
		if (detail > 0) {
			float lap = fract(at.y * 5.5 + big * 1.6 + run * 0.5);
			c *= 1.0 - 0.20 * smoothstep(0.80, 0.97, lap);
			float speck = vnoise(at * 24.0);
			c = mix(c, stain, stained * (0.7 * smoothstep(0.80, 0.87, speck) + 0.75 * smoothstep(0.56, 0.86, vnoise(at * vec3(5.0, 1.1, 5.0) + 13.0))));
			tone += (run - 0.5) * 0.5 - 0.25 * smoothstep(0.80, 0.97, lap);
		}
		float thin = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
		hot = albedo2 * vec3(1.0, 0.58, 0.22) * (0.03 + 0.22 * thin);
	} else {
		c *= 0.74 + 0.44 * smoothstep(0.3, 0.7, big);
		if (detail > 0) {
			float warp = sin(at.x * 95.0 + big * 4.0) * sin(at.y * 95.0 + big * 3.0) + sin(at.z * 95.0) * 0.4;
			c *= 1.0 + strands * 0.20 * warp;
			c = mix(c, stain, stained * smoothstep(0.55, 0.78, vnoise(at * 4.3 + 3.0)));
			c = mix(c, c * 1.5 + 0.03, 0.6 * smoothstep(0.74, 0.82, vnoise(at * 11.0)));
		}
	}
	c *= 1.0 - 0.28 * smoothstep(0.15, -0.75, up);
	ALBEDO = c;
	EMISSION = emission + hot;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + tone * 0.35;
	float lit = smoothstep(-shade_soft, shade_soft, ndl) * ATTENUATION;
	vec3 l = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += l * lit;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += l * rim_color * fres * rim * (0.35 + 0.65 * lit);
	SPECULAR_LIGHT += l * smoothstep(0.92, 0.97, dot(NORMAL, normalize(VIEW + LIGHT)) + tone * 0.03) * spec * lit;
}
