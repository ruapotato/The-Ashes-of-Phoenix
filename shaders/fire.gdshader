// Fire that burns: every flame in the world that is not hair or feather (see Mats.flame).
// Made for tongues built along +Y with UV.y running 0 at the root to 1 at the tip. They stretch and shrink, bend
// with a wave that climbs them, and their tips tear off and rise.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec3 albedo : source_color = vec3(1.0, 0.25, 0.03);    // the ragged edge
uniform vec3 albedo2 : source_color = vec3(1.0, 0.85, 0.3);    // the heart of it
uniform float glow = 2.0;
uniform float fire = 1.0;          // how wildly it burns
uniform float fire_speed = 1.0;
instance uniform float fire_phase = 0.0;

varying float ph;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	// no two tongues move together: each takes its beat from where it stands and how it is turned
	ph = fire_phase + dot(MODEL_MATRIX[3].xyz, vec3(3.1, 1.7, 2.3)) + MODEL_MATRIX[0].x * 2.0 + MODEL_MATRIX[0].z * 3.3;
	float t = TIME * fire_speed;
	float u = UV.y;
	float h = max(VERTEX.y, 0.0);
	float lick = sin(t * 7.0 + ph) * 0.6 + sin(t * 11.3 + ph * 2.1) * 0.4;
	VERTEX.y += h * u * lick * 0.30 * fire;
	float sway = h * u * 0.17 * fire;
	VERTEX.x += sway * (sin(t * 7.5 - u * 5.0 + ph) + 0.5 * sin(t * 12.7 - u * 9.0 + ph * 2.3));
	VERTEX.z += sway * (cos(t * 6.7 - u * 4.6 + ph * 1.7) + 0.5 * sin(t * 13.9 - u * 8.0 + ph));
}

void fragment() {
	float t = TIME * fire_speed;
	float a = UV.x * TAU;
	float n = vnoise3(vec3(cos(a) * 0.9 + ph, UV.y * 3.4 - t * 3.6, sin(a) * 0.9 + ph * 0.7)) * 0.65
		+ vnoise3(vec3(cos(a) * 1.9, UV.y * 7.0 - t * 5.4 + ph, sin(a) * 1.9)) * 0.35;
	// the tip is torn away in scraps that climb and vanish
	// (and the last of it always goes: a tongue drawn out to a point would end in a wire)
	if (n < smoothstep(0.36, 0.90, UV.y) * 0.72 + smoothstep(0.78, 0.90, UV.y)) {
		discard;
	}
	float face = clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0);
	float heat = face * 0.62 + (n - 0.5) * 1.1 + 0.26 - UV.y * 0.66;
	vec3 c = mix(albedo, mix(albedo, albedo2, 0.42), smoothstep(0.12, 0.18, heat));
	c = mix(c, albedo2 * vec3(1.0, 0.84, 0.7), smoothstep(0.42, 0.48, heat));
	c = mix(c, mix(albedo2, vec3(1.0, 0.95, 0.8), 0.5), smoothstep(0.74, 0.80, heat));
	// (bright enough to glow, not so bright that every colour in it burns out to the same yellow)
	ALBEDO = c * (0.92 + 0.14 * glow);
}
