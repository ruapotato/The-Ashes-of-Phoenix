// Glass made in a hurry out of ash: thick, green at the edges, full of bubbles, and grey smoke caught in it.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform vec3 tint : source_color = vec3(0.52, 0.70, 0.66);
uniform float clear_ = 0.42;          // how solid it looks face on
uniform float heat = 0.0;             // just made
uniform float cracked = 0.0;

varying vec3 wp;

float h3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}
float v3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 nn = FRONT_FACING ? NORMAL : -NORMAL;
	float fres = pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 2.2);
	float smoke = v3(wp * vec3(1.6, 0.7, 1.6)) * 0.6 + v3(wp * 4.0) * 0.4;
	vec3 c = floor(wp * 9.0);
	float bub = smoothstep(0.30, 0.22, length(fract(wp * 9.0) - 0.5)) * step(0.90, h3(c));
	float crack = smoothstep(0.035, 0.0, abs(v3(wp * 2.6 + 5.0) - 0.5)) * cracked;
	vec3 col = mix(tint * 0.55, tint, fres);
	col = mix(col, vec3(0.55, 0.56, 0.57), smoothstep(0.48, 0.75, smoke) * 0.45);
	col = mix(col, vec3(0.93, 0.97, 0.95), max(bub * 0.7, crack));
	ALBEDO = pow(col, vec3(1.6)) * 0.55;
	ALPHA = clamp(clear_ + fres * 0.55 + bub * 0.25 + crack * 0.6 + smoothstep(0.48, 0.75, smoke) * 0.12 + heat * 0.5, 0.0, 0.97);
	EMISSION = vec3(2.4, 0.75, 0.12) * heat * (0.6 + 0.5 * smoke) + pow(tint, vec3(1.8)) * (0.10 + 0.22 * fres);
	NORMAL = nn;
	ROUGHNESS = 0.16;
	SPECULAR = 0.35;
}
