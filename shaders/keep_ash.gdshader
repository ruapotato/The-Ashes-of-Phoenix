// Somebody made of ash, standing where they stood. The surface creeps slowly upward and is always just about to
// blow away; `gone` 0..1 lets it.
shader_type spatial;
render_mode cull_disabled;

uniform vec3 pale : source_color = vec3(0.66, 0.64, 0.655);
uniform vec3 dark : source_color = vec3(0.44, 0.42, 0.45);
uniform float warm = 0.35;
instance uniform float gone = 0.0;

varying vec3 at;
varying vec3 wp;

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
	float n = vnoise(VERTEX * 7.0 - vec3(0.0, TIME * 0.4, 0.0)) - 0.5;
	VERTEX += NORMAL * n * 0.028 + vec3(n, gone * 0.9, n) * gone * 0.8;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 q = at * 6.0 - vec3(0.0, TIME * 0.22, 0.0);
	float n = vnoise(q) * 0.6 + vnoise(q * 2.7) * 0.4;
	float feet = smoothstep(0.30, 0.0, at.y) * 0.42;       // they are not quite attached to the floor
	if (n < feet + gone * 1.1 - 0.02) {
		discard;
	}
	float edge = smoothstep(0.10, 0.0, n - feet - gone * 1.1 + 0.02);
	ALBEDO = mix(dark, pale, smoothstep(0.22, 0.78, vnoise(at * vec3(26.0, 9.0, 26.0) - vec3(0.0, TIME * 0.35, 0.0)) * 0.55 + n * 0.45)) * mix(0.68, 1.06, smoothstep(0.0, 1.5, at.y));
	float spark = smoothstep(0.80, 0.90, vnoise(at * 11.0 - vec3(0.0, TIME * 0.5, 0.0)));
	EMISSION = vec3(1.5, 0.45, 0.08) * (edge * (0.25 + gone * 2.5) + spark * warm) + ALBEDO * 0.07;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	vec3 l = LIGHT_COLOR / PI;
	DIFFUSE_LIGHT += l * smoothstep(-0.15, 0.25, ndl) * ATTENUATION;
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.5);
	DIFFUSE_LIGHT += l * vec3(1.0, 0.92, 0.85) * fres * 0.7;
}
