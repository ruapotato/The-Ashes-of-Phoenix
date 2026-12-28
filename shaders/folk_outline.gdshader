// The ink round a townsperson: how thick it is comes with each vertex (UV2.y, metres), so that eyes and lips have none.
shader_type spatial;
render_mode cull_front, unshaded, world_vertex_coords;

uniform vec3 color : source_color = vec3(0.13, 0.05, 0.04);

void vertex() {
	VERTEX = UV2.y < 0.0 ? vec3(0.0) : VERTEX + normalize(NORMAL) * UV2.y;       // (less than nothing: this has no ink at all)
}

void fragment() {
	ALBEDO = color;
}
