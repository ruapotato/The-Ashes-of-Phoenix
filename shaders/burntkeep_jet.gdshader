// A sheet of driven fire. UV.x runs along the blast, from its mouth (0) to its tip (1); UV.y across it.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;

uniform float speed = 2.6;
uniform float stretch = 2.2;
instance uniform float seed_ = 0.0;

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

void fragment() {
	vec2 p = vec2(UV.x * 5.0 * stretch, UV.y * 3.0) + seed_ * vec2(3.7, 9.1);
	float t = TIME * speed;
	// big billows, then smaller ones torn off them, both rushing along the blast and curling upward
	float curl = vnoise(p * vec2(0.6, 1.0) - vec2(t * 1.3, 0.0)) - 0.5;
	p.y += curl * 1.5 + UV.x * 0.7;
	float n = vnoise(p - vec2(t * 2.0, 0.0)) * 0.6 + vnoise(p * 2.3 - vec2(t * 3.4, t * 0.4)) * 0.4;
	float mouth = smoothstep(0.0, 0.06, UV.x);
	float wide = mix(0.62, 1.0, smoothstep(0.0, 0.35, UV.x));
	float across = 1.0 - abs(UV.y * 2.0 - 1.0) / wide;
	float body = clamp(across * 1.5, 0.0, 1.0) * (1.0 - UV.x * UV.x * 0.92);
	float heat = body * 1.35 + n - 0.98;
	float a = smoothstep(0.0, 0.34, heat) * mouth;
	vec3 c = mix(vec3(0.55, 0.05, 0.01), vec3(1.0, 0.30, 0.04), smoothstep(0.0, 0.30, heat));
	c = mix(c, vec3(1.0, 0.72, 0.26), smoothstep(0.28, 0.75, heat));
	// seen edge-on a sheet is only a line: let it go
	float face = smoothstep(0.05, 0.45, abs(dot(normalize(NORMAL), VIEW)));
	ALBEDO = c;
	ALPHA = a * face * 0.20;
}
