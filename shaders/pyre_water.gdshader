// Water let down the mountain: it is only there as far as it has got (head), counted in metres along UV.x.
shader_type spatial;
render_mode cull_disabled, shadows_disabled;

uniform float head = -1.0;
uniform float tail = -1.0;      // and gone again up to here
uniform float speed = 2.2;
uniform float day = 1.0;
uniform float falling = 0.0;
uniform float ends = 0.0;       // where it soaks away (0: it does not)
varying vec3 wp;

float hash2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	float s = UV.x;
	float edge = head + (vn(vec2(UV.y * 5.0, TIME * 3.0)) - 0.5) * 0.6;
	if (s > edge || s < tail) discard;
	float rate = speed * mix(1.0, 3.2, falling);
	float a = vn(vec2(s * mix(1.6, 0.7, falling) - TIME * rate, UV.y * mix(4.0, 9.0, falling)));
	float b = vn(vec2(s * mix(3.7, 1.3, falling) - TIME * rate * 1.35 + 7.0, UV.y * mix(8.0, 17.0, falling) + 3.0));
	float w = a * 0.6 + b * 0.4;
	float side = smoothstep(0.36, 0.5, abs(UV.y - 0.5));
	float foam = smoothstep(mix(0.66, 0.42, falling), mix(0.80, 0.66, falling), w + side * 0.28 + smoothstep(1.4, 0.0, edge - s) * 0.5);
	vec3 deep = mix(vec3(0.10, 0.30, 0.36), vec3(0.20, 0.50, 0.55), w);
	ALBEDO = mix(deep, vec3(0.86, 0.94, 0.96), foam) * mix(0.55, 1.0, day);
	ALPHA = mix(0.80, 0.96, foam) * mix(1.0, 0.86 - side * 0.4, falling);
	if (ends > 0.0) {
		ALPHA *= smoothstep(ends, ends - 2.2, s + (w - 0.5) * 1.2);
	}
	EMISSION = ALBEDO * 0.10;
	ROUGHNESS = 0.2;
	SPECULAR = 0.3;
}
