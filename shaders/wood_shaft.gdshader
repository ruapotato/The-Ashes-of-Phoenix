// A shaft of light through the crowns: brightest down its middle, fading at both ends and close to the eye.
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 tint : source_color = vec3(1.0, 0.90, 0.58);
uniform float strength = 0.16;

void fragment() {
	float face = pow(clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 2.6);
	float ends = smoothstep(0.0, 0.25, UV.y) * smoothstep(1.0, 0.55, UV.y);
	ALBEDO = tint;
	ALPHA = face * ends * strength * smoothstep(1.0, 6.0, -VERTEX.z) * (0.85 + 0.15 * sin(TIME * 0.5 + UV.y * 5.0));
}
