// The nap on a thing made of lint: the same shape again a little farther out, with most of it missing. Used as a next_pass,
// two or three deep. Left out altogether on the lowest graphics step.
shader_type spatial;

uniform int detail = 2;
uniform float far = 0.05;                   // how far out this layer stands
uniform float thin = 0.5;                   // how much of it is missing
uniform float density = 16.0;
uniform float gradient = 0.0;

varying vec3 at;
varying float up;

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
	up = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz).y;
	VERTEX += NORMAL * far + vec3(0.0, -far * 0.5, 0.0);
	if (detail == 0) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float n = vnoise(at * density);
	if (n < thin) {
		discard;
	}
	ALBEDO = COLOR.rgb * (0.92 + 0.55 * (n - thin)) * (1.0 - 0.3 * smoothstep(0.2, -0.7, up));
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * smoothstep(-0.45, 0.45, dot(NORMAL, LIGHT)) * ATTENUATION;
}
