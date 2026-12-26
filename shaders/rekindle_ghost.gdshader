// What a broken thing used to be, drawn in ember light: bright at its edges, almost nothing across its faces.
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;

instance uniform float strength : hint_range(0.0, 1.0) = 0.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float edge = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.8);
	float rise = 0.6 + 0.4 * sin(world.y * 5.0 - TIME * 3.0);
	ALBEDO = mix(vec3(1.0, 0.36, 0.08), vec3(1.0, 0.74, 0.30), rise);
	ALPHA = strength * (0.07 + edge * 0.55) * (0.65 + 0.35 * rise);
}
