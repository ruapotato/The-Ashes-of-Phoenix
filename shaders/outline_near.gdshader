// The ink outline for things the camera can be pressed right up against (door-frames of root): within arm's length it is
// not drawn, or it would fill the screen from inside. Everything else keeps outline.gdshader, which is cheaper.
shader_type spatial;
render_mode cull_front, unshaded, world_vertex_coords;

uniform float width = 0.008;
uniform vec3 color : source_color = vec3(0.12, 0.04, 0.03);

void vertex() {
	VERTEX += normalize(NORMAL) * width;
}

void fragment() {
	if (length(VERTEX) < 1.3) {
		discard;
	}
	ALBEDO = color;
}
