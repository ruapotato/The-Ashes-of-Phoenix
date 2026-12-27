// The ink round a townsperson: how thick it is comes with each vertex (UV2.y, metres), so that eyes and lips have none.
shader_type spatial;
render_mode cull_front, unshaded, world_vertex_coords;

uniform vec3 color : source_color = vec3(0.13, 0.05, 0.04);

void vertex() {
	VERTEX += normalize(NORMAL) * UV2.y;
}

void fragment() {
	ALBEDO = color;
}
