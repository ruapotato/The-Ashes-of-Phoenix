// Inverted-hull ink outline, used as a next_pass.
shader_type spatial;
render_mode cull_front, unshaded, world_vertex_coords;

uniform float width = 0.008;
uniform vec3 color : source_color = vec3(0.12, 0.04, 0.03);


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

// Spring-bone jiggle: vertices near jiggle_center (and its mirror across x) are pushed by an offset
// that the model's Spring3 simulation supplies each frame.
uniform float jiggle_radius = 0.0;
uniform vec3 jiggle_center = vec3(0.0);
uniform vec3 jiggle_a = vec3(0.0);  // offset for the +X side
uniform vec3 jiggle_b = vec3(0.0);  // offset for the -X side

vec3 jiggle(vec3 v) {
	float wa = 1.0 - smoothstep(0.0, jiggle_radius, distance(v, jiggle_center));
	float wb = 1.0 - smoothstep(0.0, jiggle_radius, distance(v, jiggle_center * vec3(-1.0, 1.0, 1.0)));
	return v + jiggle_a * wa + jiggle_b * wb;
}


// Living fire: locks ripple and lick upward toward their tips, with bright bands running along them.
// fire_phase is set per mesh so no two locks move together.
uniform float fire = 0.0;
uniform float fire_speed = 2.2;   // how quickly the flames change shape
uniform float fire_clock = -1.0;   // 0 or more: the flames keep this time instead of the engine's
instance uniform float fire_phase = 0.0;

vec3 fire_wave(vec3 v, vec2 uv) {
	float w = uv.y * uv.y * fire;
	float t = fire_clock >= 0.0 ? fire_clock : TIME * fire_speed;
	float p = fire_phase;
	v.x += (sin(t * 7.3 + uv.y * 9.0 + p) * 0.6 + sin(t * 13.1 + uv.y * 17.0 + p * 2.3) * 0.4) * 0.040 * w;
	v.z += (cos(t * 6.1 + uv.y * 8.0 + p * 1.7) * 0.6 + sin(t * 11.7 + uv.y * 15.0 + p) * 0.4) * 0.040 * w;
	v.y += (sin(t * 9.0 + p * 3.1) * 0.5 + 0.5) * 0.045 * w;
	return v;
}

void vertex() {
	if (hip_skin > 0.0 || jiggle_radius > 0.0 || fire > 0.0) {
		vec3 rest = (inverse(MODEL_MATRIX) * vec4(VERTEX, 1.0)).xyz;
		vec3 n = normalize(transpose(mat3(MODEL_MATRIX)) * NORMAL);
		if (fire > 0.0) {
			rest = fire_wave(rest, UV);
		}
		if (jiggle_radius > 0.0) {
			rest = jiggle(rest);
		}
		if (hip_skin > 0.0) {
			rest = hip_bend(rest, UV2, false);
			n = normalize(hip_bend(n, UV2, true));
		}
		VERTEX = (MODEL_MATRIX * vec4(rest, 1.0)).xyz;
		NORMAL = mat3(MODEL_MATRIX) * n;
	}
	VERTEX += normalize(NORMAL) * width;
}

void fragment() {
	ALBEDO = color;
}
