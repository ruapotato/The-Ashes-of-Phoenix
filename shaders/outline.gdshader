// Inverted-hull ink outline, used as a next_pass.
shader_type spatial;
render_mode cull_front, unshaded, world_vertex_coords;

uniform float width = 0.008;
uniform vec3 color : source_color = vec3(0.12, 0.04, 0.03);


// Soft hip skinning (used by Nix's pelvis): the lower part of the mesh follows each thigh.
uniform float hip_skin = 0.0;
uniform vec2 hip_angle = vec2(0.0);          // thigh pitch: x = +X leg, y = -X leg
uniform vec2 hip_joint = vec2(-0.035, 0.0);  // joint (y, z) in mesh space
uniform vec2 hip_range = vec2(-0.21, 0.03);  // y where the weight is 1 -> 0

vec3 hip_bend(vec3 v, float ref_x, float ref_y, bool is_dir) {
	// below the crotch the legs are separate surfaces: split them sharply; above it, blend widely
	float half_w = mix(0.003, 0.09, smoothstep(-0.185, -0.125, ref_y));
	float side = smoothstep(-half_w, half_w, ref_x);
	float w = (1.0 - smoothstep(hip_range.x, hip_range.y, ref_y)) * hip_skin;
	float a = mix(hip_angle.y, hip_angle.x, side) * w;
	float c = cos(a);
	float s = sin(a);
	vec2 d = v.yz - (is_dir ? vec2(0.0) : hip_joint);
	v.yz = vec2(d.x * c - d.y * s, d.x * s + d.y * c) + (is_dir ? vec2(0.0) : hip_joint);
	return v;
}

void vertex() {
	if (hip_skin > 0.0) {
		vec3 rest = (inverse(MODEL_MATRIX) * vec4(VERTEX, 1.0)).xyz;
		vec3 n = normalize(transpose(mat3(MODEL_MATRIX)) * NORMAL);
		VERTEX = (MODEL_MATRIX * vec4(hip_bend(rest, rest.x, rest.y, false), 1.0)).xyz;
		NORMAL = mat3(MODEL_MATRIX) * hip_bend(n, rest.x, rest.y, true);
	}
	VERTEX += normalize(NORMAL) * width;
}

void fragment() {
	ALBEDO = color;
}
