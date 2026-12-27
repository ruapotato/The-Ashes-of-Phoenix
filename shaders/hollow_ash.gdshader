// Somebody the fire left behind: a shape of cold ash, its surface always creeping, lit a little from within.
// hold 1 whole .. 0 blown away.  crust 0 soft ash .. 1 baked hard, cracked, and red in the cracks.  warm: the coal in it.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 pale : source_color = vec3(0.60, 0.605, 0.63);
uniform vec3 dark : source_color = vec3(0.17, 0.175, 0.20);
uniform float scale_ = 7.0;
uniform float feet = 0.0;             // how high up its foot is ragged (m)
uniform float paint = 0.0;            // 1: the shades painted into the mesh count
uniform vec3 rim_ : source_color = vec3(0.62, 0.72, 0.95);
instance uniform float hold = 1.0;
instance uniform float crust = 0.0;
instance uniform float warm = 0.0;
instance uniform float hit = 0.0;

varying vec3 at;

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
	at = VERTEX;
	float soft = 1.0 - crust;
	float n = vnoise(VERTEX * scale_ - vec3(0.0, TIME * 0.5, 0.0)) - 0.5;
	VERTEX += NORMAL * n * 0.030 * soft * (7.0 / scale_) + vec3(n, (1.0 - hold) * 0.7, n) * (1.0 - hold) * 0.7;
}

void fragment() {
	float drift = TIME * 0.28 * (1.0 - crust);
	vec3 q = at * scale_ - vec3(0.0, drift, 0.0);
	float n = vnoise(q) * 0.6 + vnoise(q * 2.7) * 0.4;
	float lost = (1.0 - hold) * 1.15 + smoothstep(feet, 0.0, at.y) * 0.45 * step(0.001, feet);
	float grain_ = n;
	if (hold < 0.999) {
		grain_ = vnoise(at * scale_ * 4.6 - vec3(0.0, TIME * 1.4, 0.0)) * 0.75 + n * 0.25;
	}
	if (grain_ < lost - 0.02) {
		discard;
	}
	float edge = smoothstep(0.10, 0.0, grain_ - lost + 0.02) * step(0.02, lost);
	float streak = vnoise(at * vec3(3.4, 0.9, 3.4) * scale_ * 0.6 - vec3(0.0, drift, 0.0));
	vec3 g = mix(dark, pale, smoothstep(0.15, 0.85, streak * 0.55 + n * 0.45));
	float crack = 0.0;
	if (crust + warm > 0.001) {          // (most of what wears this has none)
		float ck = abs(vnoise(at * scale_ * 0.95 + 7.0) * 0.7 + vnoise(at * scale_ * 2.6 + 3.0) * 0.3 - 0.5);
		crack = smoothstep(0.017, 0.0, ck) * smoothstep(0.35, 0.6, vnoise(at * scale_ * 0.4 + 21.0) + crust * 0.4);
	}
	vec3 baked = mix(vec3(0.05, 0.035, 0.035), vec3(0.20, 0.14, 0.13), n);
	g *= mix(vec3(1.0), COLOR.rgb, paint);
	ALBEDO = mix(g, baked, crust * 0.9) + vec3(0.9, 0.5, 0.25) * hit * 0.6;
	EMISSION = vec3(1.0, 0.36, 0.07) * (crack * (crust * 2.4 + warm * 1.2) + edge * (0.10 + 1.1 * (1.0 - hold))) + ALBEDO * 0.05 + vec3(1.0, 0.7, 0.4) * hit * 0.7;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	vec3 l = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += l * smoothstep(-0.12, 0.22, ndl) * ATTENUATION;
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.5);
	DIFFUSE_LIGHT += l * rim_ * fres * 0.8 * ATTENUATION;
}
