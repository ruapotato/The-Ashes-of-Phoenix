// A thin waterfall: streaks of white water sliding down a ribbon, breaking up toward the bottom.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec3 color : source_color = vec3(0.86, 0.93, 1.0);
uniform float speed = 1.6;
uniform float light = 1.0;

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

void fragment() {
	// UV.x across the ribbon, UV.y from the lip (0) to the foot (1)
	float fallen = UV.y * UV.y * 22.0;
	float streak = vnoise(vec2(UV.x * 9.0, fallen * 0.9 - TIME * speed * 2.2)) * 0.6 + vnoise(vec2(UV.x * 23.0, fallen * 2.0 - TIME * speed * 3.4)) * 0.4;
	float edge = smoothstep(0.0, 0.25, UV.x) * smoothstep(1.0, 0.75, UV.x);
	float body = smoothstep(0.25 + UV.y * 0.25, 0.75, streak);
	ALBEDO = color * light * (0.8 + 0.2 * streak);
	ALPHA = edge * mix(0.85, 0.35, UV.y) * body * smoothstep(1.0, 0.8, UV.y) * smoothstep(0.0, 0.03, UV.y);
}
