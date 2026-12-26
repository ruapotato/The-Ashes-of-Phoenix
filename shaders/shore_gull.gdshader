// Sea birds on the wing: the mesh is a flat bird, and the wings beat by how far out they are. Beats, then a glide.
shader_type spatial;
render_mode cull_disabled;
uniform float beat = 7.0;
uniform float day = 1.0;
void vertex() {
	float ph = float(INSTANCE_ID) * 1.7;
	float go = smoothstep(-0.2, 0.5, sin(TIME * 0.5 + ph));
	float w = abs(VERTEX.x);
	VERTEX.y += w * (0.12 + sin(TIME * beat + ph) * 0.55 * go) - w * w * 0.10;
}
void fragment() {
	ALBEDO = COLOR.rgb * mix(0.3, 1.0, day);
	EMISSION = COLOR.rgb * 0.12 * day;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
