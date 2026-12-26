// The river (fall = 0: UV.x across 0..1, UV.y metres downstream) and the falls (fall = 1: UV.y metres down).
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

uniform vec3 deep : source_color = vec3(0.10, 0.40, 0.42);
uniform vec3 shallow : source_color = vec3(0.42, 0.68, 0.60);
uniform float speed = 1.2;
uniform float fall = 0.0;
uniform float day = 1.0;

float h2(vec2 p) {
	vec3 a = fract(vec3(p.xyx) * 0.1031);
	a += dot(a, a.yzx + 33.33);
	return fract((a.x + a.y) * a.z);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	float edge = min(UV.x, 1.0 - UV.x) * 2.0;
	if (fall > 0.5) {
		vec2 q = vec2(UV.x * 9.0, UV.y * 0.32 - TIME * speed * 1.6);
		float a = vn(q) * 0.6 + vn(q * vec2(2.7, 1.4) + 5.0) * 0.4;
		float strand = smoothstep(0.34, 0.66, a);
		ALBEDO = mix(deep, vec3(0.90, 0.96, 0.95), strand * 0.85 + 0.1) * mix(0.55, 1.0, day);
		ALPHA = clamp((0.30 + 0.60 * strand) * smoothstep(0.0, 0.22, edge + (a - 0.5) * 0.5), 0.0, 0.92);
		EMISSION = vec3(0.10, 0.13, 0.13) * strand * day;
	} else {
		vec2 q = vec2(UV.x * 7.0, UV.y * 0.16 - TIME * speed * 0.16);
		float a = vn(q) * 0.5 + vn(q * vec2(2.6, 2.2) + 9.0) * 0.5;
		// thin glints, broken up, lying along the way the water goes
		float rib = abs(fract(UV.x * 9.0 + a * 2.6 + 0.25 * sin(UV.y * 0.35)) - 0.5);
		float line_ = smoothstep(0.10, 0.02, rib) * smoothstep(0.52, 0.72, vn(vec2(UV.x * 11.0, UV.y * 0.55 - TIME * speed * 0.55))) * 0.40;
		float foam = smoothstep(0.30, 0.0, edge + (a - 0.5) * 0.35);
		vec3 c = mix(shallow, deep, smoothstep(0.1, 0.75, edge));
		ALBEDO = mix(c, vec3(0.86, 0.93, 0.90), clamp(line_ + foam * 0.55, 0.0, 1.0)) * mix(0.45, 1.0, day);
		ALPHA = clamp(0.62 + 0.24 * edge + foam * 0.2, 0.0, 0.94) * smoothstep(0.0, 0.05, edge);
		EMISSION = c * 0.10 * day;
		ROUGHNESS = 0.12;
		SPECULAR = 0.4;
	}
}
