// Inverted-hull ink outline, used as a next_pass.
shader_type spatial;
render_mode cull_front, unshaded, world_vertex_coords;

uniform float width = 0.008;
uniform vec3 color : source_color = vec3(0.12, 0.04, 0.03);

void vertex() {
	VERTEX += normalize(NORMAL) * width;
}

void fragment() {
	ALBEDO = color;
}
