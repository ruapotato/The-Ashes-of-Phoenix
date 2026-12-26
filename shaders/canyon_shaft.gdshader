// A shaft of light with dust in it.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.8, 0.5);
uniform float strength = 0.16;

void fragment() {
	float edge = pow(abs(dot(normalize(NORMAL), VIEW)), 2.2);
	float along = smoothstep(0.0, 0.12, UV.y) * smoothstep(1.0, 0.55, UV.y);
	float drift = 0.8 + 0.2 * sin(UV.y * 17.0 - TIME * 0.5 + UV.x * 6.28) * sin(UV.y * 7.0 + TIME * 0.3);
	ALBEDO = tint * edge * along * drift * strength;
}
