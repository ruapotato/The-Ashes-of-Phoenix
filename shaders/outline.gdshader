// Inverted-hull ink outline, used as a next_pass.
shader_type spatial;
render_mode cull_front, unshaded, world_vertex_coords;

uniform float width = 0.008;
uniform vec3 color : source_color = vec3(0.12, 0.04, 0.03);


// Soft hip skinning (used by Nix's pelvis): the lower part of the mesh follows each thigh.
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

void vertex() {
	if (hip_skin > 0.0) {
		vec3 rest = (inverse(MODEL_MATRIX) * vec4(VERTEX, 1.0)).xyz;
		vec3 n = normalize(transpose(mat3(MODEL_MATRIX)) * NORMAL);
		VERTEX = (MODEL_MATRIX * vec4(hip_bend(rest, UV2, false), 1.0)).xyz;
		NORMAL = mat3(MODEL_MATRIX) * normalize(hip_bend(n, UV2, true));
	}
	VERTEX += normalize(NORMAL) * width;
}

void fragment() {
	ALBEDO = color;
}
