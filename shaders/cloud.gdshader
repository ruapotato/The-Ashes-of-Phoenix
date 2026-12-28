// A cloud is a heap of these: round soft puffs that always face whoever looks, lit from above (see WorldLife._heap).
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D puff : filter_linear_mipmap, repeat_disable;
uniform vec3 lit : source_color = vec3(1.0);
uniform vec3 dim : source_color = vec3(0.72, 0.76, 0.86);
uniform float thick = 1.0;

varying float spin;
varying float high;
varying float gone;           // 1: not there at all (smoke thinning out)

void vertex() {
	spin = INSTANCE_CUSTOM.x * TAU;
	high = INSTANCE_CUSTOM.y;
	gone = INSTANCE_CUSTOM.z;
	float r = length(MODEL_MATRIX[0].xyz);
	vec4 mid = VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0);
	mid.xyz += vec3(VERTEX.xy * r, 0.0);
	POSITION = PROJECTION_MATRIX * mid;
}

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float c = cos(spin);
	float s = sin(spin);
	float a = texture(puff, (mat2(vec2(c, s), vec2(-s, c)) * at) * 0.5 + 0.5).r;
	// each puff is round: bright on its shoulder, dim underneath; and the foot of the whole heap is dimmer than its head
	float up = clamp(-at.y * 0.55 + 0.45 + high * 0.55, 0.0, 1.0);
	ALBEDO = mix(dim, lit, smoothstep(0.10, 0.80, up));
	ALPHA = a * 0.92 * thick * (1.0 - gone);
}
