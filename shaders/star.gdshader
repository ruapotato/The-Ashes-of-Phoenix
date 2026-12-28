// A star: a soft round point facing whoever looks, always further off than anything else in the picture (see Main).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float shine = 1.0;
varying float tw;

void vertex() {
	float r = length(MODEL_MATRIX[0].xyz);
	vec4 mid = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	mid.xy += VERTEX.xy * r;
	vec4 at = PROJECTION_MATRIX * mid;
	at.z = at.w * 0.0000005;          // on the far plane: hills and mountains stand in front of it, however far they are
	POSITION = at;
	float n = float(INSTANCE_ID);
	tw = 0.86 + 0.14 * sin(TIME * (0.9 + fract(n * 0.37) * 1.7) + n);
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	ALBEDO = COLOR.rgb;
	ALPHA = clamp(smoothstep(0.55, 0.12, d) + 0.22 * smoothstep(1.0, 0.2, d), 0.0, 1.0) * shine * tw;
}
