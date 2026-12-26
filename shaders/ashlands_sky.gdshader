// The sky over the Ashlands: the same grey as the ground, a little lighter, so that it is hard to say where one stops. A small
// white sun. Long veils of ash going up instead of coming down.
shader_type spatial;
render_mode unshaded, cull_front, fog_disabled, shadows_disabled, depth_draw_never;

uniform float day = 1.0;
uniform vec2 sun = vec2(0.9, 0.35);      // bearing, height
uniform vec2 snag = vec2(0.0, 1.0);      // which way the great tree lies

varying vec3 dir;

float h2(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
float n1(vec2 x) {
	vec2 i = floor(x);
	vec2 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h2(i), h2(i + vec2(1, 0)), f.x), mix(h2(i + vec2(0, 1)), h2(i + vec2(1, 1)), f.x), f.y);
}
float fb(vec2 p) { return n1(p) * 0.55 + n1(p * 2.2 + 4.0) * 0.3 + n1(p * 4.7 + 9.0) * 0.15; }

void vertex() { dir = VERTEX; }

void fragment() {
	vec3 d = normalize(dir);
	float y = d.y;
	float a = atan(d.z, d.x);
	vec3 low = mix(vec3(0.085, 0.095, 0.125), vec3(0.74, 0.715, 0.695), day);
	vec3 top = mix(vec3(0.030, 0.036, 0.060), vec3(0.42, 0.435, 0.475), day);
	vec3 col = mix(low, top, smoothstep(0.0, 0.75, y));
	// a bruise along the horizon, and one long warm crack in it, which is as near as it gets to a sunset
	float band = smoothstep(0.16, 0.05, abs(y - 0.13 - 0.03 * sin(a * 3.0)));
	col = mix(col, mix(vec3(0.055, 0.058, 0.080), vec3(0.545, 0.535, 0.55), day), band * 0.55);
	float away = max(dot(normalize(d.xz), vec2(cos(sun.x), sin(sun.x))), 0.0);
	col += vec3(0.42, 0.20, 0.09) * smoothstep(0.030, 0.0, abs(y - 0.055 - 0.012 * n1(vec2(a * 9.0, 2.0)))) * pow(away, 5.0) * mix(0.25, 0.75, day);
	// cloud, in long torn sheets
	vec2 fl = d.xz / max(0.10, y + 0.10);
	float cl = fb(fl * vec2(0.5, 1.5) + vec2(TIME * 0.007, 0.0));
	col = mix(col, col * 0.80, smoothstep(0.46, 0.70, cl) * smoothstep(0.03, 0.25, y));
	col = mix(col, col * 1.10 + 0.02, smoothstep(0.42, 0.28, cl) * smoothstep(0.03, 0.25, y));
	// the ash going up: faint threads, close together over the Snag
	float at = dot(normalize(d.xz), normalize(snag));
	float near = smoothstep(0.90, 1.0, at);
	float th = fb(vec2(a * 46.0 + 1.5 * sin(y * 5.0 + a * 6.0), y * 3.0 - TIME * 0.055));
	col = mix(col, mix(vec3(0.16, 0.17, 0.20), vec3(0.88, 0.86, 0.84), day), smoothstep(0.50, 0.78, th) * smoothstep(0.75, 0.02, y) * smoothstep(-0.02, 0.05, y) * (0.13 + 0.42 * near));
	// the sun is a coin
	vec3 sd = normalize(vec3(cos(sun.x), sun.y, sin(sun.x)));
	float s = max(dot(d, sd), 0.0);
	col += vec3(1.0, 0.95, 0.88) * (smoothstep(0.99955, 0.99970, s) * 0.55 + pow(s, 60.0) * 0.10) * mix(0.35, 1.0, day);
	// five stars. There were more
	for (int k = 0; k < 5; k++) {
		float f = float(k);
		vec3 st = normalize(vec3(cos(f * 1.7 + 0.4), 0.5 + 0.22 * sin(f * 2.6), sin(f * 1.7 + 0.4)));
		col += vec3(0.8, 0.85, 1.0) * smoothstep(0.99998, 0.999995, dot(d, st)) * (1.0 - day);
	}
	ALBEDO = pow(col, vec3(1.7));
}
