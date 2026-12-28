// Spirit on fire: a clear brown liquor, lying still, with a thin blue flame running about on the top of it that turns yellow
// only where it gets up high. Nothing in it is thick, and there is no crust.
shader_type spatial;
render_mode unshaded, shadows_disabled;

uniform vec3 deep : source_color = vec3(0.075, 0.022, 0.012);
uniform vec3 amber : source_color = vec3(0.46, 0.17, 0.035);
uniform vec3 blue : source_color = vec3(0.10, 0.26, 0.95);
uniform vec3 tip : source_color = vec3(1.0, 0.62, 0.22);

varying vec3 wp;

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float n2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wp.xz;
	float t = TIME;
	// the liquor: long slow swells, with the lamps in them
	float swell = n2(p * 0.7 + vec2(t * 0.10, -t * 0.07)) * 0.6 + n2(p * 1.9 - vec2(t * 0.16, t * 0.05)) * 0.4;
	vec3 c = mix(deep, amber, smoothstep(0.30, 0.80, swell) * 0.75);
	c += vec3(0.42, 0.20, 0.06) * smoothstep(0.70, 0.86, n2(p * vec2(1.3, 2.6) + vec2(t * 0.22, t * 0.13))) * 0.6;
	// the flame: sheets that wander, brightest along their edge, gone a moment later
	vec2 q = p + (vec2(n2(p * 1.1 + t * 0.5), n2(p * 1.1 + 20.0 - t * 0.45)) - 0.5) * 1.5;
	float f = n2(q * 0.85 + vec2(t * 0.45, -t * 0.32)) * 0.62 + n2(q * 2.4 - vec2(t * 0.8, -t * 0.6)) * 0.38;
	float sheet = smoothstep(0.54, 0.72, f);
	float edge = smoothstep(0.050, 0.0, abs(f - 0.56));
	float lick = 0.75 + 0.25 * n2(p * 3.0 + t * 4.0);
	c += blue * (0.26 * sheet + 0.55 * edge) * lick;
	c = mix(c, tip, smoothstep(0.72, 0.86, f) * 0.45 * lick);
	ALBEDO = c;
}
