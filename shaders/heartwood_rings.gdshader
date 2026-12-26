// A floor cut across the grain: the tree's years, ring outside ring, with the long cracks that run in from the bark.
shader_type spatial;

uniform vec3 dark : source_color = vec3(0.30, 0.17, 0.09);
uniform vec3 light_ : source_color = vec3(0.66, 0.44, 0.25);
uniform vec2 heart = vec2(0.0);
uniform float ring_width = 0.42;
uniform float wet = 0.0;
uniform vec3 moss : source_color = vec3(0.22, 0.34, 0.16);
uniform float moss_amount = 0.0;

varying vec3 wp;
varying vec3 wn;
varying float shade_n;

float h2(vec2 p) {
	p = fract(p * vec2(0.3183, 0.3679) + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * 23.0 * (p.x + p.y));
}
float n2(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float f2(vec2 p) {
	return n2(p) * 0.55 + n2(p * 2.1 + 5.3) * 0.30 + n2(p * 4.3 + 9.1) * 0.15;
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz - heart;
	float d = length(p) + (f2(wp.xz * 0.33) - 0.5) * 1.6;
	float k = d / ring_width;
	float id = floor(k);
	float f = fract(k);
	float w = 0.35 + 0.5 * h2(vec2(id, 4.0));                  // good years and lean ones
	float late = smoothstep(w, 0.97, f) * (1.0 - smoothstep(0.97, 1.0, f));
	float fine = sin(d / ring_width * 25.0) * 0.5 + 0.5;
	float a = atan(p.y, p.x);
	float rays = n2(vec2(a * 46.0, d * 0.7));
	float ck = abs(n2(vec2(a * 3.2 + 9.0, d * 0.10)) - 0.5);
	float crack = (1.0 - smoothstep(0.004, 0.022, ck)) * smoothstep(1.0, 4.0, d);
	float up = smoothstep(0.6, 0.9, wn.y);
	float grit = f2(wp.xz * 2.3);
	float v = 0.72 - late * 0.62 - fine * 0.10 + (rays - 0.5) * 0.18 + (grit - 0.5) * 0.45 + (h2(vec2(id, 1.0)) - 0.5) * 0.22;
	vec3 col = mix(dark, light_, clamp(v, 0.0, 1.0));
	col = mix(col, dark * 0.28, crack * 0.9);
	vec3 side = mix(dark * 0.55, light_ * 0.62, f2(vec2((wp.x + wp.z) * 2.6, wp.y * 0.8)));
	col = mix(side, col, up);
	col *= 1.0 - 0.35 * wet;
	if (moss_amount > 0.0) {
		col = mix(col, moss * (0.6 + 0.8 * grit), smoothstep(0.50, 0.66, f2(wp.xz * 0.5 + 3.0)) * moss_amount * up);
	}
	ALBEDO = col * COLOR.rgb;
	shade_n = grit;
	ROUGHNESS = mix(1.0, 0.25, wet);
	SPECULAR = 0.35 * wet;
}

void light() {
	float ndl = dot(NORMAL, LIGHT) + (shade_n - 0.5) * 0.3;
	float lit = mix(smoothstep(-0.08, 0.14, ndl), clamp(ndl, 0.0, 1.0), 0.4) * ATTENUATION;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * lit;
	vec3 hv = normalize(VIEW + LIGHT);
	SPECULAR_LIGHT += LIGHT_COLOR / PI * pow(max(dot(NORMAL, hv), 0.0), 40.0) * SPECULAR_AMOUNT * ATTENUATION;
}
