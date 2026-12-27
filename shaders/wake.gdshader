// Broken water behind a swimmer (SwimFx._wake): white where it curls over, in torn flecks that thin out with age (vertex alpha).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

varying vec3 at;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float across = 1.0 - abs(UV.x * 2.0 - 1.0);
	float torn = noise(at.xz * 7.0 + TIME * 0.25) * 0.6 + noise(at.xz * 17.0 - TIME * 0.4) * 0.4;
	float left = smoothstep(1.0 - COLOR.a * 1.05, 1.18 - COLOR.a * 0.85, torn * 0.75 + across * 0.45);
	ALBEDO = mix(vec3(0.74, 0.90, 0.95), vec3(0.97, 1.0, 1.0), left);
	ALPHA = clamp(left * (0.35 + 0.55 * COLOR.a) + across * COLOR.a * 0.10, 0.0, 0.9);
}
