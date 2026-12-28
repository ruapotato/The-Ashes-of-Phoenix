// Ember's face (FaceMesh): UV.x = how much lip, UV2.x = 16 skin, 1 brow, 18 lashes, COLOR = what the skin is painted with.
// Lit as shaders/toon.gdshader is, only softer.
shader_type spatial;

uniform vec3 albedo : source_color = vec3(1.0);
uniform vec3 albedo2 : source_color = vec3(0.86, 0.42, 0.38);     // lips
uniform vec3 brow : source_color = vec3(0.5, 0.1, 0.04);
uniform vec3 rim_color : source_color = vec3(1.0, 0.85, 0.7);

varying vec3 world_n;

#include "res://shaders/face_light.gdshaderinc"

void vertex() {
	world_n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

void fragment() {
	float alive = colourful(albedo);
	vec3 paint = mix(vec3(dot(COLOR.rgb, vec3(0.3, 0.5, 0.2))), COLOR.rgb, alive);
	vec3 c = mix(albedo, albedo2, UV.x) * paint;
	if (UV2.x < 10.0) {
		c = mix(vec3(0.10), brow, alive) * COLOR.rgb;
	} else if (UV2.x > 17.5) {
		c = vec3(0.03, 0.008, 0.008);
	}
	ALBEDO = c * (1.0 - smoothstep(0.15, -0.75, normalize(world_n).y) * 0.26);
	EMISSION = ALBEDO * 0.05;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}

void light() {
	DIFFUSE_LIGHT += skin_light(NORMAL, LIGHT, VIEW, LIGHT_COLOR / PI, ATTENUATION, rim_color);
}
