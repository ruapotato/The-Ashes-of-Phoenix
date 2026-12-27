// What is inside: something molten, crusting over and breaking open again, never quite the same twice.
shader_type spatial;
render_mode unshaded;

uniform vec3 crust : source_color = vec3(0.13, 0.05, 0.03);
uniform vec3 hot : source_color = vec3(1.0, 0.30, 0.04);
uniform vec3 white : source_color = vec3(1.0, 0.86, 0.45);
uniform int detail = 2;                     // the graphics step
uniform float heat = 0.5;                   // 0 out, 1 working, 1.5 and over: open
uniform float scale = 3.0;
uniform float speed = 0.35;
uniform float flash = 0.0;

varying vec3 at;

float hash3(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float vnoise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash3(i), hash3(i + vec3(1, 0, 0)), f.x), mix(hash3(i + vec3(0, 1, 0)), hash3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(hash3(i + vec3(0, 0, 1)), hash3(i + vec3(1, 0, 1)), f.x), mix(hash3(i + vec3(0, 1, 1)), hash3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	at = VERTEX + vec3(19.0);
}

void fragment() {
	vec3 p = at * scale;
	p.y -= TIME * speed;
	float n;
	if (detail > 0) {
		p += (vnoise(p * 0.7 + TIME * 0.12) - 0.5) * 1.6;
		n = vnoise(p) * 0.6 + vnoise(p * 2.4) * 0.4;
	} else {
		n = vnoise(p * 1.4);
	}
	n = abs(n - 0.5) * 2.0;      // 0 along the seams
	float open = clamp(heat * 0.62, 0.0, 1.4);
	float melt = smoothstep(open, open - 0.42, n) * smoothstep(0.0, 0.12, heat);
	float bright = smoothstep(open * 0.42, open * 0.42 - 0.26, n) * smoothstep(0.35, 1.0, heat);
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	vec3 c = crust * (0.55 + 0.6 * facing);
	c = mix(c, hot * (0.9 + 0.5 * heat), melt);
	c = mix(c, white * (0.85 + 0.55 * heat), bright);
	ALBEDO = c + vec3(1.0, 0.9, 0.75) * flash;
}
