// Everybody in the towns (scripts/gen/villager.gd): a whole person is one skinned mesh and one draw. What a piece is made
// of comes with each vertex, UV2.x: its place in the person's own palette. UV is measured in metres over the cloth.
shader_type spatial;

// 0 skin, 1 hair, 2 main cloth, 3 shirt, 4 legs, 5 boots, 6 belt leather, 7 metal, 8 apron, 9 ink, 10 eye, 11 lips,
// 12 straw, 13 wood, 14 trimming, 15 what glows
uniform vec4 pal[16] : source_color;
uniform vec4 iris_dark : source_color = vec4(0.2, 0.1, 0.05, 1.0);
uniform float blink = 0.0;         // 0 open .. 1 shut
uniform float droop = 0.0;         // how heavy the lids are at rest
uniform vec2 gaze = vec2(0.0);     // where they are looking (in eye radii, x toward their left)
uniform float jaw = 0.0;           // 0 shut .. 1 mid-word
uniform float plaid = 0.0;         // > 0: a check woven into the main cloth

varying flat int slot;
varying vec3 v_tint;
varying float v_soft;
varying float v_spec;
varying float v_rim;
varying float v_n;
varying float v_grain;
varying vec3 v_up;

float hash2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float vnoise2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}

float fbm2(vec2 p) {
	return vnoise2(p) * 0.55 + vnoise2(p * 2.3 + 7.1) * 0.30 + vnoise2(p * 5.1 + 3.7) * 0.15;
}

void vertex() {
	slot = int(UV2.x + 0.5);
	v_tint = COLOR.rgb;
	if (slot == 11) {
		VERTEX.y -= UV.y * jaw * 0.011;      // the lower lip, and the dark behind it
	}
	v_up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

vec3 eye_colour(vec2 e) {
	float side = sign(v_tint.r - 0.5);
	vec2 p = e;
	vec3 iris_a = pal[10].rgb;
	vec3 iris_b = iris_dark.rgb;
	vec3 col = mix(vec3(0.94, 0.92, 0.91), vec3(0.62, 0.58, 0.66), smoothstep(0.0, 0.8, p.y));
	vec2 q = vec2((p.x - gaze.x + 0.06 * side) * 1.25, p.y - 0.04 - gaze.y);
	float d = length(q);
	vec3 iris = mix(iris_a, iris_b, smoothstep(-0.6, 0.6, q.y));
	iris = mix(iris, iris_b * 0.35, smoothstep(0.56, 0.70, d));
	iris = mix(iris, vec3(0.05, 0.02, 0.02), smoothstep(0.36, 0.31, d));
	iris += iris_a * smoothstep(0.42, 0.0, length(q - vec2(0.0, -0.42))) * 0.6;
	col = mix(col, iris, smoothstep(0.73, 0.69, d));
	col = mix(col, vec3(0.98), smoothstep(0.20, 0.16, length(q - vec2(-0.24, 0.28))));
	col = mix(col, vec3(0.98), smoothstep(0.09, 0.07, length(q - vec2(0.26, -0.28))) * 0.8);
	// the lid comes down over all of it, with the lashes at its edge
	float open = 0.68 - 0.20 * p.x * p.x + 0.08 * p.x * side;
	float shut = -0.55 + 0.25 * p.x * p.x;
	float lash = mix(open, shut, clamp(blink + droop * (1.0 - blink), 0.0, 1.0));
	col = mix(col, col * 0.55, smoothstep(lash - 0.30, lash, p.y) * 0.6);
	col = mix(col, vec3(0.13, 0.04, 0.03), smoothstep(lash - 0.05, lash + 0.01, p.y));
	col = mix(col, pal[0].rgb * vec3(0.90, 0.82, 0.80), smoothstep(lash + 0.12, lash + 0.17, p.y));
	return col;
}

void fragment() {
	vec3 c = pal[slot].rgb;
	vec2 m = UV;
	float near = 1.0 - smoothstep(0.0012, 0.0045, fwidth(m.x) + fwidth(m.y));      // (fine weave is only for close to)
	v_soft = 0.10;
	v_spec = 0.0;
	v_rim = 0.25;
	v_grain = 0.0;
	v_n = 0.5;
	vec3 glow = vec3(0.0);
	float under = smoothstep(0.15, -0.75, normalize(v_up).y) * 0.26;
	if (slot == 10) {
		c = eye_colour(UV);
		ALBEDO = vec3(0.0);
		EMISSION = c * 0.0;
		glow = c;
		under = 0.0;
	} else {
		c *= v_tint;
		if (slot == 0) {
			v_soft = 0.55;
			glow = c * 0.07;
		} else if (slot == 1) {
			float s = vnoise2(vec2(m.x * 150.0, m.y * 9.0)) * 0.6 + vnoise2(vec2(m.x * 420.0, m.y * 16.0)) * 0.4;
			c *= mix(1.0, 0.72 + 0.5 * s, 0.35 + 0.5 * near);
			v_n = s;
			v_grain = 0.4;
			v_soft = 0.16;
			v_rim = 0.5;
		} else if (slot == 2 || slot == 3 || slot == 4 || slot == 8 || slot == 14) {
			float n = fbm2(m * 26.0);
			c *= mix(0.86, 1.07, smoothstep(0.36, 0.64, n));
			if (slot == 2 && plaid > 0.0) {
				vec2 f = abs(fract(m * vec2(13.0, 13.0)) - 0.5);
				float bars = step(0.36, f.x) + step(0.36, f.y);
				c = mix(c, pal[14].rgb * v_tint, bars * 0.30 * plaid);
			}
			vec2 w = m * 330.0;
			float weave = (sin(w.x + PI * floor(w.y / PI)) * 0.5 + 0.5) * 0.6 + (abs(sin(w.y))) * 0.4;
			c *= mix(1.0, 0.84 + 0.26 * weave, near);
			v_n = n;
			v_grain = 0.35;
			v_soft = 0.12;
			v_rim = 0.3;
		} else if (slot == 5 || slot == 6) {
			float n2 = fbm2(m * 34.0);
			c *= mix(0.80, 1.12, n2);
			v_n = n2;
			v_grain = 0.3;
			v_spec = 0.12;
		} else if (slot == 7) {
			v_spec = 0.9;
			v_rim = 0.5;
			glow = c * 0.10;
		} else if (slot == 12) {
			float st = sin(m.x * 260.0 + 2.2 * vnoise2(m * 40.0)) * 0.5 + 0.5;
			float st2 = sin(m.y * 420.0) * 0.5 + 0.5;
			c *= mix(0.92, 0.70 + 0.28 * st + 0.18 * st2, near) * mix(0.9, 1.06, vnoise2(m * 30.0));
		} else if (slot == 13) {
			c *= mix(0.78, 1.12, vnoise2(vec2(m.x * 90.0, m.y * 7.0)));
		} else if (slot == 15) {
			glow = c * 1.5;
		}
		ALBEDO = c * (1.0 - under);
	}
	EMISSION = glow;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (slot == 10) {
		// the eye takes the light of the place without a shadow edge across it
		ALBEDO = c * 0.55;
		EMISSION = c * 0.42;
		v_soft = 1.6;
		v_rim = 0.0;
	}
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (v_n - 0.5) * v_grain;
	float lit = smoothstep(-v_soft, v_soft, ndl) * ATTENUATION;
	vec3 l = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += l * lit;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += l * vec3(1.0, 0.85, 0.7) * fres * v_rim * (0.35 + 0.65 * lit);
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += l * smoothstep(0.93, 0.96, dot(NORMAL, h)) * v_spec * lit;
}
