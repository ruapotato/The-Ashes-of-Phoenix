// One of Ember's eyes with its lids and lashes (FaceMesh.eye), its middle at the origin. How far it is open is told by the
// model's own scale: y against x, 1 = open, 0 = shut. It is not really flattened: the lid slides down over the ball.
// UV2.x: 10 the ball (UV = place on it), 17 the lids, 18 the lashes (UV = which way they go to shut).
shader_type spatial;

uniform vec3 iris_a : source_color = vec3(0.90, 0.54, 0.12);
uniform vec3 iris_b : source_color = vec3(0.40, 0.17, 0.04);
uniform vec3 albedo : source_color = vec3(0.98, 0.72, 0.58);      // her skin
uniform vec2 look = vec2(-0.06, 0.04);
uniform float side = 1.0;

varying vec3 world_n;
varying float shut;

#include "res://shaders/face_light.gdshaderinc"

void vertex() {
	float open = clamp(length(MODEL_MATRIX[1].xyz) / max(length(MODEL_MATRIX[0].xyz), 1e-6), 0.02, 1.0);
	shut = 1.0 - smoothstep(0.04, 1.0, open);
	vec3 p = VERTEX;
	if (UV2.x > 16.5) {
		vec3 along = normalize(vec3(0.0, 1.0, 0.0) - NORMAL * NORMAL.y);
		p += (along * UV.x + NORMAL * UV.y) * shut;
	}
	p.y /= open;
	VERTEX = p;
	NORMAL = normalize(vec3(NORMAL.x, NORMAL.y * open, NORMAL.z));
	world_n = (MODEL_MATRIX * vec4(NORMAL.x, NORMAL.y / open, NORMAL.z, 0.0)).xyz;
}

vec3 ball(vec2 e, float light) {
	vec3 col = mix(vec3(0.72, 0.68, 0.66), vec3(0.68, 0.50, 0.46), smoothstep(0.50, 0.86, abs(e.x)));
	vec2 q = e - vec2((look.x + 0.06) * side, look.y - 0.04) * 1.1;
	float d = length(q);
	float turn = atan(q.y, q.x);
	float ray = 0.5 + 0.22 * sin(turn * 23.0 + 2.0 * sin(turn * 7.0)) + 0.20 * sin(turn * 41.0 + 1.3);
	vec3 iris = mix(iris_b, iris_a, smoothstep(0.20, -0.22, q.y) * 0.75 + 0.25) * (0.84 + 0.32 * ray);
	iris += iris_a * 0.40 * smoothstep(0.26, 0.05, length(q - vec2(0.0, -0.17)));
	iris = mix(iris, iris_b * 0.28, smoothstep(0.275, 0.345, d));
	iris = mix(iris, vec3(0.02, 0.010, 0.010), smoothstep(0.150, 0.125, d));
	col = mix(col, iris, smoothstep(0.360, 0.335, d));
	light *= mix(1.0, 0.8, shut);
	col *= light * light;
	col = mix(col, vec3(0.95), smoothstep(0.080, 0.050, length(q - vec2(-0.120, 0.140))) * (1.0 - shut));
	return col;
}

void fragment() {
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	if (UV2.x < 16.5) {
		vec3 c = ball(UV, COLOR.b);
		ALBEDO = c * 0.60;
		EMISSION = c * 0.38;
	} else if (UV2.x < 17.5) {
		float alive = colourful(iris_a);
		vec3 paint = mix(vec3(dot(COLOR.rgb, vec3(0.3, 0.5, 0.2))), COLOR.rgb, alive);
		ALBEDO = mix(vec3(0.42, 0.43, 0.49), albedo, alive) * paint * (1.0 - smoothstep(0.15, -0.75, normalize(world_n).y) * 0.26);
		EMISSION = ALBEDO * 0.05;
	} else {
		ALBEDO = vec3(0.03, 0.008, 0.008);
	}
}

void light() {
	if (UV2.x < 16.5) {
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * ATTENUATION * smoothstep(-0.8, 0.8, dot(NORMAL, LIGHT));
	} else {
		DIFFUSE_LIGHT += skin_light(NORMAL, LIGHT, VIEW, LIGHT_COLOR / PI, ATTENUATION, mix(vec3(0.66, 0.76, 1.0), vec3(1.0, 0.75, 0.6), colourful(iris_a)));
	}
}
