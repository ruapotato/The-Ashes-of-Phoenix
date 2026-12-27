// The ink line round a plant that can be cut (see plant.gdshader).
shader_type spatial;
render_mode cull_front, unshaded, world_vertex_coords, shadows_disabled;
#include "res://shaders/plant_sway.gdshaderinc"

uniform float width = 0.007;

void vertex() {
	VERTEX = sway(VERTEX + normalize(NORMAL) * width, MODEL_MATRIX[3].xyz, length(MODEL_MATRIX[1].xyz) * 0.7);
}

void fragment() {
	ALBEDO = COLOR.rgb * 0.16;
}
