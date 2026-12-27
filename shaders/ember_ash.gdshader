// Ember, at the end of her hearts: ash, hot in the cracks, coming away from the top down. (The foes have their own, foe_ash.gdshader;
// this one keeps the bend of her hips, and goes by her height.)
shader_type spatial;
render_mode cull_disabled, diffuse_toon, specular_disabled;

instance uniform float hold = 1.0;      // 1 whole, 0 gone
uniform float floor_y = 0.0;            // the ground she kneels on
uniform float born = 0.0;               // 1: not going but coming, out of the fire, from the feet up

// Soft hip skinning (used by Ember's pelvis): the lower part of the mesh follows each thigh.
uniform float hip_skin = 0.0;
uniform vec2 hip_angle = vec2(0.0);          // thigh pitch: x = +X leg, y = -X leg
uniform vec2 hip_joint = vec2(-0.035, 0.0);  // joint (y, z) in mesh space

vec3 hip_rot(vec3 v, float a, bool is_dir) {
	float c = cos(a);
	float s = sin(a);
	vec2 d = v.yz - (is_dir ? vec2(0.0) : hip_joint);
	v.yz = vec2(d.x * c - d.y * s, d.x * s + d.y * c) + (is_dir ? vec2(0.0) : hip_joint);
	return v;
}

// Linear-blend skinning: w.x = weight of the +X thigh, w.y = weight of the -X thigh (stored in UV2,
// smoothed along the surface at build time so the two legs never drag on each other).
vec3 hip_bend(vec3 v, vec2 w, bool is_dir) {
	w *= hip_skin;
	return v * (1.0 - w.x - w.y) + hip_rot(v, hip_angle.x, is_dir) * w.x + hip_rot(v, hip_angle.y, is_dir) * w.y;
}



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
varying float high;

void vertex() {
	at = VERTEX;
	if (hip_skin > 0.0) {
		VERTEX = hip_bend(VERTEX, UV2, false);
		NORMAL = normalize(hip_bend(NORMAL, UV2, true));
	}
	high = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y - floor_y;
	VERTEX += NORMAL * sin(TIME * 5.0 + VERTEX.y * 9.0) * 0.008;
}

void fragment() {
	float n = noise3(at * 9.0 + vec3(0.0, -TIME * 0.8, 0.0)) * 0.6 + noise3(at * 23.0) * 0.4;
	// what is highest goes first
	float left = born > 0.5 ? hold * 2.6 - clamp(high, 0.0, 1.9) * 0.80 : hold * 1.75 - clamp(high, 0.0, 1.3) * 0.45;
	if (n > left) {
		discard;
	}
	float crack = smoothstep(0.10, 0.0, abs(noise3(at * 6.0 + 7.0) - 0.5));
	float brink = smoothstep(left - 0.14, left, n);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	ALBEDO = mix(vec3(0.070, 0.062, 0.062), vec3(0.24, 0.225, 0.22), n);
	EMISSION = vec3(1.0, 0.30, 0.05) * crack * 0.55 * hold + vec3(0.10, 0.09, 0.09) * rim + vec3(1.0, 0.42, 0.10) * brink * 2.0;
	if (born > 0.5) {
		// new flame: gold where she is just coming, deepening to red behind it
		float fresh = 1.0 - smoothstep(0.0, 0.9, left - n);
		float lick = noise3(at * 7.0 + vec3(0.0, -TIME * 3.5, 0.0));
		ALBEDO = vec3(0.30, 0.05, 0.02);
		EMISSION = mix(vec3(0.62, 0.05, 0.01), vec3(1.0, 0.36, 0.05), clamp(fresh * 0.8 + lick * 0.5 + rim * 0.4 - 0.15, 0.0, 1.0)) * (0.55 + 0.45 * fresh);
	}
	ROUGHNESS = 1.0;
}
