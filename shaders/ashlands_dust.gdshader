// Anything left standing in the Ashlands: whatever colour it was, with the ash settled on every upward face of it, blown into
// its corners and streaked down its sides. `kind`: 0 plain, 1 coursed stone, 2 boards, 3 tiles, 4 bark, 5 plaster, 6 flags on a floor.
shader_type spatial;

uniform vec3 tint : source_color = vec3(0.4);
uniform vec3 tint2 : source_color = vec3(0.3);
uniform int kind = 0;
uniform float dust = 1.0;
uniform float scale = 1.0;
uniform float shine = 0.0;
uniform vec3 glow : source_color = vec3(0.0);

#define KIND 99
#include "res://shaders/surface.gdshaderinc"

varying vec3 wp;
varying vec3 wn;
varying float pn;

float h3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float v3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return v3(p) * 0.55 + v3(p * 2.3 + 7.1) * 0.30 + v3(p * 5.1 + 3.7) * 0.15; }

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
#include "res://shaders/surface_vertex.gdshaderinc"
}

void fragment() {
	vec3 n = normalize(wn);
	float big = fbm(wp * 0.35 * scale + 4.0);
	float fine = fbm(wp * 2.4 * scale);
	float grit = v3(wp * 13.0);
	vec3 base = mix(tint2, tint, 0.62);
	vec2 q = face.x > 0.5 ? sp : bare_frame();
	if (kind == 1 || kind == 6) {
		q = wall_frame(wp, n, 2.1 / scale);
	} else if (kind == 3) {
		q = up_slope(q, wp, n);
	}
	vec2 px = max(abs(dFdx(q)), abs(dFdy(q))) + 0.00001;
	vec2 wide = vec2(max(length(dFdx(wp)), length(dFdy(wp)))) * 0.6;
	float groove = 0.0;
	vec3 col;
	if (kind == 1) {
		col = masonry(base, q, px, 1.05 / scale, groove);
	} else if (kind == 2) {
		col = wood(base, q, px, false, groove);
	} else if (kind == 3) {
		col = roof(base, q, px);
	} else if (kind == 4) {
		col = bark(base, q * 0.55 * scale, px * 0.55 * scale, groove);
	} else if (kind == 5) {
		col = plaster(base, wide, wp, n);
	} else if (kind == 6) {
		col = masonry(base, q, px, 1.5 / scale, groove);
	} else {
		col = stone(base, wide, groove);
	}
	float line = 1.0 - groove;
	col *= mix(0.95, 1.04, smoothstep(0.47, 0.53, fine * 0.6 + big * 0.5)) * 1.22;
	// soot running down
	col *= mix(1.0, 0.84, smoothstep(0.62, 0.66, fbm(vec3(wp.x * 1.4, wp.y * 0.10, wp.z * 1.4) + 40.0)));
	col *= mix(0.90, 1.08, grit);
	// ash on top of everything, and in the joints
	vec3 ash = mix(vec3(0.46, 0.45, 0.46), vec3(0.62, 0.60, 0.585), big) * mix(0.90, 1.06, grit) * mix(0.88, 1.08, fine);
	float lay = smoothstep(0.62, 0.80, n.y + (fine - 0.5) * 0.9);
	lay = max(lay, (1.0 - line) * 0.40 * step(-0.2, n.y));
	lay = max(lay, smoothstep(0.60, 0.66, big * 0.6 + fine * 0.5) * 0.24 * smoothstep(-0.1, 0.5, n.y));
	col = mix(col, ash, clamp(lay * dust, 0.0, 1.0));
	ALBEDO = pow(col, vec3(1.8));
	EMISSION = glow;
	pn = fine;
	ROUGHNESS = mix(1.0, 0.35, shine);
	SPECULAR = shine * 0.5;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (pn - 0.5) * 0.30;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(-0.08, 0.26, ndl) * ATTENUATION;
	float fres = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * vec3(0.92, 0.95, 1.0) * fres * 0.16 * ATTENUATION;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += LIGHT_COLOR * pow(max(dot(NORMAL, h), 0.0), 40.0) * shine * 0.5 * ATTENUATION;
}
