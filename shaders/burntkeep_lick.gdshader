// A tongue of burning spirit on an upright sheet: blue where it leaves the liquor, clear in the middle, yellow at the tip.
// UV.x runs up it, UV.y across.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

instance uniform float seed_ = 0.0;

float h2(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float n2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = p - i;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float up = UV.x;
	float t = TIME + seed_ * 3.7;
	float x = UV.y * 2.0 - 1.0 + (n2(vec2(up * 2.4 - t * 1.7, seed_)) - 0.5) * 1.1 * up;
	// two or three tongues side by side, each with a height of its own that comes and goes
	float cell = x * 1.6 + 0.3 * sin(t * 0.7 + seed_);
	float tall = 0.35 + 0.65 * n2(vec2(cell * 1.7 + seed_ * 5.0, t * 1.5));
	float body = (1.0 - smoothstep(0.35, 1.0, abs(x))) * (1.0 - smoothstep(tall * 0.55, tall, up + 0.22 * (n2(vec2(x * 4.0, up * 5.0 - t * 3.2) + seed_) - 0.5)));
	float rim = smoothstep(0.02, 0.30, body) * (1.0 - 0.55 * smoothstep(0.30, 0.95, body));
	vec3 c = mix(vec3(0.08, 0.22, 1.0), vec3(1.0, 0.50, 0.14), smoothstep(0.10, 0.55, up));
	float face = smoothstep(0.05, 0.45, abs(dot(normalize(NORMAL), VIEW)));
	ALBEDO = c;
	ALPHA = rim * face * smoothstep(0.0, 0.05, up) * 0.55;
}
