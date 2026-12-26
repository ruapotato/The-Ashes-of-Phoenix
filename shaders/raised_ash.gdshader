// Somebody made of ash who has been asked, politely, to get up again: grey, coming away at the edges, lit from within.
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;

instance uniform float hold = 1.0;      // 1 whole, 0 gone

float hash13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash13(i), hash13(i + vec3(1, 0, 0)), f.x), mix(hash13(i + vec3(0, 1, 0)), hash13(i + vec3(1, 1, 0)), f.x), f.y),
			mix(mix(hash13(i + vec3(0, 0, 1)), hash13(i + vec3(1, 0, 1)), f.x), mix(hash13(i + vec3(0, 1, 1)), hash13(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

varying vec3 at;

void vertex() {
	at = VERTEX;
	VERTEX += NORMAL * sin(TIME * 5.0 + VERTEX.y * 9.0) * 0.008;
}

void fragment() {
	float n = noise3(at * 9.0 + vec3(0.0, -TIME * 0.8, 0.0)) * 0.6 + noise3(at * 23.0) * 0.4;
	if (n > hold * 1.25 - 0.02) {
		discard;
	}
	float crack = smoothstep(0.10, 0.0, abs(noise3(at * 6.0 + 7.0) - 0.5));
	float brink = smoothstep(hold * 1.25 - 0.16, hold * 1.25 - 0.02, n);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = mix(vec3(0.055, 0.058, 0.068), vec3(0.17, 0.175, 0.195), n);
	EMISSION = vec3(0.16, 0.46, 0.80) * (crack * 0.75 + rim * 0.22) + vec3(1.0, 0.5, 0.15) * brink * 1.6;
	ROUGHNESS = 1.0;
}
