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
}

void fragment() {
	vec3 n = normalize(wn);
	float big = fbm(wp * 0.35 * scale + 4.0);
	float fine = fbm(wp * 2.4 * scale);
	float grit = v3(wp * 13.0);
	float along = abs(n.x) > abs(n.z) ? wp.z : wp.x;
	vec3 col = mix(tint2, tint, smoothstep(0.25, 0.72, fine * 0.6 + big * 0.5));
	float line = 1.0;
	if (kind == 1) {
		float y = wp.y * 1.9 * scale + (fine - 0.5) * 0.16;
		float row = floor(y);
		float x = along * 1.15 * scale + 0.5 * mod(row, 2.0) + 0.3 * h3(vec3(row, 1.0, 2.0));
		vec2 f = abs(vec2(fract(x), fract(y)) - 0.5);
		line = smoothstep(0.5, 0.40, max(f.x * 0.98, f.y));
		col *= mix(0.80, 1.20, h3(vec3(floor(x), row, 5.0)));
		col *= mix(0.46, 1.0, line);
	} else if (kind == 2) {
		float x = along * 5.2 * scale;
		float b = floor(x);
		line = smoothstep(0.5, 0.42, abs(fract(x) - 0.5));
		float g = v3(vec3(x * 5.0, wp.y * 0.9 * scale, b * 3.0));
		col *= mix(0.78, 1.16, h3(vec3(b, 3.0, 1.0))) * mix(0.80, 1.12, g) * mix(0.42, 1.0, line);
	} else if (kind == 3) {
		float y = wp.y * 3.1 * scale + (fine - 0.5) * 0.25;
		float row = floor(y);
		float x = along * 3.0 * scale + 0.5 * mod(row, 2.0);
		float id = h3(vec3(floor(x), row, 8.0));
		line = smoothstep(0.5, 0.38, abs(fract(x) - 0.5)) * smoothstep(0.0, 0.22, fract(y));
		col *= mix(0.72, 1.22, id) * mix(0.44, 1.0, line);
	} else if (kind == 4) {
		// long plates of bark, split by heat into blocks, like the end of a log on a fire
		float x = along * 1.1 * scale + 2.2 * fbm(vec3(along * 0.5, wp.y * 0.16, 3.0));
		float y = wp.y * 0.42 * scale + 1.4 * fbm(vec3(along * 0.9, wp.y * 0.3, 9.0));
		vec2 f = abs(vec2(fract(x), fract(y + 0.5 * mod(floor(x), 2.0))) - 0.5);
		line = smoothstep(0.5, 0.33, max(f.x, f.y * 0.98 + 0.02));
		col *= mix(0.72, 1.25, h3(vec3(floor(x), floor(y + 0.5 * mod(floor(x), 2.0)), 4.0))) * mix(0.30, 1.0, line);
	} else if (kind == 5) {
		float gone = smoothstep(0.52, 0.56, fbm(wp * 0.9 + 30.0) * 0.8 + fine * 0.25);
		col = mix(col, tint2 * mix(0.6, 1.0, step(0.12, fract(wp.y * 3.0))), gone);
	}
	col *= 1.22;
	if (kind == 6) {
		vec2 g = wp.xz * 0.95 * scale + (vec2(v3(wp * 0.9), v3(wp * 0.9 + 9.0)) - 0.5) * 0.25;
		float row = floor(g.y);
		g.x += 0.5 * mod(row, 2.0) + 0.3 * h3(vec3(row, 4.0, 1.0));
		vec2 f = abs(fract(g) - 0.5);
		line = smoothstep(0.5, 0.455, max(f.x, f.y));
		col *= mix(0.72, 1.22, h3(vec3(floor(g), 6.0))) * mix(0.36, 1.0, line);
	}
	// soot running down
	col *= mix(1.0, 0.78, smoothstep(0.55, 0.74, fbm(vec3(wp.x * 1.4, wp.y * 0.10, wp.z * 1.4) + 40.0)));
	col *= mix(0.90, 1.08, grit);
	// ash on top of everything, and in the joints
	vec3 ash = mix(vec3(0.46, 0.45, 0.46), vec3(0.62, 0.60, 0.585), big) * mix(0.90, 1.06, grit) * mix(0.88, 1.08, fine);
	float lay = smoothstep(0.50, 0.95, n.y + (fine - 0.5) * 0.9);
	lay = max(lay, (1.0 - line) * 0.40 * step(-0.2, n.y));
	lay = max(lay, smoothstep(0.50, 0.78, big * 0.6 + fine * 0.5) * 0.28);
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
