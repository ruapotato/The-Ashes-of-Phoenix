// A sheet of drifting mist lying in a gorge. Several are stacked; each fades out where it meets rock.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 color : source_color = vec3(0.8, 0.86, 0.92);
uniform float density = 0.4;
uniform float soft = 2.5;          // metres over which the sheet fades into whatever it touches
uniform vec2 drift = vec2(0.02, 0.05);
uniform float scale = 0.11;
uniform sampler2D depth_tex : hint_depth_texture, filter_linear, repeat_disable;

varying vec3 world_p;

float hash2(vec2 p) {
	p = fract(p * vec2(0.3183099, 0.3678794) + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * (p.x + p.y));
}

float vnoise(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_p.xz * scale + TIME * drift;
	float n = vnoise(p) * 0.55 + vnoise(p * 2.3 + 7.1 - TIME * drift * 1.7) * 0.30 + vnoise(p * 5.1 + 3.7) * 0.15;
	float depth = texture(depth_tex, SCREEN_UV).r;
	vec4 behind = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, depth, 1.0);
	float gap = -behind.z / behind.w + VERTEX.z;       // how far the scene lies beyond this sheet
	float touch = clamp(gap / soft, 0.0, 1.0);
	float near = smoothstep(0.3, 2.5, -VERTEX.z);      // and it thins right in front of the eye
	ALBEDO = color;
	ALPHA = clamp(density * smoothstep(0.15, 0.75, n + density * 0.35), 0.0, 1.0) * touch * near * COLOR.a;
}
