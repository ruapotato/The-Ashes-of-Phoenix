// The Burnt Keep's masonry: hand-laid courses (in metres, from UV, so they follow a curved wall), soot that ran up
// the walls, patches where the stone got hot enough to slump and glaze, cracks that never quite went out, lichen.
// Cel-shaded like toon.gdshader. course = 0 gives plain stone, or charred wood with `stretch`.
shader_type spatial;

uniform vec3 stone_a : source_color = vec3(0.50, 0.48, 0.47);
uniform vec3 stone_b : source_color = vec3(0.38, 0.36, 0.38);
uniform vec3 soot_color : source_color = vec3(0.105, 0.095, 0.105);
uniform vec3 lichen : source_color = vec3(0.56, 0.60, 0.50);
uniform float soot = 0.5;
uniform float melt = 0.35;
uniform float ember = 0.0;
uniform float lichen_amount = 0.25;
uniform float course = 0.46;       // height of one course of stones, in metres
uniform float by_world = 0.0;      // 1: lay the courses by world position (loose blocks have no useful UV)
uniform vec3 stretch = vec3(1.0);  // squeeze the noise along an axis: wood grain, trunks
uniform float shade_soft = 0.07;
uniform float rim = 0.12;

varying vec3 wp;
varying vec3 wn;
varying float gloss;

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

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 q = wp * stretch;
	float big = fbm(q * 0.35 + 3.0);
	float fine = fbm(q * 2.6);
	vec3 col = mix(stone_a, stone_b, smoothstep(0.3, 0.7, big));
	col *= mix(0.80, 1.14, smoothstep(0.36, 0.64, fine));
	float molten = smoothstep(0.60 - melt * 0.25, 0.74 - melt * 0.25, fbm(q * 0.45 + 21.0)) * step(0.001, melt);
	if (course > 0.0) {
		vec2 uv = UV;
		if (by_world > 0.5) {
			vec3 a = abs(n);
			uv = a.y > 0.6 ? wp.xz : (a.x > a.z ? wp.zy : wp.xy);
		}
		uv += (vec2(vnoise(wp * 0.9), vnoise(wp * 0.9 + 31.7)) - 0.5) * 0.22;
		uv /= course;
		float row = floor(uv.y);
		uv.x = uv.x * (0.46 + 0.22 * hash3(vec3(row, 2.0, 5.0))) + row * 0.5 + hash3(vec3(row, 3.0, 1.0));
		vec2 cell = floor(uv);
		vec2 g = abs(fract(uv) - 0.5);
		float edge = max(g.x, g.y);
		float mortar = smoothstep(0.435, 0.485, edge) * (1.0 - molten);
		float bevel = smoothstep(0.28, 0.44, edge) * (1.0 - molten * 0.7);
		float tint = hash3(vec3(cell, 9.0));
		float shift = hash3(vec3(cell, 4.0));
		col *= (0.78 + 0.40 * tint) * (1.0 - bevel * 0.16);
		col = mix(col, col * vec3(1.12, 0.98, 0.86), step(0.72, shift) * 0.8);
		col = mix(col, col * vec3(0.86, 0.95, 1.10), step(shift, 0.25) * 0.8);
		col = mix(col, col * 0.34, mortar);
	}
	// soot ran upward, in tongues
	float tongue = fbm(vec3(q.x * 0.9, q.y * 0.16, q.z * 0.9) + 11.0);
	float black = smoothstep(0.66 - soot * 0.42, 0.86 - soot * 0.42, tongue + (fine - 0.5) * 0.16);
	col = mix(col, soot_color * (0.7 + 0.7 * fine), black * 0.86);
	col = mix(col, soot_color * vec3(1.25, 1.15, 1.35) * (0.9 + 0.8 * big), molten * 0.72);
	// lichen has got a foothold, low down and wherever it can lie flat
	float hold = smoothstep(3.4, 0.0, wp.y - 1.0) * 0.6 + smoothstep(0.4, 0.9, n.y);
	float spots = smoothstep(0.50, 0.80, vnoise(wp * 7.0 + 40.0) * 0.45 + vnoise(wp * 19.0) * 0.55) * smoothstep(0.40, 0.70, fbm(wp * 0.7 + 12.0));
	col = mix(col, mix(lichen, vec3(0.64, 0.58, 0.42), smoothstep(0.4, 0.7, vnoise(wp * 1.1 + 5.0)) * 0.5) * (0.7 + 0.5 * fine), clamp(spots * hold * lichen_amount * 1.3, 0.0, 0.62));
	col *= 1.0 - smoothstep(0.15, -0.75, n.y) * 0.32;
	ALBEDO = col * COLOR.rgb;
	// cracks with a little fire left in them
	if (ember > 0.0) {
		float vein = abs(fbm(q * 1.15 + 60.0) - 0.5);
		float where_ = smoothstep(0.60, 0.76, fbm(q * 0.27 + 90.0)) * smoothstep(0.40, 0.62, vnoise(q * 1.7 + 33.0));
		float breath = 0.55 + 0.45 * sin(TIME * 0.9 + wp.x * 0.5 + wp.z * 0.4);
		float glow = smoothstep(0.016, 0.0, vein) * where_ * breath;
		EMISSION = vec3(1.7, 0.42, 0.06) * glow * ember;
	}
	gloss = molten;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-shade_soft, shade_soft, ndl) * ATTENUATION;
	vec3 l = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += l * lit;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += l * vec3(1.0, 0.85, 0.7) * fres * rim * (0.35 + 0.65 * lit);
	vec3 h = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += l * smoothstep(0.955, 0.99, dot(NORMAL, h)) * gloss * 0.12 * lit;
}
