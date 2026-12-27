// The plants she can cut (scripts/world/world_tufts.gd): painted leaves, light coming through them.
shader_type spatial;
render_mode cull_disabled, world_vertex_coords, diffuse_toon, specular_disabled;
#include "res://shaders/plant_sway.gdshaderinc"

varying float up;

void vertex() {
	up = clamp((VERTEX.y - MODEL_MATRIX[3].y) / 0.7, 0.0, 1.0);
	VERTEX = sway(VERTEX, MODEL_MATRIX[3].xyz, length(MODEL_MATRIX[1].xyz) * 0.7);
}

void fragment() {
	vec3 col = COLOR.rgb;
	ALBEDO = col * mix(0.62, 1.12, up);
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.45));
	BACKLIGHT = col * 0.45;
	ROUGHNESS = 1.0;
}
