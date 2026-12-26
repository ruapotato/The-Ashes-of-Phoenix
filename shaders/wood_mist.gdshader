// The mist at the end of Nestwood's lanes: soft drifting sheets that thin out at their edges and against things.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;

uniform vec3 tint : source_color = vec3(0.66, 0.76, 0.70);
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash12(i), hash12(i + vec2(1.0, 0.0)), f.x), mix(hash12(i + vec2(0.0, 1.0)), hash12(i + vec2(1.0, 1.0)), f.x), f.y);
}

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV * vec2(4.0, 2.0) + at.xz * 1.7;
	float n = vnoise(p + vec2(TIME * 0.12, 0.0)) * 0.6 + vnoise(p * 2.3 - vec2(TIME * 0.17, TIME * 0.05)) * 0.4;
	float soft = smoothstep(0.0, 0.28, UV.x) * smoothstep(1.0, 0.72, UV.x) * smoothstep(0.0, 0.5, UV.y);
	float raw = texture(depth_tex, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, raw, 1.0);
	float gap = VERTEX.z - v.z / v.w;
	float near = smoothstep(0.4, 3.0, -VERTEX.z);
	ALBEDO = tint;
	ALPHA = soft * smoothstep(0.15, 0.75, n) * clamp(gap * 0.7, 0.0, 1.0) * near * 0.62;
}
