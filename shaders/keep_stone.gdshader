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

#define KIND 99
#include "res://shaders/surface.gdshaderinc"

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
#include "res://shaders/surface_vertex.gdshaderinc"
}

void fragment() {
	vec3 n = normalize(wn);
	vec3 q = wp * stretch;
	float big = fbm(q * 0.35 + 3.0);
	float fine = fbm(q * 2.6);
	vec3 col = mix(stone_a, stone_b, smoothstep(0.42, 0.58, big));
	float molten = smoothstep(0.60 - melt * 0.25, 0.74 - melt * 0.25, fbm(q * 0.45 + 21.0)) * step(0.001, melt);
	float groove = 0.0;
	vec3 clean = mix(stone_a, stone_b, 0.4);
	vec2 own = face.x > 0.5 ? sp : bare_frame();
	vec2 uv = own;
	if (course > 0.0) {
		uv = UV;
		if (by_world > 0.5) {
			uv = wall_frame(wp, n, course * 4.0);
		}
	}
	vec2 px = max(abs(dFdx(uv)), abs(dFdy(uv))) + 0.00001;
	vec2 wide = vec2(max(length(dFdx(wp)), length(dFdy(wp)))) * 0.6;
	vec3 laid;
	if (course > 0.0) {
		laid = masonry(clean, uv, px, course * 2.0, groove);
	} else if (stretch.y < 1.0) {
		laid = wood(clean, own, px, false, groove);
	} else if (stretch.y > 1.0) {
		laid = charred(clean, own, px, groove);
	} else {
		laid = stone(clean, wide, groove);
	}
	col = mix(col * laid / max(clean, vec3(0.001)), col * mix(0.86, 1.10, fine), molten);
	// soot ran upward, in tongues
	float tongue = fbm(vec3(q.x * 0.9, q.y * 0.16, q.z * 0.9) + 11.0);
	float black = smoothstep(0.70 - soot * 0.42, 0.80 - soot * 0.42, tongue + (fine - 0.5) * 0.16);
	col = mix(col, soot_color * (0.7 + 0.7 * fine), black * mix(0.40, 0.86, smoothstep(0.10, 0.40, soot)));
	col = mix(col, soot_color * vec3(1.25, 1.15, 1.35) * (0.9 + 0.8 * big), molten * 0.72);
	// lichen has got a foothold, low down and wherever it can lie flat
	float hold = smoothstep(3.4, 0.0, wp.y - 1.0) * 0.6 + smoothstep(0.4, 0.9, n.y);
	float spots = smoothstep(0.62, 0.66, vnoise(wp * 7.0 + 40.0) * 0.45 + vnoise(wp * 19.0) * 0.55) * smoothstep(0.40, 0.70, fbm(wp * 0.7 + 12.0));
	col = mix(col, mix(lichen, vec3(0.64, 0.58, 0.42), smoothstep(0.4, 0.7, vnoise(wp * 1.1 + 5.0)) * 0.5) * (0.7 + 0.5 * fine), clamp(spots * hold * lichen_amount * 1.6, 0.0, 0.75));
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
