// A wind that has stopped. All its streaks are still there, hanging, hard as glass; `awake` 1 and it is air again.
shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_disabled, specular_disabled;

uniform vec3 tint : source_color = vec3(0.75, 0.80, 0.88);
uniform vec3 ribbon : source_color = vec3(0.86, 0.30, 0.16);
uniform float awake = 0.0;

varying vec2 uvm;

float h2(vec2 p) {
	p = fract(p * vec2(0.3183, 0.3679) + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * 23.0 * (p.x + p.y));
}
float n2(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	uvm = UV;
}

void fragment() {
	float run = uvm.y * 1.0 - TIME * 3.0 * awake;
	float s = n2(vec2(uvm.x * 22.0, run * 3.0)) * 0.6 + n2(vec2(uvm.x * 47.0 + 5.0, run * 6.0)) * 0.4;
	float streak = smoothstep(0.52, 0.74, s);
	float rib = step(abs(fract(uvm.x * 5.0 + 0.12 * sin(run * 2.4)) - 0.5), 0.045) * step(0.25, n2(vec2(floor(uvm.x * 5.0), run * 0.7)));
	float fres = pow(1.0 - clamp(abs(dot(NORMAL, VIEW)), 0.0, 1.0), 1.5);
	ALBEDO = mix(tint * 0.55, tint, streak);
	ALBEDO = mix(ALBEDO, ribbon, rib);
	EMISSION = ALBEDO * (0.10 + 0.30 * streak + 0.25 * fres + rib * 0.35);
	ALPHA = clamp(mix(0.34 + 0.45 * streak + 0.35 * fres, 0.05 + 0.16 * streak, awake) + rib * 0.6, 0.0, 0.96);
	ROUGHNESS = 1.0;
}
